import SwiftUI

/// One preview per recording. Closing the popup must not restart recognition.
@MainActor @Observable final class LiveTranscript {
    let model: SpeechModel
    private(set) var text = ""
    private(set) var failure: TranscriptionFailure?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(model: SpeechModel, input: AsyncStream<[Float]>) {
        self.model = model
        let update: @Sendable (String) -> Void = { [weak self] text in
            DispatchQueue.main.async { [weak self] in
                guard let self, self.task != nil else { return }
                self.text = text
            }
        }
        task = Task { @MainActor [weak self] in
            do {
                switch model {
                case .tinyASR(let pack):
                    try await TinyASR.stream(input, model: pack, update: update)
                case .apple(let language):
                    try await AppleSpeech.stream(input, language: language, update: update)
                }
            } catch {
                if !Task.isCancelled { self?.failure = TranscriptionFailure(error) }
            }
        }
    }

    // The saved transcript always comes from the complete audio file, even if
    // preview processing fell behind, was interrupted, or revised the last words.
    func stop() {
        task?.cancel()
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
                Text(tr("Đang nghe…", "Listening…")).foregroundStyle(.secondary)
                    .frame(height: compact ? 108 : 150, alignment: .top)
            }
            if let failure = live.failure {
                Text(failure.message).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(live.model.title).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .font(.system(size: compact ? 13 : 14))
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
