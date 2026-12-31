import AVFoundation
import Synchronization

/// A bounded tap on SoundRecorder's serial queue. Only a PCM copy crosses
/// queues, so the capture devices can immediately reuse their sample buffers.
final class LiveAudio: Sendable {
    let samples: AsyncStream<[Float]>
    private let input: AsyncStream<Packet>.Continuation
    private let mic: Bool, system: Bool

    init(mic: Bool, system: Bool) {
        self.mic = mic
        self.system = system
        let (packets, input) = AsyncStream<Packet>.makeStream(bufferingPolicy: .bufferingNewest(64))
        self.input = input
        // Keep at most four seconds for a recognizer that falls behind.
        let (samples, output) = AsyncStream<[Float]>.makeStream(bufferingPolicy: .bufferingNewest(80))
        self.samples = samples
        output.onTermination = { _ in input.finish() }
        Task.detached(priority: .userInitiated) {
            let mixer = Mixer(both: mic && system, output: output)
            let microphone = Track(), speaker = Track()
            for await packet in packets {
                (packet.system ? speaker : microphone).append(packet, to: mixer)
            }
            microphone.drain(to: mixer)
            speaker.drain(to: mixer)
            mixer.finish()
        }
    }

    func append(_ sample: CMSampleBuffer, system: Bool) {
        guard system ? self.system : mic, sample.dataReadiness == .ready,
              let description = sample.formatDescription, description.mediaType == .audio,
              description.mediaSubType == .linearPCM else { return }
        let format = AVAudioFormat(cmAudioFormatDescription: description)
        let frames = sample.numSamples
        // Bound the memory copied on the capture queue even for a bad packet.
        guard frames > 0, Double(frames) <= format.sampleRate, frames <= 192_000,
              sample.totalSampleSize <= 2 * 1024 * 1024,
              let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames)) else { return }
        pcm.frameLength = AVAudioFrameCount(frames)
        do {
            try sample.copyPCMData(fromRange: 0..<frames, into: pcm.mutableAudioBufferList)
        } catch { return }
        input.yield(Packet(pcm: pcm, pts: sample.presentationTimeStamp, system: system))
    }

    func finish() { input.finish() }
    deinit { finish() }

    // The PCM copy belongs exclusively to this packet and is read-only after yield.
    private struct Packet: @unchecked Sendable {
        let pcm: AVAudioPCMBuffer
        let pts: CMTime
        let system: Bool
    }

    /// Each capture device needs its own continuous resampler. Carry fractional
    /// frame counts across callbacks and restart on a device change or a gap.
    private final class Track {
        private static let mono = AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1)!
        private var converter: AVAudioConverter?
        private var expected: Int?
        private var position = 0

        func append(_ packet: Packet, to mixer: Mixer) {
            let pcm = packet.pcm
            let time = packet.pts.convertScale(16_000, method: .default)
            let start = time.isNumeric ? Int(time.value) : (expected ?? mixer.end)
            guard (Int.min / 4 ... Int.max / 4).contains(start) else { return }
            if converter?.inputFormat != pcm.format || abs(start - (expected ?? start)) > 2 {
                drain(to: mixer)
                converter = AVAudioConverter(from: pcm.format, to: Self.mono)
                converter?.downmix = true
                position = start
            }
            expected = start + Int((Double(pcm.frameLength) * 16_000 / pcm.format.sampleRate).rounded())
            convert(packet, to: mixer)
            mixer.publish(upTo: start)
        }

        func drain(to mixer: Mixer) {
            convert(nil, to: mixer)
            converter = nil
        }

        private func convert(_ packet: Packet?, to mixer: Mixer) {
            guard let converter, let buffer = AVAudioPCMBuffer(pcmFormat: Self.mono, frameCapacity: 2048) else { return }
            // AVAudioConverter may pull repeatedly, including after the input
            // buffer has been exhausted. Supply each packet exactly once.
            let supplied = Atomic(false)
            while true {
                let status = converter.convert(to: buffer, error: nil) { _, status in
                    guard let packet else { status.pointee = .endOfStream; return nil }
                    if supplied.exchange(true, ordering: .relaxed) { status.pointee = .noDataNow; return nil }
                    status.pointee = .haveData
                    return packet.pcm
                }
                guard status != .error, buffer.frameLength > 0, let data = buffer.floatChannelData else { return }
                let frames = UnsafeBufferPointer(start: data[0], count: Int(buffer.frameLength))
                mixer.add(frames, at: position)
                position += frames.count
                if status != .haveData { return }
            }
        }
    }

    /// Align on presentation time, independent of callback order. With two
    /// sources allow 200 ms of skew, then keep going even if one goes silent.
    private final class Mixer {
        private let output: AsyncStream<[Float]>.Continuation
        private let both: Bool
        private var pending = [Float]()
        private var start = 0
        private var emitted = false
        var end: Int { start + pending.count }

        init(both: Bool, output: AsyncStream<[Float]>.Continuation) {
            self.both = both
            self.output = output
        }

        func add(_ frames: UnsafeBufferPointer<Float>, at time: Int) {
            // Do not allocate a recording-length silence after a clock jump.
            if (!emitted && pending.isEmpty) || time > end + 16_000 {
                flush()
                start = time
            }
            if !emitted, time < start, start - time <= 16_000 {
                pending.insert(contentsOf: repeatElement(0, count: start - time), at: 0)
                start = time
            }
            let offset = time - start
            let needed = offset + frames.count
            guard needed > 0 else { return } // Late data already sent to ASR.
            if needed > pending.count {
                pending.append(contentsOf: repeatElement(0, count: needed - pending.count))
            }
            let gain: Float = both ? 0.5 : 1
            for i in max(0, -offset)..<frames.count where frames[i].isFinite {
                pending[offset + i] += gain * frames[i]
            }
        }

        func publish(upTo packetStart: Int) {
            let ready = both ? min(end, packetStart - 3200) : end
            while start + 800 <= ready { emit(800) }
        }

        private func emit(_ count: Int) {
            let chunk = pending.prefix(count).map { $0.isFinite ? max(-1, min(1, $0)) : 0 }
            output.yield(chunk)
            pending.removeFirst(count)
            start += count
            emitted = true
        }

        private func flush() {
            while !pending.isEmpty { emit(min(800, pending.count)) }
        }

        func finish() {
            flush()
            output.finish()
        }
    }
}
