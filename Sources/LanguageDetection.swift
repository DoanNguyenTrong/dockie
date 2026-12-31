import Foundation

/// Only the first identifiable language is used for a recording. Keep enough
/// audio to replay the opening words without retaining a long silent lead-in.
struct LanguageDetection {
    private static let second = 16_000
    private let detector: SpokenLanguageDetector
    private let availableCodes: Set<String>
    private var samples: [Float] = []
    private var untilCheck = 2 * second
    private var unconfirmed: String?

    private init(engine: SpeechEngine) async throws {
        detector = try SpokenLanguageDetector()
        switch engine {
        case .tinyASR:
            availableCodes = Set(TinyASRModel.allCases.map(\.rawValue))
        case .apple:
            availableCodes = Set(await AppleSpeech.languages().filter(\.installed).compactMap {
                Locale(identifier: $0.id).language.languageCode?.identifier
            })
        }
    }

    private mutating func append(_ chunk: UnsafeBufferPointer<Float>) throws -> String? {
        try Task.checkCancellation()
        samples.append(contentsOf: chunk)
        untilCheck -= chunk.count
        guard untilCheck <= 0 else { return nil }
        untilCheck = Self.second
        let limit = 12 * Self.second
        if samples.count > limit { samples.removeFirst(samples.count - limit) }
        guard let code = try detector.detect(samples, final: false) else { return nil }
        // A single short syllable can resemble an unsupported language. Give it
        // another second before ending live recognition with an error.
        if !availableCodes.contains(code), code != unconfirmed {
            unconfirmed = code
            return nil
        }
        return code
    }

    private func finish() throws -> String {
        try Task.checkCancellation()
        guard !samples.isEmpty, let code = try detector.detect(samples, final: true) else {
            throw TinyASRError.noSpeech
        }
        return code
    }

    @concurrent static func live(_ input: AsyncStream<[Float]>, engine: SpeechEngine) async throws -> (SpeechModel, [Float]) {
        var probe = try await LanguageDetection(engine: engine)
        for await chunk in input {
            if let code = try chunk.withUnsafeBufferPointer({ try probe.append($0) }) {
                return (try await resolve(code, engine: engine), probe.samples)
            }
        }
        // Text-only sessions can end before the first scheduled detector pass.
        return (try await resolve(probe.finish(), engine: engine), probe.samples)
    }

    @concurrent static func file(_ url: URL, engine: SpeechEngine) async throws -> SpeechModel {
        var probe = try await LanguageDetection(engine: engine)
        var code: String?
        do {
            try await TinyASR.readAudio(url) { data, count in
                code = try probe.append(UnsafeBufferPointer(start: data, count: count))
                return code == nil
            }
        } catch let error as TinyASRError {
            throw error
        } catch {
            try Task.checkCancellation()
            throw TinyASRError.audio
        }
        return try await resolve(code ?? probe.finish(), engine: engine)
    }

    private static func resolve(_ detected: String, engine: SpeechEngine) async throws -> SpeechModel {
        try Task.checkCancellation()
        let code = detected.split(separator: "-").first.map { $0.lowercased() } ?? detected
        switch engine {
        case .tinyASR:
            guard let pack = TinyASRModel(rawValue: code) else { throw TranscriptionFailure.unsupportedLanguage(code) }
            return .tinyASR(pack)
        case .apple:
            let supported = await AppleSpeech.languages().filter {
                Locale(identifier: $0.id).language.languageCode?.identifier == code
            }
            guard !supported.isEmpty else { throw TranscriptionFailure.unsupportedLanguage(code) }
            let installed = supported.filter(\.installed).map(\.id)
            guard let first = installed.first else { throw TranscriptionFailure.missingLanguage(code) }
            let preferred = Locale.preferredLanguages.first { installed.contains($0) }
            let standard = Locale(identifier: code).language.maximalIdentifier
            let region = Locale(identifier: standard).region?.identifier
            return .apple(preferred ?? installed.first(where: { Locale(identifier: $0).region?.identifier == region }) ?? first)
        }
    }
}

/// Restore the prefix consumed by language detection, then pull the rest from
/// the original stream. No extra producer or unbounded queue during recognition.
struct SpeechInput: AsyncSequence, Sendable {
    let prefixSamples: [Float]
    let input: AsyncStream<[Float]>

    struct AsyncIterator: AsyncIteratorProtocol {
        var prefix: ArraySlice<Float>
        var source: AsyncStream<[Float]>.Iterator

        mutating func next() async -> [Float]? {
            guard !Task.isCancelled else { return nil }
            if prefix.isEmpty { return await source.next() }
            let part = prefix.prefix(3200)
            prefix.removeFirst(part.count)
            return Array(part)
        }
    }

    func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(prefix: prefixSamples[...], source: input.makeAsyncIterator())
    }
}
