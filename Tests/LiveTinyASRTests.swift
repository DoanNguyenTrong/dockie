import AVFoundation
import os

/// Tests/run.sh Tests/LiveTinyASRTests.swift. Only generated speech in the disposable test profile.
@main enum LiveTinyASRTests {
    static func main() async throws {
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else { fatalError("Use Tests/run.sh") }
        let samples = try speech(in: URL(fileURLWithPath: home))
        let (input, audio) = AsyncStream<[Float]>.makeStream()
        let results = OSAllocatedUnfairLock(initialState: [String]())
        let recognition = Task {
            try await TinyASR.stream(input, model: .en) { text in results.withLock { $0.append(text) } }
        }

        // Withhold most of the first sentence. A file-only decoder cannot satisfy this check.
        let split = 2 * 16_000
        audio.yield([])
        audio.yield(Array(samples.prefix(split)))
        for _ in 0..<400 {
            if results.withLock({ $0.contains { $0.localizedCaseInsensitiveContains("weather") } }) { break }
            try await Task.sleep(for: .milliseconds(25))
        }
        let early = results.withLock { $0 }
        for i in stride(from: split, to: samples.count, by: 749) {
            audio.yield(Array(samples[i..<min(i + 749, samples.count)]))
        }
        audio.finish()
        try await recognition.value
        precondition(early.contains { $0.localizedCaseInsensitiveContains("weather") }, "No live preview: \(early)")
        let updates = results.withLock { $0 }
        let final = updates.last!.lowercased()
        precondition(zip(updates, updates.dropFirst()).allSatisfy { $0 != $1 }, "Duplicate preview")
        for word in ["weather", "park", "station"] {
            precondition(final.components(separatedBy: word).count == 2, "Missing or repeated \(word): \(final)")
        }
        print("Passed live preview before end of speech, revisions and final transcript (\(updates.count) updates).")

        let (silence, quiet) = AsyncStream<[Float]>.makeStream()
        quiet.yield(Array(repeating: 0, count: 32_000))
        quiet.finish()
        do {
            try await TinyASR.stream(silence, model: .en) { _ in preconditionFailure("Text from silence") }
            preconditionFailure("Expected no speech")
        } catch TinyASRError.noSpeech {}

        // Cancellation while waiting for the microphone must not require the producer to finish.
        let (idle, producer) = AsyncStream<[Float]>.makeStream()
        let job = Task {
            try await TinyASR.stream(idle, model: .vi) { _ in preconditionFailure("Text from idle input") }
        }
        try await Task.sleep(for: .milliseconds(300))
        job.cancel()
        do { try await job.value; preconditionFailure("Ignored cancellation") } catch is CancellationError {}
        producer.finish()
        print("Passed live silence and cancellation checks.")
    }

    private static func speech(in folder: URL) throws -> [Float] {
        func run(_ path: String, _ arguments: [String]) throws {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: path)
            task.arguments = arguments
            try task.run()
            task.waitUntilExit()
            precondition(task.terminationStatus == 0)
        }
        let source = folder.appendingPathComponent("live.aiff")
        let wav = folder.appendingPathComponent("live.wav")
        try run("/usr/bin/say", ["-v", "Samantha", "-o", source.path,
            "The weather is beautiful today and we are going to the park. [[slnc 900]] The train will arrive at the station tomorrow morning."])
        try run("/usr/bin/afconvert", ["-f", "WAVE", "-d", "LEI16@16000", "-c", "1", source.path, wav.path])
        let file = try AVAudioFile(forReading: wav)
        let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: buffer)
        precondition(buffer.format.sampleRate == 16_000 && buffer.format.channelCount == 1)
        return Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
    }
}
