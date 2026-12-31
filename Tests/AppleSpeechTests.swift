import AVFoundation

@main enum AppleSpeechTests {
    static func main() async throws {
        let directory = URL(fileURLWithPath: CommandLine.arguments[1])
        let sample = directory.appendingPathComponent("sample.m4a")
        let silence = directory.appendingPathComponent("silence.m4a")
        let languages = await AppleSpeech.languages()
        let ids = languages.map(\.id)
        precondition(ids == Array(Set(ids)).sorted())
        print("Available locales:", ids.count, "Installed:", languages.filter(\.installed).count)

        func expect(_ url: URL, _ language: String, _ failure: AppleSpeechError) async throws {
            do {
                _ = try await AppleSpeech.transcribe(url, language: language)
                preconditionFailure("Unexpected success for \(language)")
            } catch let error as AppleSpeechError {
                precondition(error == failure, "Expected \(failure), got \(error)")
            }
        }
        try await expect(sample, "xx-no-such-language", .unavailable)
        if let missing = languages.first(where: { !$0.installed }) {
            try await expect(sample, missing.id, .notInstalled)
        }
        let job = Task { try await AppleSpeech.transcribe(sample, language: "en-US") }
        job.cancel()
        do { _ = try await job.value; preconditionFailure("Ignored cancellation") } catch is CancellationError {}
        print("Passed locale, unavailable asset and cancellation checks.")

        guard let en = languages.first(where: { $0.id.hasPrefix("en-") && $0.installed }) else {
            print("Skipping recognition. No English assets are installed and this test never downloads them.")
            return
        }
        let language = languages.first(where: { $0.id == "en-US" && $0.installed })?.id ?? en.id
        let text = try await AppleSpeech.transcribe(sample, language: language)
        print(language, text)
        precondition(text.localizedCaseInsensitiveContains("weather"))
        try await expect(silence, language, .noSpeech)
        try await expect(directory.appendingPathComponent("missing.m4a"), language, .audio)
        // Put speech exclusively on the second track of the recorder's fallback format.
        let composition = AVMutableComposition()
        for input in [silence, sample] {
            let asset = AVURLAsset(url: input)
            let source = try await asset.loadTracks(withMediaType: .audio).first!
            let track = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
            try track.insertTimeRange(try await source.load(.timeRange), of: source, at: .zero)
        }
        let movie = directory.appendingPathComponent("both.mov")
        let export = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough)!
        try await export.export(to: movie, as: .mov)
        let mixed = try await AppleSpeech.transcribe(movie, language: language)
        precondition(mixed.localizedCaseInsensitiveContains("weather"))
        print("Passed stereo and two-track recognition, silence and invalid audio checks.")
    }
}
