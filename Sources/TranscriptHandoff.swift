import Foundation

/// Pass a completed result directly to the replacement process. Only the old
/// process ID travels in the arguments. No file, preferences or clipboard entry.
struct TranscriptHandoff: Codable, Equatable {
    static let flag = "--resume-transcript"
    let model: SpeechModel
    let detectedModel: SpeechModel?
    let text: String
    let failure: TranscriptionFailure?

    @MainActor static func snapshot(_ result: LiveTranscript?) -> Self? {
        guard let result, !result.text.isEmpty else { return nil }
        return Self(model: result.model, detectedModel: result.detectedModel,
                    text: result.text, failure: result.failure)
    }

    @discardableResult func launch(_ executable: URL, panel: String? = nil) throws -> Process {
        let data = try JSONEncoder().encode(self)
        let process = Process(), pipe = Pipe()
        process.executableURL = executable
        process.arguments = [Self.flag, String(getpid())] + (panel.map { ["--panel", $0] } ?? [])
        process.standardInput = pipe
        let writer = pipe.fileHandleForWriting
        defer { try? writer.close() }
        // If the new process fails to start, keep the old session alive.
        guard fcntl(writer.fileDescriptor, F_SETNOSIGPIPE, 1) != -1 else { throw CocoaError(.fileWriteUnknown) }
        try process.run()
        try writer.write(contentsOf: data)
        return process
    }

    static func read(from input: FileHandle) throws -> Self {
        guard let data = try input.readToEnd() else { throw CocoaError(.fileReadCorruptFile) }
        return try JSONDecoder().decode(Self.self, from: data)
    }
}
