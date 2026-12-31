import AVFoundation

// Each recognition pass needs one explicit language, even for the multilingual pack.
enum TinyASRModel: String, Codable, CaseIterable, Sendable {
    case vi, en, es, it, pt

    fileprivate var pack: String { self == .vi ? "vi.tzf" : "en-es-it-pt.tzf" }
}

enum TinyASRError: Error {
    case model, audio, recognition, noSpeech
}

enum TinyASR {
    private struct Word: Decodable {
        let text: String
        let join: Bool?
    }

    /// Load the selected model only for this recording. All handles stay local to the task.
    @concurrent static func transcribe(_ url: URL, model: TinyASRModel) async throws -> String {
        try Task.checkCancellation()
        guard let assets = Bundle.main.resourceURL?.appendingPathComponent("TinyASR") else {
            throw TinyASRError.model
        }
        func path(_ name: String) -> String { assets.appendingPathComponent(name).path }
        guard let models = tinyasr_load_file(path(model.pack), path("silero_vad.onnx"), nil, 0) else {
            throw TinyASRError.model
        }
        defer { tinyasr_free(models) }
        tinyasr_set_threads(models, 4)
        guard tinyasr_set_para_file(models, path("tinypar.tpar"), nil, 0) == 1,
              let file = tinyasr_file_new(models, model.rawValue, 0, nil, 0) else {
            throw TinyASRError.model
        }
        defer { tinyasr_file_free(file) }

        var transcript = ""
        let decoder = JSONDecoder()
        func drain() throws {
            try Task.checkCancellation()
            while let json = tinyasr_file_next(file) {
                // The C string is valid only until the next API call on this handle.
                guard let words = try? decoder.decode([Word].self, from: Data(bytes: json, count: strlen(json))) else {
                    throw TinyASRError.recognition
                }
                for word in words {
                    if !transcript.isEmpty, !transcript.hasSuffix("\n"), word.join != true { transcript += " " }
                    transcript += word.text
                }
                try Task.checkCancellation()
            }
        }

        do {
            try Task.checkCancellation()
            try await readAudio(url) { samples, count in
                tinyasr_file_push(file, samples, count)
                try drain()
            }
        } catch let error as TinyASRError {
            throw error
        } catch {
            try Task.checkCancellation()
            throw TinyASRError.audio
        }
        tinyasr_file_finish(file)
        try drain()
        let text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw TinyASRError.noSpeech }
        return text
    }

    /// Decode AAC and mix all audio tracks (including the recorder's fallback MOV)
    /// to 16 kHz mono floats, without holding the whole recording in memory.
    private static func readAudio(_ url: URL, consume: (UnsafePointer<Float>, Int) throws -> Void) async throws {
        let asset = AVURLAsset(url: url)
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        guard !tracks.isEmpty else { throw TinyASRError.audio }
        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderAudioMixOutput(audioTracks: tracks, audioSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true, AVLinearPCMIsBigEndianKey: false
        ])
        guard reader.canAdd(output) else { throw TinyASRError.audio }
        let provider = reader.outputProvider(for: output)
        try reader.start()
        defer { reader.cancelReading() }
        while let sample = try await provider.next() {
            try Task.checkCancellation()
            try sample.withUnsafeSampleBuffer { buffer in
                try buffer.withAudioBufferList(flags: .audioBufferListAssure16ByteAlignment) { audio, _ in
                    guard audio.count == 1, let bytes = audio[0].mData else { throw TinyASRError.audio }
                    try consume(bytes.assumingMemoryBound(to: Float.self), Int(audio[0].mDataByteSize) / MemoryLayout<Float>.size)
                }
            }
        }
    }
}
