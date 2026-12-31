import AVFoundation
import os

@main enum LiveAppleSpeechTests {
    static func main() async throws {
        let languages = await AppleSpeech.languages()
        if let missing = languages.first(where: { !$0.installed }) {
            do {
                try await AppleSpeech.stream(AsyncStream { $0.finish() }, language: missing.id) { _ in
                    preconditionFailure("Unexpected result without installed assets")
                }
                preconditionFailure("Missing asset accepted")
            } catch AppleSpeechError.notInstalled {}
        }
        guard let language = languages.first(where: { $0.installed && $0.id == "en-US" }) ??
                languages.first(where: { $0.installed && $0.id.hasPrefix("en-") }) else {
            print("Skipping live recognition. No installed English assets.")
            return
        }
        do {
            try await AppleSpeech.stream(AsyncStream { $0.finish() }, language: language.id) { _ in
                preconditionFailure("Unexpected result without audio")
            }
            preconditionFailure("Empty input accepted")
        } catch AppleSpeechError.noSpeech {}

        let samples = try fixture()
        let updates = OSAllocatedUnfairLock(initialState: [String]())
        let (input, feed) = AsyncStream<[Float]>.makeStream()
        let job = Task {
            try await AppleSpeech.stream(input, language: language.id) { text in
                updates.withLock { $0.append(text) }
            }
        }
        feed.yield([])
        // Withhold the second sentence until live results arrive.
        let split = 2 * 16_000
        feed.yield(Array(samples.prefix(split)))
        for _ in 0..<200 {
            if updates.withLock({ $0.count >= 2 }) { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        let live = updates.withLock { $0 }
        for i in stride(from: split, to: samples.count, by: 800) {
            feed.yield(Array(samples[i..<min(i + 800, samples.count)]))
        }
        feed.finish()
        try await job.value
        let snapshots = updates.withLock { $0 }
        precondition(live.count >= 2, "No partial speech during the recording")
        precondition(!zip(snapshots, snapshots.dropFirst()).contains { $0 == $1 })
        let final = snapshots.last!.lowercased()
        for word in ["weather", "train"] {
            precondition(final.components(separatedBy: word).count == 2, "Missing or repeated phrase in \(final)")
        }
        print("Passed live partials and final transcript with \(snapshots.count) updates.")

        // Cancellation must not depend on a final microphone callback or finish().
        let (idle, held) = AsyncStream<[Float]>.makeStream()
        let waiting = Task {
            try await AppleSpeech.stream(idle, language: language.id) { _ in }
        }
        held.yield(Array(repeating: 0, count: 1600))
        try await Task.sleep(for: .milliseconds(500))
        let start = ContinuousClock.now
        waiting.cancel()
        do { try await waiting.value; preconditionFailure("Ignored cancellation") }
        catch is CancellationError {}
        held.finish()
        precondition(start.duration(to: .now) < .seconds(2))
        print("Passed cancellation while waiting for live input.")
    }

    /// Generate speech directly into the test profile, never through the speakers.
    private static func fixture() throws -> [Float] {
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else { fatalError("Use Tests/run.sh") }
        let url = URL(fileURLWithPath: home).appendingPathComponent("live-speech.wav")
        let say = Process()
        say.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        say.arguments = ["-v", "Samantha", "-o", url.path, "--file-format=WAVE", "--data-format=LEI16@16000",
                         "The weather is beautiful today. [[slnc 1900]] Our train leaves the station at ten o'clock."]
        try say.run()
        say.waitUntilExit()
        precondition(say.terminationStatus == 0)
        let file = try AVAudioFile(forReading: url)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buffer)
        precondition(buffer.format.sampleRate == 16_000 && buffer.format.channelCount == 1)
        return Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    }
}
