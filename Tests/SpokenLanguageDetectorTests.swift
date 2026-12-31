import AVFoundation

/// Tests/run.sh Tests/SpokenLanguageDetectorTests.swift. Only synthetic audio in the test profile.
@main enum SpokenLanguageDetectorTests {
    static func main() async throws {
        let detector = try SpokenLanguageDetector()
        // The same phrases as Tests/TinyASR.sh. French checks that detection
        // isn't limited to languages in the bundled transcription packs.
        let fixtures = [
            ("en", "Samantha", "Hello, this is a test of speech recognition. The weather is beautiful today and I am going to the park."),
            ("vi", "Linh", "Xin chào các bạn. Hôm nay là một ngày đẹp trời. Chúng ta cùng đi dạo trong công viên."),
            ("es", "Paulina", "Buenos días a todos. Esta tarde voy a visitar a mis amigos en el parque."),
            ("it", "Alice", "Buongiorno a tutti. Oggi è una bella giornata. Andiamo al parco con gli amici."),
            ("pt", "Luciana", "Bom dia a todos. Hoje é um lindo dia para passear no parque com os amigos."),
            ("fr", "Thomas", "Bonjour à tous. Quel temps magnifique aujourd'hui. Je vais me promener dans le parc avec mes amis.")
        ]
        for (code, voice, text) in fixtures {
            let (samples, source) = try speech(text, voice: voice)
            var live: String?
            for seconds in 1...3 {
                let excerpt = Array(samples.prefix(seconds * 16_000))
                live = try detector.detect(excerpt, final: false)
                let clip = try detector.detect(excerpt, final: true)
                for result in [live, clip].compactMap({ $0 }) {
                    precondition(result == code, "\(code) at \(seconds)s was misclassified as \(result)")
                }
                if seconds == 3 { precondition(clip == code, "Unrecognized 3s clip for \(code)") }
            }
            precondition(live == code, "No live detection after three seconds of \(code)")
            let complete = try detector.detect(samples, final: true)
            precondition(complete == code, "Unrecognized \(code) recording")
            for seconds in [4, 36] {
                let delayed = try detector.detect([Float](repeating: 0, count: seconds * 16_000) + samples, final: true)
                precondition(delayed == code, "\(seconds)s of leading silence masked \(code)")
            }
            try await checkAAC(source, code: code, detector: detector)
            print("Passed \(code) with 1–3s excerpts, full speech, 4s and 36s leading silence and AAC.")
        }

        let silence = [Float](repeating: 0, count: 4 * 16_000)
        var seed: UInt32 = 123
        let noise = silence.map { _ -> Float in
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return (Float(seed) / Float(UInt32.max) - 0.5) * 0.25
        }
        for samples in [[], silence, noise] {
            for final in [false, true] {
                let result = try detector.detect(samples, final: final)
                precondition(result == nil, "Detected a language without speech")
            }
        }
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try detector.detect(silence, final: false)
        }
        do {
            _ = try await cancelled.value
            preconditionFailure("Ignored detector cancellation")
        } catch is CancellationError {}
        print("Passed empty audio, silence, noise and cancellation.")
    }

    private static func checkAAC(_ source: URL, code: String, detector: SpokenLanguageDetector) async throws {
        let encoded = source.deletingPathExtension().appendingPathExtension("m4a")
        let converter = Process()
        converter.executableURL = URL(fileURLWithPath: "/usr/bin/afconvert")
        converter.arguments = ["-f", "m4af", "-d", "aac@48000", "-c", "1", source.path, encoded.path]
        try converter.run()
        converter.waitUntilExit()
        precondition(converter.terminationStatus == 0)
        var samples = [Float]()
        var nextCheck = 2 * 16_000
        var first: String?
        try await TinyASR.readAudio(encoded) { data, count in
            samples.append(contentsOf: UnsafeBufferPointer(start: data, count: count))
            if first == nil && samples.count >= nextCheck {
                first = try detector.detect(samples, final: false)
                nextCheck = samples.count + 16_000
            }
            return true
        }
        let complete = try detector.detect(samples, final: true)
        precondition(first == code && complete == code, "Failed AAC round trip for \(code)")
    }

    private static func speech(_ text: String, voice: String) throws -> ([Float], URL) {
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else {
            fatalError("Run via Tests/run.sh with an isolated profile")
        }
        let url = URL(fileURLWithPath: home).appendingPathComponent("spoken-\(voice).caf")
        let say = Process()
        say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        say.arguments = ["-v", voice, "-o", url.path, "--data-format=LEI16@16000", text]
        try say.run()
        say.waitUntilExit()
        precondition(say.terminationStatus == 0)
        let file = try AVAudioFile(forReading: url)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buffer)
        precondition(buffer.format.channelCount == 1 && buffer.format.sampleRate == 16_000)
        return (Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))), url)
    }
}
