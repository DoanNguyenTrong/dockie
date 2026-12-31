import AVFoundation

/// Tests/run.sh Tests/AutoLanguageTests.swift uses a disposable profile and synthetic audio.
@main @MainActor enum AutoLanguageTests {
    static func main() async throws {
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else { fatalError("Use Tests/run.sh") }
        // The popup and Settings bind the same preference, independently for each engine.
        var config = Config()
        config.speechModel = .tinyASR(.vi)
        config.speechModel = .automatic(.tinyASR)
        config.speechModel = .apple("en-US")
        config.speechEngine = .tinyASR
        precondition(config.speechModel == .automatic(.tinyASR) && config.tinyASRModel == .vi)
        config.speechModel = .automatic(.apple)
        config.speechModel = .tinyASR(.en)
        var savedConfig = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(config))
        precondition(savedConfig.speechModel == .tinyASR(.en))
        savedConfig.speechEngine = .apple
        precondition(savedConfig.speechModel == .automatic(.apple) && savedConfig.appleSpeechLanguage == "en-US")

        let folder = URL(fileURLWithPath: home)
        let english = try speech(in: folder, name: "en", voice: "Samantha",
                                 text: "The weather is beautiful today and we are going to the park.")
        let vietnamese = try speech(in: folder, name: "vi", voice: "Linh",
                                    text: "Xin chào các bạn. Hôm nay là một ngày đẹp trời. Chúng ta cùng đi dạo trong công viên.")
        let silence = try speech(in: folder, name: "silence", voice: "Samantha", text: "[[slnc 4000]]")
        let quiet = try samples(silence)
        let (input, feed) = AsyncStream<[Float]>.makeStream()
        let stopped = LiveTranscript(model: .automatic(.tinyASR), input: input)
        feed.yield(quiet)
        stopped.stop()
        feed.finish()

        let manual = TranscriptRequest(audio: english, model: .tinyASR(.en))
        try manual.save("An edited English transcript")
        let automatic = TranscriptRequest(audio: english, model: .automatic(.tinyASR))
        precondition(manual.output != automatic.output && automatic.detectedModel == nil)

        let queue = Transcripts.shared
        queue.enqueue(automatic, draft: "Pending preview", detectedModel: .tinyASR(.en))
        queue.cancel(automatic)
        try await waitForQueue()
        precondition(queue.drafts.isEmpty && queue.detected.isEmpty && queue.failures.isEmpty)
        precondition(!FileManager.default.fileExists(atPath: automatic.output.path))

        try await check(english, silence: quiet, engine: .tinyASR, language: "en", first: "weather", last: "park")
        try await check(vietnamese, silence: quiet, engine: .tinyASR, language: "vi", first: "chào", last: "công viên")
        if await AppleSpeech.languages().contains(where: { $0.installed && $0.id.hasPrefix("en-") }) {
            try await check(english, silence: quiet, engine: .apple, language: "en", first: "weather", last: "park")
        } else {
            print("Skipping Apple live detection. No English speech assets installed.")
        }
        let original = try String(contentsOf: manual.output, encoding: .utf8)
        precondition(original == "An edited English transcript" && manual.detectedModel == nil)
        precondition(TranscriptRequest.savedFiles(for: english).contains(automatic.output.standardizedFileURL))

        let silent = TranscriptRequest(audio: silence, model: .automatic(.tinyASR))
        queue.enqueue(silent)
        try await waitForQueue()
        precondition(queue.failures[silent] == .noSpeech && silent.detectedModel == nil)
        precondition(!FileManager.default.fileExists(atPath: silent.output.path))
        precondition(stopped.detectedModel == nil && stopped.text.isEmpty && stopped.failure == nil)
        print("Passed manual transcript isolation, cancellation and silent recording checks.")
    }

    private static func check(_ url: URL, silence: [Float], engine: SpeechEngine, language: String,
                              first: String, last: String) async throws {
        let recording = try samples(url)
        let (input, feed) = AsyncStream<[Float]>.makeStream()
        let live = LiveTranscript(model: .automatic(engine), input: input)
        func send(_ pcm: [Float]) {
            for i in stride(from: 0, to: pcm.count, by: 800) {
                feed.yield(Array(pcm[i..<min(i + 800, pcm.count)]))
            }
        }

        send(silence)
        try await Task.sleep(for: .milliseconds(300))
        precondition(live.text.isEmpty && live.detectedModel == nil && live.failure == nil,
                     "Leading silence triggered detection on \(engine)")
        send(recording)
        send(silence)
        // Wait for late words with the stream still open. Early words have to be replayed
        // after detection, even when the detector consumed several seconds of audio.
        for _ in 0..<400 {
            if live.failure != nil || (live.detectedModel != nil && live.text.localizedStandardContains(last)) { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        guard let detected = live.detectedModel, let code = detected.languageCode else {
            preconditionFailure("No \(language) detection on \(engine), failure \(String(describing: live.failure))")
        }
        precondition(detected.engine == engine && (code == language || code.hasPrefix(language + "-")),
                     "Expected \(language) on \(engine), got \(detected)")
        let draft = live.text
        precondition(live.failure == nil && draft.localizedStandardContains(first) && draft.localizedStandardContains(last),
                     "Incomplete \(engine) live transcript: \(draft)")
        feed.finish()
        await live.finish()
        precondition(live.failure == nil && live.text.localizedStandardContains(first) && live.text.localizedStandardContains(last),
                     "Incomplete finalized preview: \(live.text)")

        let request = TranscriptRequest(audio: url, model: .automatic(engine))
        let queue = Transcripts.shared
        if engine == .apple {
            // A normal stop can reuse the live language. The saved text must still come from the file.
            queue.enqueue(request, draft: "Preview only", detectedModel: detected)
        } else {
            // Stopping before detection must also work, with no live hint.
            queue.enqueue(request)
        }
        try await waitForQueue()
        precondition(queue.failures[request] == nil, "Auto queue failed: \(String(describing: queue.failures[request]))")
        precondition(queue.drafts[request] == nil && queue.detected[request] == nil)
        let saved = try String(contentsOf: request.output, encoding: .utf8)
        precondition(saved.localizedStandardContains(first) && saved.localizedStandardContains(last),
                     "Incomplete saved transcript: \(saved)")
        let reopened = TranscriptRequest(audio: url, model: .automatic(engine))
        precondition(reopened.detectedModel == detected, "Detected language missing from \(request.output.lastPathComponent)")
        print("Passed live and saved automatic speech recognition for \(code) on \(engine).")
    }

    private static func waitForQueue() async throws {
        for _ in 0..<400 {
            if !Transcripts.shared.isBusy { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        preconditionFailure("Timed out waiting for transcript queue")
    }

    private static func speech(in folder: URL, name: String, voice: String, text: String) throws -> URL {
        let url = folder.appendingPathComponent(name + ".wav")
        let say = Process()
        say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        say.arguments = ["-v", voice, "-o", url.path, "--file-format=WAVE", "--data-format=LEI16@16000", text]
        try say.run()
        say.waitUntilExit()
        precondition(say.terminationStatus == 0)
        return url
    }

    private static func samples(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buffer)
        precondition(buffer.format.sampleRate == 16_000 && buffer.format.channelCount == 1)
        return Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    }
}
