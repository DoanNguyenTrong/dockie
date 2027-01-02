import Foundation

/// Tests/run.sh Tests/UpdaterTests.swift. No network, downloads or installations.
@main enum UpdaterTests {
    private static var sample: TranscriptHandoff {
        TranscriptHandoff(model: .automatic(.tinyASR), detectedModel: .tinyASR(.vi),
                          text: String(repeating: "Bản chép lời • Text only. \n", count: 40_000),
                          failure: .recognition)
    }

    @MainActor static func main() throws {
        if CommandLine.arguments.dropFirst().first == TranscriptHandoff.flag {
            precondition(CommandLine.arguments.count == 3 && CommandLine.arguments[2] == String(getppid()))
            let received = try TranscriptHandoff.read(from: .standardInput)
            let restored = LiveTranscript(restoring: received)
            precondition(TranscriptHandoff.snapshot(restored) == sample)
            return
        }
        let updater = Updater()
        let base = "https://github.com/DoanNguyenTrong/dockie/releases"
        precondition(Updater.releases.absoluteString == base)
        precondition(Updater.feed.absoluteString == "https://api.github.com/repos/DoanNguyenTrong/dockie/releases?per_page=100")
        func response(_ code: Int, url: URL = Updater.feed) -> HTTPURLResponse {
            HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)!
        }
        func record(_ tag: String, name: String = "Dockie.zip", url: String? = nil,
                    draft: Bool = false, prerelease: Bool = false, body: String = "") -> [String: Any] {
            ["tag_name": tag, "draft": draft, "prerelease": prerelease, "body": body, "html_url": "https://example.org/foreign",
             "assets": [
                ["name": "Other.zip", "browser_download_url": "\(base)/download/\(tag)/Other.zip"],
                ["name": name, "browser_download_url": url ?? "\(base)/download/\(tag)/\(name)"]
             ]]
        }
        func read(_ fixtures: [[String: Any]], code: Int = 200) throws {
            updater.readReleases(try JSONSerialization.data(withJSONObject: fixtures), response: response(code))
        }
        func expectFailure() {
            guard case .failed = updater.step, updater.release == nil, updater.notes.isEmpty else { fatalError("Expected a failed release check") }
        }
        try read([])
        precondition(updater.step == .empty && updater.release == nil)
        try read([record("v0.0")])
        precondition(updater.step == .latest && updater.release == nil)
        for name in ["Dockie.zip", "Dockie-2.10.1.zip", "Dockie-v2.10.1.zip"] {
            try read([record("v2.9"), record("v2.10.1", name: name), record("3.0", prerelease: true),
                      record("v4.0", draft: true), record("v2.10")])
            precondition(updater.step == .found && updater.release?.version == "2.10.1")
            precondition(updater.release?.zip.absoluteString == "\(base)/download/v2.10.1/\(name)")
            precondition(updater.release?.page.absoluteString == "\(base)/tag/v2.10.1")
        }
        try read([record("2.3")])
        precondition(updater.release?.version == "2.3")
        precondition(Updater.newer("2.10", than: "2.9.99") && !Updater.newer("2.3.0", than: "2.3"))
        print("Passed empty feed, release order, canonical links and versioned filenames.")

        try read([record("v2.9", body: "**Mới**\n- Chép lời\n## Cài đặt\nBỏ qua"),
                  record("v2.10", body: "## Changes\n[More](https://example.org)\n## Installation\nSkip"),
                  record("v3.0", name: "Other.zip", body: "Wrong archive"),
                  record("v4.0", prerelease: true, body: "Preview"), record("v0.0", body: "Old")])
        precondition(updater.notes.map(\.kind) == [.version, .head, .text, .version, .head, .item])
        precondition(updater.notes.map(\.text) == ["2.10", "Changes", "[More](https://example.org)", "2.9", "Mới", "Chép lời"])
        precondition(updater.notes[2].styled.runs.allSatisfy { $0.link == nil })
        var config = Config()
        config.updates = .ask
        config.laterVersion = "2.9"
        config.laterUntil = 100
        precondition(!AskWindow.due("2.9", config, 99) && AskWindow.due("2.9", config, 100))
        precondition(AskWindow.due("2.10", config, 99))
        config.updates = .auto
        precondition(config.autoUpdate && !AskWindow.due("2.10", config, 99))
        config.updates = .off
        precondition(!config.autoUpdate && !AskWindow.due("2.10", config, 99))
        print("Passed release notes, inert Markdown links, reminders and update modes.")

        for code in [301, 403, 404, 429, 500] {
            try read([record("v2.0")], code: code)
            expectFailure()
        }
        updater.readReleases(Data("[]".utf8), response: response(200, url: URL(string: "https://example.org/releases")!))
        expectFailure()
        updater.readReleases(Data("{}".utf8), response: response(200))
        expectFailure()
        let expected = "\(base)/download/v2.0/Dockie.zip"
        let foreign = ["https://example.org/Dockie.zip", "\(base)/download/v2.1/Dockie.zip",
                       expected.replacingOccurrences(of: "DoanNguyenTrong", with: "Other"),
                       expected.replacingOccurrences(of: "https:", with: "http:"),
                       expected.replacingOccurrences(of: "github.com", with: "github.com.example.org"),
                       expected + "?mirror=true", expected + "#extra", expected + ".zip"]
        var invalid = foreign.map { record("v2.0", url: $0) }
        invalid += ["", "v2", "v2..0", "V2.3", "v02.3", "v2.-1", "v2.0.0.1", "v2.0beta", "v2.0-rc1",
                    "v2.0+build", "v2.0/../v3.0", "v2.0\n"].map { record($0) }
        invalid += [record("v2.0", name: "Other.zip", url: expected), record("v2.0", name: "Dockie-3.0.zip"),
                    record("v2.0", draft: true), record("v2.0", prerelease: true)]
        try read(invalid)
        precondition(updater.step == .empty && updater.release == nil)

        let info = ["CFBundleIdentifier": "app.dockie.mac", "CFBundleShortVersionString": "2.0"]
        precondition(Updater.matches(info, version: "2.0") && !Updater.matches(info, version: "2.1"))
        var other = info
        other["CFBundleIdentifier"] = "app.example.mac"
        precondition(!Updater.matches(other, version: "2.0"))
        print("Passed rejected feeds, tags, foreign assets and mismatched bundle metadata.")

        let voice = Voice.shared, capture = Capture.shared
        precondition(updater.installBlockedReason == nil)
        voice.starting = true
        precondition(updater.installBlockedReason != nil)
        voice.starting = false
        voice.since = Date()
        precondition(updater.installBlockedReason != nil)
        voice.since = nil
        capture.starting = true
        precondition(updater.installBlockedReason != nil)
        capture.starting = false
        capture.since = Date()
        precondition(updater.installBlockedReason != nil)
        capture.since = nil
        let live = LiveTranscript(model: .tinyASR(.en), input: AsyncStream { $0.finish() })
        live.stop()
        voice.textResult = live
        precondition(updater.installBlockedReason == nil && TranscriptHandoff.snapshot(live) == nil)
        let completed = LiveTranscript(restoring: sample)
        voice.textResult = completed
        precondition(updater.installBlockedReason == nil && voice.textResult === completed)
        let handoff = TranscriptHandoff.snapshot(completed)!
        let child = try handoff.launch(Bundle.main.executableURL!)
        child.waitUntilExit()
        precondition(child.terminationStatus == 0)
        do {
            try handoff.launch(URL(fileURLWithPath: "/nonexistent/Dockie"))
            preconditionFailure("A missing replacement must leave the current session running")
        } catch {
            precondition(voice.textResult === completed && completed.text == sample.text)
        }
        capture.starting = true
        precondition(updater.installBlockedReason != nil)
        capture.starting = false
        voice.textResult = nil
        precondition(updater.installBlockedReason == nil && TranscriptHandoff.snapshot(voice.textResult) == nil)
        print("Passed finished transcript update, large cross-process handoff and failed restart.")
        // No decoder runs before the two queued jobs are cancelled on the main actor.
        guard let home = ProcessInfo.processInfo.environment["BEN_HOME"] else { fatalError("Use Tests/run.sh") }
        let folder = URL(fileURLWithPath: home)
        let first = TranscriptRequest(audio: folder.appendingPathComponent("one.m4a"), model: .tinyASR(.en))
        let second = TranscriptRequest(audio: folder.appendingPathComponent("two.m4a"), model: .tinyASR(.en))
        let queue = Transcripts.shared
        queue.enqueue(first)
        queue.enqueue(second)
        precondition(queue.isBusy && queue.waiting == [second] && updater.installBlockedReason != nil)
        queue.cancel(second)
        queue.cancel(first)
        print("Passed installation guards for recording and queued work.")
    }
}
