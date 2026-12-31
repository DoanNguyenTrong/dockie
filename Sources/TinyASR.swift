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

    private struct SessionEvent: Decodable {
        let type: String
        let words: [Word]?
        let open: [Word]?
        let tail: [Word]?
    }

    /// Each task owns its model until it has released the session or file handle.
    private static func load(_ model: TinyASRModel) throws -> OpaquePointer {
        try Task.checkCancellation()
        guard let assets = Bundle.main.resourceURL?.appendingPathComponent("TinyASR") else {
            throw TinyASRError.model
        }
        func path(_ name: String) -> String { assets.appendingPathComponent(name).path }
        guard let models = tinyasr_load_file(path(model.pack), path("silero_vad.onnx"), nil, 0) else {
            throw TinyASRError.model
        }
        tinyasr_set_threads(models, 4)
        guard tinyasr_set_para_file(models, path("tinypar.tpar"), nil, 0) == 1 else {
            tinyasr_free(models)
            throw TinyASRError.model
        }
        return models
    }

    private static func append(_ words: [Word], to text: inout String) {
        for word in words {
            if !text.isEmpty, !text.hasSuffix("\n"), word.join != true { text += " " }
            text += word.text
        }
    }

    /// Consume 16 kHz mono PCM. Each update replaces the entire previous preview.
    @concurrent static func stream<Input: AsyncSequence & Sendable>(_ input: Input, model: TinyASRModel,
                                   update: @escaping @Sendable (String) -> Void) async throws where Input.Element == [Float] {
        let models = try load(model)
        defer { tinyasr_free(models) }
        try Task.checkCancellation()
        guard let session = tinyasr_session_new(models, model.rawValue, nil, 0, 0, nil, 0) else {
            throw TinyASRError.model
        }
        defer { tinyasr_session_free(session) }

        let decoder = JSONDecoder()
        var committed = "", preview = ""
        func consume(_ json: UnsafePointer<CChar>?) throws {
            try Task.checkCancellation()
            guard let json, let events = try? decoder.decode([SessionEvent].self, from: Data(bytes: json, count: strlen(json))) else {
                throw TinyASRError.recognition
            }
            // A single push may commit a sentence and revise the tentative suffix several times.
            var next = preview
            for event in events {
                switch event.type {
                case "commit", "replace":
                    guard let words = event.words else { throw TinyASRError.recognition }
                    if event.type == "replace" { committed = "" } // final paragraph formatting
                    append(words, to: &committed)
                    next = committed
                case "partial":
                    guard let open = event.open, let tail = event.tail else { throw TinyASRError.recognition }
                    next = committed
                    append(open, to: &next)
                    append(tail, to: &next)
                case "eou": break // end-of-turn confidence, no text
                default: throw TinyASRError.recognition
                }
            }
            if next != preview {
                preview = next
                update(next.trimmingCharacters(in: .whitespacesAndNewlines))
            }
        }

        // Bound cancellation latency even when the producer delivers a large buffer.
        let chunk = max(1, Int(tinyasr_chunk_ms(models))) * 16
        for try await samples in input {
            try Task.checkCancellation()
            try samples.withUnsafeBufferPointer { pcm in
                guard let base = pcm.baseAddress else { return }
                for offset in stride(from: 0, to: pcm.count, by: chunk) {
                    try consume(tinyasr_session_push(session, base + offset, min(chunk, pcm.count - offset)))
                }
            }
        }
        // A cancelled AsyncStream also exits its loop normally. Only flush a completed recording.
        try Task.checkCancellation()
        try consume(tinyasr_session_finish(session))
        guard !committed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw TinyASRError.noSpeech }
    }

    @concurrent static func transcribe(_ url: URL, model: TinyASRModel) async throws -> String {
        let models = try load(model)
        defer { tinyasr_free(models) }
        guard let file = tinyasr_file_new(models, model.rawValue, 0, nil, 0) else {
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
                append(words, to: &transcript)
                try Task.checkCancellation()
            }
        }

        do {
            try Task.checkCancellation()
            try await readAudio(url) { samples, count in
                tinyasr_file_push(file, samples, count)
                try drain()
                return true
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
    /// A detector can stop decoding as soon as it identifies the language.
    static func readAudio(_ url: URL, consume: (UnsafePointer<Float>, Int) throws -> Bool) async throws {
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
            let more = try sample.withUnsafeSampleBuffer { buffer in
                try buffer.withAudioBufferList(flags: .audioBufferListAssure16ByteAlignment) { audio, _ in
                    guard audio.count == 1, let bytes = audio[0].mData else { throw TinyASRError.audio }
                    return try consume(bytes.assumingMemoryBound(to: Float.self), Int(audio[0].mDataByteSize) / MemoryLayout<Float>.size)
                }
            }
            if !more { break }
        }
    }
}
