import SwiftUI

/// One preview per recording. Closing the popup must not restart recognition.
@MainActor @Observable final class LiveTranscript {
    let model: SpeechModel
    private(set) var detectedModel: SpeechModel?
    private(set) var text = ""
    private(set) var failure: TranscriptionFailure?
    @ObservationIgnored private var task: Task<Void, Never>?

    /// A finished result has no audio stream or recognizer to restart.
    init(restoring result: TranscriptHandoff) {
        model = result.model
        detectedModel = result.detectedModel
        text = result.text
        failure = result.failure
    }

    init(model: SpeechModel, input: AsyncStream<[Float]>) {
        self.model = model
        let (updates, sink) = AsyncStream<String>.makeStream(bufferingPolicy: .bufferingNewest(1))
        let update: @Sendable (String) -> Void = { text in sink.yield(text) }
        task = Task { @MainActor [weak self] in
            let apply = Task { @MainActor [weak self] in
                for await text in updates {
                    guard let self, self.task != nil else { return }
                    self.text = text
                }
            }
            do {
                var resolved = model
                var prefix = [Float]()
                if case .automatic(let engine) = model {
                    (resolved, prefix) = try await LanguageDetection.live(input, engine: engine)
                    try Task.checkCancellation()
                    self?.detectedModel = resolved
                }
                let audio = SpeechInput(prefixSamples: prefix, input: input)
                switch resolved {
                case .tinyASR(let pack):
                    try await TinyASR.stream(audio, model: pack, update: update)
                case .apple(let language):
                    try await AppleSpeech.stream(audio, language: language, update: update)
                case .automatic: throw TinyASRError.model
                }
            } catch {
                if !Task.isCancelled { self?.failure = TranscriptionFailure(error) }
            }
            sink.finish()
            await apply.value
        }
    }

    // Only cancel when a complete audio file is available for the final pass.
    func stop() {
        task?.cancel()
        task = nil
    }

    /// Once the recorder closes the input, include the final words before copying.
    func finish() async {
        await task?.value
        task = nil
    }

    deinit { task?.cancel() }
}

struct LiveTranscriptView: View {
    let live: LiveTranscript
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(tr("Chép lời trực tiếp", "Live transcript")).font(.headline)
                Spacer()
                CopyTranscriptButton(text: live.text).disabled(live.text.isEmpty)
            }
            if !live.text.isEmpty {
                LiveTranscriptText(text: live.text).frame(height: compact ? 108 : 150)
            } else if live.failure == nil {
                Text(live.model.automatic && live.detectedModel == nil
                     ? tr("Đang nhận diện ngôn ngữ…", "Detecting language…")
                     : tr("Đang nghe…", "Listening…")).foregroundStyle(.secondary)
                    .frame(height: compact ? 108 : 150, alignment: .top)
            }
            if let failure = live.failure {
                Text(failure.message).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text((live.detectedModel ?? live.model).title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .font(.system(size: compact ? 13 : 14))
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// In-memory only. This stays available when the user closes and reopens the panel.
struct TextOnlyResult: View {
    let live: LiveTranscript
    var compact = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Text(tr("Bản chép lời", "Transcript")).font(.headline)
                Spacer()
                if !live.text.isEmpty { CopyTranscriptButton(text: live.text) }
                Button(tr("Xoá", "Clear"), role: .destructive) { Voice.shared.textResult = nil }
            }
            if !live.text.isEmpty {
                LiveTranscriptText(text: live.text).frame(height: compact ? 108 : 150)
            }
            if let failure = live.failure {
                Text(failure.message).foregroundStyle(.secondary)
            }
            Text((live.detectedModel ?? live.model).title).font(.caption).foregroundStyle(.secondary)
            Text(tr("Không lưu âm thanh. Sao chép văn bản trước khi bắt đầu lần mới hoặc thoát.",
                    "No audio saved. Copy the text before starting again or quitting."))
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LiveTranscriptText: View {
    let text: String

    var body: some View {
        ScrollView {
            Text(verbatim: text).textSelection(.enabled).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .defaultScrollAnchor(.bottom)
        .defaultScrollAnchor(.top, for: .alignment)
        .scrollBounceBehavior(.basedOnSize)
    }
}

struct CopyTranscriptButton: View {
    let text: String
    @State private var copied = false

    var body: some View {
        Button {
            copied = TranscriptDetail.copy(text)
        } label: {
            Label(copied ? tr("Đã chép", "Copied") : tr("Sao chép", "Copy"),
                  systemImage: copied ? "checkmark" : "doc.on.doc")
        }.task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { copied = false }
        }
    }
}
