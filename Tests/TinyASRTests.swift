import Foundation

@main struct TinyASRTests {
    static func main() async throws {
        let samples = URL(fileURLWithPath: CommandLine.arguments[1])
        func recording(_ name: String) -> URL { samples.appendingPathComponent(name + ".m4a") }

        let keywords: [TinyASRModel: String] = [
            .vi: "công viên", .en: "weather", .es: "amigos", .it: "parco", .pt: "parque"
        ]
        for model in TinyASRModel.allCases {
            let result = try await TinyASR.transcribe(recording(model.rawValue), model: model)
            print(model.rawValue, result)
            precondition(result.localizedCaseInsensitiveContains(keywords[model]!), "Unexpected transcript for \(model)")
        }

        for (file, expected) in [("silence", TinyASRError.noSpeech), ("invalid", .audio)] {
            do {
                _ = try await TinyASR.transcribe(recording(file), model: .en)
                preconditionFailure("Unexpected success for \(file)")
            } catch let error as TinyASRError {
                precondition(error == expected, "Expected \(expected), got \(error)")
            }
        }

        let job = Task { try await TinyASR.transcribe(recording("en"), model: .en) }
        job.cancel()
        do {
            _ = try await job.value
            preconditionFailure("Cancelled transcription completed")
        } catch is CancellationError {}
        print("Passed transcription, silence, invalid audio and cancellation checks.")
    }
}
