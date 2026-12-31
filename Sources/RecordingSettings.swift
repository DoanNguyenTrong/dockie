import AppKit
import SwiftUI

struct RecordingsTab: View {
    @Bindable private var store = Store.shared
    @Bindable private var transcripts = Transcripts.shared
    private let voice = Voice.shared

    private var selected: URL? {
        if let choice = transcripts.selected, voice.files.contains(choice) { return choice }
        return voice.files.first
    }

    var body: some View {
        Form {
            Section {
                SpeechPickers().disabled(voice.on || voice.starting)
                Toggle(tr("Chép lời trực tiếp", "Transcribe while recording"),
                       isOn: $store.config.autoTranscribe)
                    .disabled(voice.on || voice.starting)
                if store.config.autoTranscribe {
                    Toggle(tr("Lưu âm thanh", "Save audio"), isOn: $store.config.saveRecordingAudio)
                        .disabled(voice.on || voice.starting)
                }
            } header: {
                Text(tr("Chuyển giọng nói thành văn bản", "Speech to Text"))
            } footer: {
                if store.config.textOnly {
                    Text(tr("Âm thanh chỉ được xử lý trong bộ nhớ. Sao chép văn bản trước khi bắt đầu lần mới hoặc thoát Dockie.",
                            "Audio is processed in memory. Copy the text before starting again or quitting Dockie."))
                } else {
                    Text(store.config.autoTranscribe
                     ? tr("Dockie tự ghi thay cho Voice Memos và lưu tệp văn bản cạnh bản ghi trong Nhạc/Dockie. Âm thanh được xử lý trên máy.",
                          "Dockie records directly while this is on. Audio stays on this Mac and transcripts are saved beside recordings in Music/Dockie.")
                     : tr("Chọn ngôn ngữ của bản ghi. TinyASR có sẵn trong Dockie. Cả hai mô hình đều xử lý trên máy.",
                          "Choose the language spoken in the recording. TinyASR is built in. Both models run on this Mac."))
                }
            }

            Section {
                HStack {
                    Button { voice.toggle() } label: {
                        Label(voice.on ? tr("Dừng ghi", "Stop Recording") : tr("Ghi âm", "Record Audio"),
                              systemImage: voice.on ? "stop.circle.fill" : "record.circle")
                    }.tint(.red).disabled(voice.starting)
                    if voice.starting { ProgressView().controlSize(.small) }
                    if voice.on {
                        TimelineView(.periodic(from: .now, by: 1)) { t in
                            Text(VN.clock(voice.since.map { t.date.timeIntervalSince($0) } ?? 0)).monospacedDigit()
                        }
                        DiscardAudioButton()
                    }
                    Spacer()
                    Text("⌃⌥M").foregroundStyle(.secondary)
                }
                if let live = voice.live { LiveTranscriptView(live: live) }
                if let result = voice.textResult { TextOnlyResult(live: result) }
                if !voice.on && !voice.starting {
                    SourcePickers(mic: $store.config.voiceMic, system: $store.config.voiceSystem, deviceWidth: 340)
                    if !store.config.autoTranscribe { MemosRow() }
                }
                if !voice.error.isEmpty { Text(voice.error).foregroundStyle(.secondary) }
                if voice.denied && store.config.voiceMic {
                    Button(tr("Mở phần Micro", "Open Microphone Settings")) { openPrivacy("Microphone") }
                }
                if ScreenAccess.shared.missing && store.config.voiceSystem { AccessNote() }
            } header: { Text(tr("Nguồn ghi", "Audio Sources")) }

            Section {
                if let url = selected {
                    Picker(tr("Bản ghi", "Recording"), selection: Binding(get: { url }, set: { transcripts.selected = $0 })) {
                        ForEach(voice.files, id: \.self) { Text($0.lastPathComponent).tag($0) }
                    }
                    let request = TranscriptRequest(audio: url, model: store.config.speechModel)
                    TranscriptDetail(request: request).id(request)
                } else {
                    Text(tr("Chưa có bản ghi trong Nhạc/Dockie. Để chuyển thành văn bản, hãy ghi bằng Dockie.",
                            "No recordings in Music/Dockie yet. Record with Dockie to create a transcript."))
                        .foregroundStyle(.secondary)
                }
            } header: { Text(tr("Bản ghi và văn bản", "Recordings and Transcripts")) }
        }
        .onAppear { voice.reload() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            if !voice.on && !voice.starting { voice.reload() }
        }
    }
}

/// Settings and the recording popup edit the same preferences. Keep each engine's language.
struct SpeechPickers: View {
    var compact = false
    @Bindable private var store = Store.shared
    @State private var languages: [AppleSpeech.Language]?
    @State private var download: Task<Void, Never>?
    @State private var failed = false

    private func name(_ id: String) -> String {
        AppLanguage.current.locale.localizedString(forIdentifier: id) ?? id
    }

    private var languageLabel: String {
        compact ? tr("Ngôn ngữ", "Language") : tr("Ngôn ngữ nói", "Spoken language")
    }

    @ViewBuilder private func row<Value: Hashable, Choices: View>(
        _ title: String, _ symbol: String, _ selection: Binding<Value>, @ViewBuilder choices: () -> Choices
    ) -> some View {
        let picker = Picker(title, selection: selection, content: choices)
        if compact {
            HStack(spacing: 8) {
                Image(systemName: symbol).frame(width: 18)
                Text(title).fixedSize()
                Spacer(minLength: 8)
                picker.labelsHidden().frame(width: 210, alignment: .trailing).accessibilityLabel(title)
            }
        } else {
            picker
        }
    }

    var body: some View {
        row(tr("Mô hình", "Model"), "waveform", $store.config.speechEngine) {
            ForEach(SpeechEngine.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        if store.config.speechEngine == .tinyASR {
            row(languageLabel, "globe", $store.config.speechModel) {
                Text(tr("Tự nhận diện", "Auto-detect")).tag(SpeechModel.automatic(.tinyASR))
                Divider()
                ForEach(TinyASRModel.allCases, id: \.self) { Text($0.title).tag(SpeechModel.tinyASR($0)) }
            }
        } else {
            appleLanguages
        }
    }

    private var appleLanguages: some View {
        Group {
            if let languages, !languages.isEmpty {
                let chosen = store.config.appleSpeechLanguage
                row(languageLabel, "globe", $store.config.speechModel) {
                    Text(tr("Tự nhận diện", "Auto-detect")).tag(SpeechModel.automatic(.apple))
                    Divider()
                    ForEach(languages) { language in
                        Text(name(language.id) + (language.installed ? "" : " ↓")).tag(SpeechModel.apple(language.id))
                    }
                }
                .disabled(download != nil)
                .onChange(of: chosen) { failed = false }
                if store.config.speechModel.automatic {
                    Text(tr("Chỉ nhận diện các ngôn ngữ Apple đã cài trên máy.",
                            "Auto-detect uses installed Apple languages."))
                        .foregroundStyle(compact ? Theme.dim : .secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if languages.first(where: { $0.id == chosen })?.installed != true {
                    HStack {
                        Text(failed ? TranscriptionFailure.download.message : tr("Cần tải mô hình từ Apple một lần.", "Download this model once from Apple."))
                            .foregroundStyle(compact ? Theme.dim : .secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        if let download {
                            ProgressView().controlSize(.small)
                            Button(tr("Huỷ", "Cancel")) { download.cancel() }
                        } else {
                            Button(tr("Tải về", "Download")) {
                                failed = false
                                download = Task {
                                    defer { download = nil }
                                    do {
                                        try await AppleSpeech.install(chosen)
                                        self.languages = await AppleSpeech.languages()
                                    } catch { failed = !Task.isCancelled }
                                }
                            }
                        }
                    }
                }
            } else if languages == nil {
                ProgressView().controlSize(.small)
            } else {
                Text(TranscriptionFailure.model.message).foregroundStyle(.secondary)
            }
        }.task {
            let list = await AppleSpeech.languages()
            guard !Task.isCancelled else { return }
            if !list.contains(where: { $0.id == store.config.appleSpeechLanguage }),
               let first = list.first(where: \.installed) ?? list.first {
                store.config.appleSpeechLanguage = first.id
            }
            languages = list
        }
        .onDisappear { download?.cancel() }
    }
}

struct TranscriptDetail: View {
    let request: TranscriptRequest
    var compact = false
    private let transcripts = Transcripts.shared
    @State private var text = ""
    @State private var readFailed = false
    @State private var detectedModel: SpeechModel?
    @State private var refresh = 0
    @State private var textHeight: CGFloat = 0

    static func copy(_ text: String, to pasteboard: NSPasteboard = .general) -> Bool {
        pasteboard.clearContents()
        return pasteboard.setString(text, forType: .string)
    }

    private var transcriptText: some View {
        Text(verbatim: text).textSelection(.enabled).lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    var body: some View {
        let busy = transcripts.contains(request)
        let draft = transcripts.drafts[request]
        let detected = transcripts.detected[request] ?? detectedModel
        let unsaved = transcripts.unsaved[request]
        let voice = Voice.shared
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if compact {
                    Text(tr("Bản chép lời", "Transcript")).font(.headline)
                } else {
                    Button { voice.play(request.audio) } label: {
                        Image(systemName: voice.playing == request.audio ? "stop.fill" : "play.fill")
                    }.disabled(voice.on || voice.starting).accessibilityLabel(tr("Phát hoặc dừng", "Play or stop"))
                    Button { NSWorkspace.shared.activateFileViewerSelecting([request.audio]) } label: {
                        Image(systemName: "folder")
                    }.accessibilityLabel(tr("Hiện trong Finder", "Show in Finder"))
                    Text((detected ?? request.model).title).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                if busy {
                    ProgressView().controlSize(.small)
                    Text(transcripts.active == request ? tr("Đang chép…", "Transcribing…") : tr("Đang chờ", "Queued"))
                    Button(tr("Huỷ", "Cancel")) { transcripts.cancel(request) }
                } else if !text.isEmpty {
                    CopyTranscriptButton(text: text)
                    if !compact && unsaved == nil {
                        Button(tr("Mở .txt", "Open .txt")) { NSWorkspace.shared.open(request.output) }
                    }
                } else if readFailed {
                    Button(tr("Hiện tệp", "Reveal File")) { NSWorkspace.shared.activateFileViewerSelecting([request.output]) }
                } else {
                    Button(transcripts.failures[request] == nil ? tr("Chuyển thành văn bản", "Transcribe") : tr("Thử lại", "Retry")) {
                        transcripts.enqueue(request)
                    }.buttonStyle(.borderedProminent)
                }
            }
            if compact, let detected {
                Text(detected.title).font(.caption).foregroundStyle(.secondary)
            }
            if let failure = transcripts.failures[request] {
                Text(failure.message).foregroundStyle(.secondary)
            } else if readFailed {
                Text(tr("Không đọc được tệp văn bản đã lưu.", "Couldn’t read the saved transcript.")).foregroundStyle(.secondary)
            } else if unsaved != nil {
                Text(tr("Không lưu được tệp. Hãy sao chép văn bản.", "Couldn’t save the file. Copy the text to keep it.")).foregroundStyle(.secondary)
            }
            if let draft, text.isEmpty {
                HStack {
                    Text(tr("Bản nháp trực tiếp", "Live draft")).foregroundStyle(.secondary)
                    Spacer()
                    CopyTranscriptButton(text: draft)
                }
                LiveTranscriptText(text: draft).frame(height: 96)
            }
            if !text.isEmpty {
                if compact {
                    ScrollView {
                        transcriptText.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { textHeight = $0 }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(height: min(112, max(20, textHeight)))
                } else {
                    transcriptText
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh += 1 }
        .task(id: busy ? -1 : refresh) {
            guard !busy else { return }
            text = ""
            detectedModel = nil
            readFailed = false
            if let unsaved { text = unsaved; return }
            guard FileManager.default.fileExists(atPath: request.output.path) else { return }
            let (saved, detected) = await Task.detached { [request] in
                (try? String(contentsOf: request.output, encoding: .utf8), request.detectedModel)
            }.value
            guard !Task.isCancelled else { return }
            text = saved ?? ""
            detectedModel = detected
            readFailed = text.isEmpty
        }
    }
}

/// Expand a recording in place. Reopen saved text without re-running inference.
struct TranscriptButton: View {
    let request: TranscriptRequest
    @Binding var expanded: URL?

    var body: some View {
        let transcripts = Transcripts.shared
        let open = expanded == request.audio
        let title = open ? tr("Ẩn bản chép lời", "Hide transcript")
                         : tr("Chuyển thành văn bản hoặc xem bản đã lưu", "Transcribe or view saved text")
        Button {
            if open { expanded = nil; return }
            expanded = request.audio
            transcripts.selected = request.audio
            if transcripts.unsaved[request] == nil && transcripts.failures[request] == nil { transcripts.enqueue(request) }
        } label: {
            if open { Image(systemName: "text.bubble.fill").foregroundStyle(Store.shared.theme.tint ?? .primary) }
            else if transcripts.contains(request) { ProgressView().controlSize(.mini) }
            else { Image(systemName: "text.bubble") }
        }.buttonStyle(Ghost(pad: 6)).help(title).accessibilityLabel(title)
    }
}
