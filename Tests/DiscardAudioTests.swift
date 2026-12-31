import AVFoundation

/// Tests/run.sh Tests/DiscardAudioTests.swift. Feed synthetic PCM without opening capture devices.
@main enum DiscardAudioTests {
    static func packet(channels: AVAudioChannelCount) throws -> CMSampleBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: channels)!
        let count = 9600
        let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!
        pcm.frameLength = pcm.frameCapacity
        for channel in 0..<Int(channels) {
            pcm.floatChannelData![channel].update(repeating: 0.25, count: count)
        }
        let timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 48_000),
                                        presentationTimeStamp: .zero, decodeTimeStamp: .invalid)
        let sample = try CMSampleBuffer(dataBuffer: nil, formatDescription: format.formatDescription,
                                        numSamples: count, sampleTimings: [timing], sampleSizes: [])
        try sample.setDataBuffer(fromAudioBufferList: pcm.audioBufferList)
        try sample.setDataReadiness(.ready)
        return sample
    }

    static func main() async throws {
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else { fatalError("Use Tests/run.sh") }
        let folder = URL(fileURLWithPath: home).appendingPathComponent(UUID().uuidString)
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let audio = folder.appendingPathComponent("audio.m4a")
        let mic = try packet(channels: 1), system = try packet(channels: 2)
        func exists(_ url: URL) -> Bool { fm.fileExists(atPath: url.path) }

        let empty = try SoundRecorder(nil, mic: nil, system: true)
        let received = await empty.stop()
        precondition(!received && empty.savedURL == nil && empty.testOutput == nil)

        for discard in [false, true] {
            let live = LiveAudio(mic: false, system: true)
            let recorder = try SoundRecorder(discard ? audio : nil, mic: nil, system: true, live: live)
            precondition((recorder.testOutput != nil) == discard)
            recorder.testAppend(system, system: true)
            let ok = await recorder.stop(discardAudio: discard)
            precondition(ok && recorder.hasSound && recorder.savedURL == nil && !exists(audio))
            recorder.testAppend(system, system: true)
            var frames = [Float]()
            for await chunk in live.samples { frames += chunk }
            precondition(frames.count == 3200 && abs(frames[1600] - 0.25) < 0.001)
        }
        let input = LiveAudio(mic: true, system: true)
        let text = try SoundRecorder(testURL: nil, mic: true, system: true, live: input)
        precondition(text.testOutput == nil)
        text.testAppend(mic, system: false)
        text.testAppend(system, system: true)
        let heardBoth = await text.stop()
        var combined = [Float]()
        for await chunk in input.samples { combined += chunk }
        precondition(heardBoth && text.savedURL == nil && combined.count == 3200)
        precondition(abs(combined[1600] - 0.25) < 0.001)
        print("Passed text-only and discard with a flushed recognition stream.")

        let interrupted = try SoundRecorder(audio, mic: nil, system: true)
        let started = await interrupted.stop(discardAudio: true)
        precondition(!started && !exists(audio) && interrupted.savedURL == nil)

        let other = Data("An existing file must survive".utf8)
        try other.write(to: audio)
        do {
            _ = try SoundRecorder(audio, mic: nil, system: true)
            preconditionFailure("A writer must not replace an existing file")
        } catch {}
        let mixed = try SoundRecorder(testURL: audio, mic: true, system: true)
        guard let temp = mixed.testOutput else { fatalError("Missing temporary MOV") }
        precondition(temp.pathExtension == "mov" && temp != audio)
        mixed.testAppend(mic, system: false)
        mixed.testAppend(system, system: true)
        let ok = await mixed.stop(discardAudio: true)
        let contents = try Data(contentsOf: audio)
        precondition(ok && mixed.savedURL == nil && !exists(temp) && contents == other)
        precondition(!exists(audio.deletingPathExtension().appendingPathExtension("mov")))
        print("Passed empty and mixed recording discard without touching the export destination.")

        for both in [false, true] {
            let url = folder.appendingPathComponent(both ? "both.m4a" : "single.m4a")
            let normal = try SoundRecorder(testURL: url, mic: both, system: true)
            if both { normal.testAppend(mic, system: false) }
            normal.testAppend(system, system: true)
            let saved = await normal.stop()
            precondition(saved && normal.savedURL == url && exists(url))
            let duration = try await AVURLAsset(url: url).load(.duration)
            precondition(duration.seconds > 0.1)
        }
        print("Passed normal single-source and mixed M4A saves.")
    }
}
