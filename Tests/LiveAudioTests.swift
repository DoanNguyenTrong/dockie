import AVFoundation

@main struct LiveAudioTests {
    /// 100 ms of interleaved Int16 microphone or planar Float32 system audio.
    static func packet(_ index: Int, _ values: [Float], rate: Int = 48_000) throws -> CMSampleBuffer {
        let mic = values.count == 1
        let format = AVAudioFormat(commonFormat: mic ? .pcmFormatInt16 : .pcmFormatFloat32,
                                   sampleRate: Double(rate), channels: AVAudioChannelCount(values.count),
                                   interleaved: mic)!
        let count = rate / 10
        let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!
        pcm.frameLength = pcm.frameCapacity
        if mic {
            pcm.int16ChannelData![0].update(repeating: Int16(values[0] * 32_768), count: count)
        } else {
            for (channel, value) in values.enumerated() {
                pcm.floatChannelData![channel].update(repeating: value, count: count)
            }
        }
        let timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: CMTimeScale(rate)),
                                        presentationTimeStamp: CMTime(value: Int64(index), timescale: 10),
                                        decodeTimeStamp: .invalid)
        let sample = try CMSampleBuffer(dataBuffer: nil, formatDescription: format.formatDescription,
                                        numSamples: count, sampleTimings: [timing], sampleSizes: [])
        try sample.setDataBuffer(fromAudioBufferList: pcm.audioBufferList)
        try sample.setDataReadiness(.ready)
        return sample
    }

    static func collect(_ audio: LiveAudio) async -> [Float] {
        audio.finish()
        var result = [Float]()
        for await chunk in audio.samples {
            precondition(!chunk.isEmpty && chunk.count <= 800)
            precondition(chunk.allSatisfy { $0.isFinite && abs($0) <= 1 })
            result += chunk
        }
        return result
    }

    static func main() async throws {
        let mic = LiveAudio(mic: true, system: false)
        mic.append(try packet(0, [-0.5, -0.5]), system: true)
        for i in 0..<10 { mic.append(try packet(i, [0.5], rate: 44_100), system: false) }
        let voice = await collect(mic)
        precondition(abs(voice.count - 16_000) < 3 && abs(voice[8000] - 0.5) < 0.01)

        let system = LiveAudio(mic: false, system: true)
        system.append(try packet(0, [0.5]), system: false)
        system.append(try packet(0, [0, 0.5]), system: true)
        let right = await collect(system)
        precondition(abs(right.count - 1600) < 3 && abs(right[800] - 0.25) < 0.01)

        // System callbacks arrive first but carry timestamps 100 ms later.
        let both = LiveAudio(mic: true, system: true)
        for i in 0..<6 {
            both.append(try packet(i + 1, [-0.5, -0.5]), system: true)
            both.append(try packet(i, [0.5], rate: 44_100), system: false)
        }
        let mixed = await collect(both)
        precondition(abs(mixed.count - 11_200) < 3)
        precondition(abs(mixed[800] - 0.25) < 0.01 && abs(mixed[4000]) < 0.01 && abs(mixed[10400] + 0.25) < 0.01)

        // A brief gap stays silent. A clock jump must not allocate hours of zeros.
        let gap = LiveAudio(mic: true, system: false)
        gap.append(try packet(0, [0.5]), system: false)
        gap.append(try packet(2, [-0.5], rate: 16_000), system: false)
        gap.append(try packet(50_000, [0.25]), system: false)
        let resumed = await collect(gap)
        precondition(resumed.count == 6400 && resumed[2400] == 0)
        precondition(abs(resumed[4000] + 0.5) < 0.01 && abs(resumed[5600] - 0.25) < 0.01)

        let invalid = LiveAudio(mic: false, system: true)
        for (i, value) in [Float(2), -2, .nan, .infinity].enumerated() {
            invalid.append(try packet(i, [value, value], rate: 16_000), system: true)
        }
        let clipped = await collect(invalid)
        precondition(clipped.count == 6400 && clipped[800] == 1 && clipped[2400] == -1)
        precondition(clipped[4000] == 0 && clipped[5600] == 0)

        // With one missing device the other must still reach ASR before finish.
        let silentDevice = LiveAudio(mic: true, system: true)
        for i in 0..<5 { silentDevice.append(try packet(i, [0.5]), system: false) }
        var reader = silentDevice.samples.makeAsyncIterator()
        let live = await reader.next()
        precondition(live?.count == 800 && abs(live![400] - 0.25) < 0.01)
        silentDevice.finish()

        // Simulate a slow reader by letting five seconds of audio queue up.
        let slow = LiveAudio(mic: true, system: false)
        for i in 0..<50 { slow.append(try packet(i, [i < 10 ? -0.5 : 0.5]), system: false) }
        slow.finish()
        slow.append(try packet(50, [-0.5]), system: false)
        try await Task.sleep(for: .milliseconds(250))
        let recent = await collect(slow)
        precondition(recent.count == 64_000 && recent[800] > 0 && recent.last! > 0)
        print("Passed live audio conversion, mixing, clock gaps, clipping and stream shutdown checks.")
    }
}
