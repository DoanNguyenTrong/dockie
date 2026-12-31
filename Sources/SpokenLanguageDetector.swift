import Foundation

/// One offline language identifier per recording. Input is mono 16 kHz PCM.
final class SpokenLanguageDetector {
    private let model: OpaquePointer
    private let rate = 16_000

    init() throws {
        try Task.checkCancellation()
        guard let assets = Bundle.main.resourceURL?.appendingPathComponent("TinyASR"),
              let data = try? Data(contentsOf: assets.appendingPathComponent("tinylid.bin"), options: .mappedIfSafe),
              let vad = try? Data(contentsOf: assets.appendingPathComponent("silero_vad.onnx"), options: .mappedIfSafe),
              let handle = data.withUnsafeBytes({ tinylid_load($0.bindMemory(to: UInt8.self).baseAddress, $0.count) })
        else { throw TinyASRError.model }
        guard vad.withUnsafeBytes({ tinylid_set_vad(handle, $0.bindMemory(to: UInt8.self).baseAddress, $0.count) }) == 0 else {
            tinylid_free(handle)
            throw TinyASRError.model
        }
        tinylid_set_threads(handle, 4)
        model = handle
    }

    deinit { tinylid_free(model) }

    /// Return nil for silence or an uncertain guess. Never force unrecognized speech
    /// into the transcription engine's supported languages.
    func detect(_ samples: [Float], final: Bool) throws -> String? {
        try Task.checkCancellation()
        let minimum = final ? rate / 2 : rate
        guard samples.count >= minimum else { return nil }
        var speech = [Float](repeating: 0, count: samples.count)
        let length = Int(tinylid_speech(model, samples, samples.count, &speech))
        try Task.checkCancellation()
        guard length >= 0 else { throw TinyASRError.recognition }
        guard length >= minimum else { return nil }

        // Mid-word endings can flip the prediction. Average different endings
        // on short clips. Once half a clip contains a phrase, also sample the
        // middle and tail so a noisy opening does not dominate all the votes.
        let count = min(length, 5 * rate)
        let windows = count < 7 * rate / 2
            ? [0..<count / 2, 0..<3 * count / 4, 0..<count]
            : [0..<count, count / 4..<count, count / 2..<count,
               count / 4..<3 * count / 4, count / 8..<7 * count / 8]
        var scores = [Float](repeating: 0, count: Int(tinylid_num_languages(model)))
        var probabilities = [Float](repeating: 0, count: scores.count)
        try speech.withUnsafeBufferPointer { pcm in
            for window in windows {
                let start = pcm.baseAddress! + window.lowerBound
                guard tinylid_predict_parallel(model, start, window.count, UInt32(rate), 0, &probabilities) == 0 else {
                    throw TinyASRError.recognition
                }
                try Task.checkCancellation()
                for i in scores.indices { scores[i] += probabilities[i] / Float(windows.count) }
            }
        }
        guard let best = scores.indices.max(by: { scores[$0] < scores[$1] }),
              let language = tinylid_language(model, UInt32(best)) else { throw TinyASRError.recognition }
        let confidence = scores[best]
        scores[best] = 0
        let margin = confidence - (scores.max() ?? 0)

        // Wait out close calls on short clips. Relax the threshold for a
        // completed phrase when no more evidence can arrive.
        let threshold: Float
        if count < rate * 3 / 2 { threshold = 0.60 }
        else if count < rate * 5 / 2 { threshold = 0.50 }
        else { threshold = final ? 0.35 : 0.40 }
        guard confidence >= threshold, margin >= (final ? 0.10 : 0.15) else { return nil }
        let code = String(cString: language)
        return code == "other" || code == "nospeech" || code.isEmpty ? nil : code
    }
}
