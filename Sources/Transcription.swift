import Darwin
import Foundation
import Observation

enum SpeechEngine: String, CaseIterable, Codable {
    case tinyASR, apple
    var title: String { self == .tinyASR ? "Telegram TinyASR" : "Apple Speech" }
}

enum SpeechModel: Hashable, Sendable {
    case tinyASR(TinyASRModel)
    case apple(String)

    var title: String {
        switch self {
        case .tinyASR(let model): "TinyASR · " + model.title
        case .apple(let id): "Apple · " + (AppLanguage.current.locale.localizedString(forIdentifier: id) ?? id)
        }
    }

    var identifier: String {
        switch self {
        case .tinyASR(let model): "tinyasr-" + model.rawValue
        case .apple(let id): "apple-" + id.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        }
    }

    func transcribe(_ url: URL) async throws -> String {
        switch self {
        case .tinyASR(let model): try await TinyASR.transcribe(url, model: model)
        case .apple(let language): try await AppleSpeech.transcribe(url, language: language)
        }
    }
}

extension TinyASRModel {
    var title: String {
        AppLanguage.current.locale.localizedString(forLanguageCode: rawValue)?.capitalized(with: AppLanguage.current.locale) ?? rawValue
    }
}

// Snapshot both the audio file and model. A settings change must never redirect an in-flight result.
struct TranscriptRequest: Hashable, Sendable {
    let audio: URL
    let model: SpeechModel

    var output: URL { audio.appendingPathExtension("dockie-" + model.identifier + ".txt") }

    // Only recycle sidecars we created. A matching filename alone does not imply ownership.
    private static let marker = "app.dockie.transcript"

    func save(_ text: String) throws {
        let fm = FileManager.default
        let temp = output.deletingLastPathComponent().appendingPathComponent(".dockie-" + UUID().uuidString)
        try Data(text.utf8).write(to: temp, options: .atomic)
        defer { try? fm.removeItem(at: temp) }
        var flag: UInt8 = 1
        _ = setxattr(temp.path, Self.marker, &flag, 1, 0, XATTR_NOFOLLOW)
        // Moving within the same directory publishes a complete file and refuses to clobber an existing one.
        try fm.moveItem(at: temp, to: output)
    }

    static func savedFiles(for audio: URL) -> [URL] {
        let siblings = try? FileManager.default.contentsOfDirectory(at: audio.deletingLastPathComponent(),
                                                                    includingPropertiesForKeys: [.isRegularFileKey])
        return (siblings ?? []).filter { url in
            guard url.lastPathComponent.hasPrefix(audio.lastPathComponent + ".dockie-"), url.pathExtension == "txt",
                  (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { return false }
            var flag: UInt8 = 0
            return getxattr(url.path, marker, &flag, 1, 0, XATTR_NOFOLLOW) == 1 && flag == 1
        }.map(\.standardizedFileURL)
    }
}

enum TranscriptionFailure {
    case model, noSpeech, audio, recognition, notInstalled, download

    init(_ error: Error) {
        switch error {
        case TinyASRError.model, AppleSpeechError.unavailable: self = .model
        case TinyASRError.noSpeech, AppleSpeechError.noSpeech: self = .noSpeech
        case TinyASRError.audio, AppleSpeechError.audio: self = .audio
        case AppleSpeechError.notInstalled: self = .notInstalled
        case AppleSpeechError.download: self = .download
        default: self = .recognition
        }
    }

    var message: String {
        switch self {
        case .model: tr("Mô hình chưa sẵn sàng. Hãy chọn mô hình khác.", "This model is unavailable. Choose another model.")
        case .noSpeech: tr("Không nhận ra lời nói. Kiểm tra âm thanh và ngôn ngữ đã chọn.", "No speech detected. Check the recording and spoken language.")
        case .audio: tr("Không đọc được bản ghi này.", "Couldn’t read this recording.")
        case .recognition: tr("Không chuyển được thành văn bản. Thử lại hoặc đổi mô hình.", "Transcription failed. Try again or choose a different model.")
        case .notInstalled: tr("Tải ngôn ngữ này hoặc chọn TinyASR.", "Download this language or choose TinyASR.")
        case .download: tr("Không tải được mô hình. Kiểm tra kết nối rồi thử lại.", "Couldn’t download the model. Check your connection and try again.")
        }
    }
}

/// All state changes run on the main thread. Decode one file at a time to bound memory use.
@Observable final class Transcripts {
    static let shared = Transcripts()
    var selected: URL?
    private(set) var active: TranscriptRequest?
    private(set) var waiting: [TranscriptRequest] = []
    private(set) var failures: [TranscriptRequest: TranscriptionFailure] = [:]
    private(set) var unsaved: [TranscriptRequest: String] = [:]
    private(set) var drafts: [TranscriptRequest: String] = [:]
    @ObservationIgnored private var task: Task<Void, Never>?
    var isBusy: Bool { active != nil }

    func contains(_ request: TranscriptRequest) -> Bool {
        active == request || waiting.contains(request)
    }

    func enqueue(_ request: TranscriptRequest, draft: String = "") {
        guard !contains(request), !FileManager.default.fileExists(atPath: request.output.path) else { return }
        if !draft.isEmpty { drafts[request] = draft }
        failures[request] = nil
        waiting.append(request)
        startNext()
    }

    func cancel(_ request: TranscriptRequest) {
        drafts[request] = nil
        waiting.removeAll { $0 == request }
        if active == request { task?.cancel() }
    }

    func remove(_ audio: URL) {
        if selected == audio { selected = nil }
        waiting.removeAll { $0.audio == audio }
        if let active, active.audio == audio { cancel(active) }
        failures = failures.filter { $0.key.audio != audio }
        drafts = drafts.filter { $0.key.audio != audio }
        unsaved = unsaved.filter { $0.key.audio != audio }
    }

    private func startNext() {
        guard active == nil, !waiting.isEmpty else { return }
        let request = waiting.removeFirst()
        active = request
        task = Task { @MainActor in
            defer {
                task = nil
                active = nil
                startNext()
            }
            do {
                let text = try await request.model.transcribe(request.audio)
                try Task.checkCancellation()
                drafts[request] = nil
                guard FileManager.default.fileExists(atPath: request.audio.path) else { return }
                do {
                    // Preserve existing user edits and transcripts from other models.
                    try request.save(text)
                    unsaved[request] = nil
                } catch {
                    // The recording may be read-only. Still let the user copy the result.
                    unsaved[request] = text
                }
            } catch {
                if !Task.isCancelled { failures[request] = TranscriptionFailure(error) }
            }
        }
    }
}
