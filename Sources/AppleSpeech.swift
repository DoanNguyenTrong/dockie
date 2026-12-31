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
        let analyzer = SpeechAnalyzer(modules: [module])
        return try await withTaskCancellationHandler {
            do {
                try Task.checkCancellation()
                async let text = collect(module)
                let input = AsyncThrowingStream<AnalyzerInput, Error>(unfolding: { try await audio.next() })
                guard let end = try await analyzer.analyzeSequence(input) else {
                    await analyzer.cancelAndFinishNow()
                    throw AppleSpeechError.noSpeech
                }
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

    private static func collect(_ module: SpeechTranscriber) async throws -> String {
        var text = ""
        for try await result in module.results where result.isFinal {
            try Task.checkCancellation()
            text += String(result.text.characters)
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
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
