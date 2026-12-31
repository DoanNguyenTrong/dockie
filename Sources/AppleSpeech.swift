import AVFoundation
import Speech

enum AppleSpeechError: Error {
    case unavailable, notInstalled, noSpeech, audio, recognition, download
}

/// Local SpeechAnalyzer modules only. Never use server-backed SFSpeechRecognizer.
enum AppleSpeech {
    struct Language: Identifiable, Equatable, Sendable {
        let id: String
        let installed: Bool
    }

    /// System-wide installations include assets used by other apps. A module's
    /// reservation status alone can report .supported even for those installations.
    static func languages() async -> [Language] {
        guard SpeechTranscriber.isAvailable else { return [] }
        let installed = Set(await SpeechTranscriber.installedLocales.map { $0.identifier(.bcp47) })
        let supported = Set(await SpeechTranscriber.supportedLocales.map { $0.identifier(.bcp47) })
        return supported.sorted().map { Language(id: $0, installed: installed.contains($0)) }
    }

    private static func language(_ id: String) async throws -> Language {
        try Task.checkCancellation()
        let list = await languages()
        try Task.checkCancellation()
        guard let language = list.first(where: { $0.id == id }) else { throw AppleSpeechError.unavailable }
        return language
    }

    /// Only the explicit Download action should call this method.
    static func install(_ id: String) async throws {
        if try await language(id).installed { return }
        let module = SpeechTranscriber(locale: Locale(identifier: id), preset: .transcription)
        do {
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) {
                try Task.checkCancellation()
                try await withTaskCancellationHandler {
                    try await request.downloadAndInstall()
                } onCancel: {
                    request.progress.cancel()
                }
            }
            guard try await language(id).installed else { throw AppleSpeechError.download }
        } catch {
            try Task.checkCancellation()
            throw AppleSpeechError.download
        }
    }

    @concurrent static func transcribe(_ url: URL, language id: String) async throws -> String {
        guard try await language(id).installed else { throw AppleSpeechError.notInstalled }
        let module = SpeechTranscriber(locale: Locale(identifier: id), preset: .transcription)
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [module]) else {
            throw AppleSpeechError.unavailable
        }
        let audio: Audio
        do { audio = try await Audio(url, format: format) }
        catch { try Task.checkCancellation(); throw AppleSpeechError.audio }
        let input = AsyncThrowingStream<AnalyzerInput, Error>(unfolding: { try await audio.next() })
        return try await recognize(module, input: input)
    }

    /// The recording pipeline supplies mono 16 kHz Float samples. Convert on demand
    /// so a long recording doesn't build up a second queue of audio buffers.
    @concurrent static func stream<Input: AsyncSequence & Sendable>(_ input: Input, language id: String,
                                   update: @escaping @Sendable (String) -> Void) async throws where Input.Element == [Float] {
        guard try await language(id).installed else { throw AppleSpeechError.notInstalled }
        let module = SpeechTranscriber(locale: Locale(identifier: id), preset: .progressiveTranscription)
        guard let format = await module.availableCompatibleAudioFormats.first(where: {
            $0.sampleRate == 16_000 && $0.channelCount == 1 && $0.commonFormat == .pcmFormatInt16
        }) else { throw AppleSpeechError.unavailable }
        let buffers = input.filter { !$0.isEmpty }.map { samples in
            try Task.checkCancellation()
            guard let count = AVAudioFrameCount(exactly: samples.count),
                  let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
                  let channel = pcm.int16ChannelData?[0] else { throw AppleSpeechError.audio }
            pcm.frameLength = count
            for (i, sample) in samples.enumerated() {
                let value = sample.isFinite ? min(1, max(-1, sample)) : 0
                channel[i] = Int16((value * Float(Int16.max)).rounded())
            }
            return AnalyzerInput(buffer: pcm)
        }
        _ = try await recognize(module, input: buffers, update: update)
    }

    private static func recognize<Input: AsyncSequence & Sendable>(
        _ module: SpeechTranscriber, input: Input, update: (@Sendable (String) -> Void)? = nil
    ) async throws -> String where Input.Element == AnalyzerInput {
        let analyzer = SpeechAnalyzer(modules: [module])
        return try await withTaskCancellationHandler {
            async let text = collect(module, update: update)
            do {
                try Task.checkCancellation()
                guard let end = try await analyzer.analyzeSequence(input) else { throw AppleSpeechError.noSpeech }
                try Task.checkCancellation()
                try await analyzer.finalizeAndFinish(through: end)
                let transcript = try await text
                try Task.checkCancellation()
                guard !transcript.isEmpty else { throw AppleSpeechError.noSpeech }
                return transcript
            } catch {
                await analyzer.cancelAndFinishNow()
                try Task.checkCancellation()
                throw (error as? AppleSpeechError) ?? .recognition
            }
        } onCancel: {
            Task { await analyzer.cancelAndFinishNow() }
        }
    }

    private static func collect(_ module: SpeechTranscriber, update: (@Sendable (String) -> Void)?) async throws -> String {
        var committed = "", previous = ""
        for try await result in module.results {
            try Task.checkCancellation()
            // Volatile results replace the current phrase. Append it only once it is final.
            let phrase = String(result.text.characters)
            if result.isFinal { committed += phrase }
            if let update {
                let snapshot = (result.isFinal ? committed : committed + phrase).trimmingCharacters(in: .whitespacesAndNewlines)
                if snapshot != previous {
                    previous = snapshot
                    update(snapshot)
                }
            }
        }
        return committed.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Pull a single PCM buffer at a time and mix every audio track. This also
    /// handles two-track MOV files saved when the recording's M4A export failed.
    private actor Audio {
        let reader: AVAssetReader
        let provider: AVAssetReaderOutput.Provider<CMReadySampleBuffer<CMSampleBuffer.DynamicContent>>
        let format: AVAudioFormat

        init(_ url: URL, format: AVAudioFormat) async throws {
            guard url.isFileURL else { throw AppleSpeechError.audio }
            let asset = AVURLAsset(url: url)
            let tracks = try await asset.loadTracks(withMediaType: .audio)
            guard !tracks.isEmpty else { throw AppleSpeechError.audio }
            self.format = format
            reader = try AVAssetReader(asset: asset)
            let output = AVAssetReaderAudioMixOutput(audioTracks: tracks, audioSettings: format.settings)
            guard reader.canAdd(output) else { throw AppleSpeechError.audio }
            provider = reader.outputProvider(for: output)
            try reader.start()
        }

        func next() async throws -> AnalyzerInput? {
            do {
                try Task.checkCancellation()
                guard let sample = try await provider.next() else { return nil }
                return try sample.withUnsafeSampleBuffer { buffer in
                    let count = AVAudioFrameCount(buffer.numSamples)
                    guard let pcm = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count) else { throw AppleSpeechError.audio }
                    pcm.frameLength = count
                    try buffer.copyPCMData(fromRange: 0..<Int(count), into: pcm.mutableAudioBufferList)
                    return AnalyzerInput(buffer: pcm)
                }
            } catch {
                try Task.checkCancellation()
                throw AppleSpeechError.audio
            }
        }
    }
}
