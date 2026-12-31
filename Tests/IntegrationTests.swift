import AppKit
import SwiftUI

/// Run in a logged-in macOS session via Tests/run.sh Tests/IntegrationTests.swift [--windows].
/// All preferences, media and native Dock mutations use a disposable profile.
@main enum IntegrationTests {
    @MainActor static func main() async throws {
        if CommandLine.arguments.count > 2, CommandLine.arguments[1] == "--guard",
           let pid = pid_t(CommandLine.arguments[2]) { SystemDock.runGuard(pid) }
        let env = ProcessInfo.processInfo.environment
        guard let domain = env["BEN_DOCK_DOMAIN"], domain.hasPrefix("app.dockie.tests."),
              env["BEN_HOME"] != nil else { fatalError("Use Tests/run.sh") }
        let configURL = Store.dir.appendingPathComponent("config.json")
        precondition(!FileManager.default.fileExists(atPath: configURL.path))
        let previous = """
        {"welcomed":true,"autoUpdate":false,"addedCapture":true,"current":"old","iconSize":44,
         "workspaces":[{"id":"old","name":"Custom","symbol":"star","apps":[],"folders":[],"widgets":["voice"]}]}
        """
        try Data(previous.utf8).write(to: configURL)
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let store = Store.shared
        precondition(store.ws.name == "Custom" && store.config.iconSize == 44)
        precondition(store.config.dockEnabled && !store.config.quickAccessEnabled)
        precondition(store.config.language == .vi && !store.config.autoTranscribe && store.config.useVoiceMemos)
        store.config.language = .en
        store.config.replaceDock = true
        store.config.autoTranscribe = true
        store.config.tinyASRModel = .en
        precondition(!store.config.useVoiceMemos && store.config.speechModel == .tinyASR(.en))

        let exerciseWindows = CommandLine.arguments.contains("--windows")
        let front = NSWorkspace.shared.frontmostApplication
        if exerciseWindows { store.config.welcomed = false }
        let delegate = AppDelegate.shared
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
        defer {
            delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }
        if exerciseWindows {
            func titledWindow() -> NSWindow? {
                app.windows.first { $0.isVisible && $0.styleMask.contains(.titled) && !($0 is NSPanel) }
            }
            guard let welcome = titledWindow() else { fatalError("Missing welcome window") }
            precondition(app.activationPolicy() == .regular)
            delegate.openSettings(.general)
            welcome.close()
            try await Task.sleep(for: .milliseconds(300))
            guard let settings = titledWindow() else { fatalError("Missing Settings window") }
            precondition(store.config.welcomed && app.activationPolicy() == .regular)
            precondition(NSRunningApplication.current.activationPolicy == .regular)
            settings.close()
            try await Task.sleep(for: .milliseconds(300))
            precondition(app.activationPolicy() == .accessory)
            precondition(delegate.docks.allSatisfy { $0.panel.isVisible && !$0.panel.canHide })
            if app.isActive { front?.activate() }
            print("Passed welcome and Settings app switcher lifecycle with persistent dock panels.")
        }
        for (dock, quick) in [(true, false), (true, true), (false, true), (false, false), (true, false)] {
            store.config.dockEnabled = dock
            store.config.quickAccessEnabled = quick
            try await Task.sleep(for: .milliseconds(350))
            precondition(!delegate.docks.isEmpty == dock)
            precondition(SystemDock.isHidden == dock)
            if !quick || AXIsProcessTrusted() { precondition(QuickAccess.shared.isRunning == quick) }
            let menu = NSMenu()
            delegate.menuNeedsUpdate(menu)
            precondition(menu.item(withTitle: "Settings…") != nil)
        }
        print("Passed preference migration, independent switches, menu access and native Dock restoration.")

        let audio = try Media.new("Example", "m4a", Media.voices)
        let source = Store.dir.appendingPathComponent("sample.aiff")
        try run("/usr/bin/say", ["-v", "Samantha", "-o", source.path,
            "The weather is beautiful today and we are going to the park."])
        try run("/usr/bin/afconvert", ["-f", "m4af", "-d", "aac@48000", "-c", "2", source.path, audio.path])
        let queue = Transcripts.shared
        let english = TranscriptRequest(audio: audio, model: store.config.speechModel)
        queue.enqueue(english, draft: "Partial words")
        queue.enqueue(english)
        precondition(queue.waiting.isEmpty && queue.drafts[english] == "Partial words")
        precondition(!FileManager.default.fileExists(atPath: english.output.path))
        store.config.speechEngine = .apple
        let apple = TranscriptRequest(audio: audio, model: store.config.speechModel)
        precondition(apple.output != english.output)
        queue.enqueue(apple, draft: "Another preview")
        precondition(queue.waiting == [apple])
        queue.cancel(apple)
        precondition(queue.waiting.isEmpty && queue.active == english && queue.drafts[apple] == nil)
        try await waitForResult(queue)
        let transcript = try String(contentsOf: english.output, encoding: .utf8)
        precondition(transcript.lowercased().contains("weather") && queue.drafts.isEmpty)
        queue.enqueue(english)
        precondition(!queue.isBusy)
        let invalid = TranscriptRequest(audio: Store.dir.appendingPathComponent("missing.m4a"), model: .tinyASR(.en))
        queue.enqueue(invalid, draft: "Keep for copying")
        try await waitForResult(queue)
        precondition(queue.failures[invalid] == .audio && FileManager.default.fileExists(atPath: audio.path))
        precondition(queue.drafts[invalid] == "Keep for copying")
        queue.remove(invalid.audio)
        precondition(queue.drafts.isEmpty)
        let unrelated = audio.appendingPathExtension("dockie-unrelated.txt")
        try Data("unrelated".utf8).write(to: unrelated)
        try FileManager.default.createDirectory(at: Media.voices.appendingPathComponent("directory.m4a"), withIntermediateDirectories: true)
        precondition(TranscriptRequest.savedFiles(for: audio) == [english.output])
        precondition((try? english.save("should not replace")) == nil)
        let unchanged = try String(contentsOf: english.output, encoding: .utf8)
        precondition(unchanged == transcript)
        Voice.shared.reload()
        precondition(Voice.shared.files == [audio], "Found \(Voice.shared.files) instead of \(audio)")
        store.saveNow()
        let loaded = Store().config
        precondition(loaded.speechEngine == .apple && loaded.tinyASRModel == .en && loaded.autoTranscribe)
        precondition(loaded.language == .en && loaded.replaceDock && loaded.workspaces.first?.name == "Custom")
        print("Passed speech routing, queue, cancellation, model selection and transcript persistence.")
        store.config.speechEngine = .tinyASR
        if let path = env["DOCKIE_TEST_RENDER"] {
            try await renderSettings(path)
        }
    }

    private static func run(_ path: String, _ arguments: [String]) throws {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: path)
        task.arguments = arguments
        try task.run()
        task.waitUntilExit()
        precondition(task.terminationStatus == 0)
    }

    @MainActor private static func waitForResult(_ queue: Transcripts) async throws {
        for _ in 0..<300 where queue.isBusy { try await Task.sleep(for: .milliseconds(50)) }
        precondition(!queue.isBusy)
    }

    @MainActor private static func renderSettings(_ path: String) async throws {
        let dir = URL(fileURLWithPath: path)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for tab in [Tab.look, .switcher, .recordings, .general] {
            AppDelegate.shared.openSettings(tab)
            try await Task.sleep(for: .milliseconds(700))
            guard let host = NSApp.windows.first(where: { $0.isVisible && $0.styleMask.contains(.titled) })?.contentView,
                  let image = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { fatalError("No settings window") }
            host.cacheDisplay(in: host.bounds, to: image)
            try image.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(tab.rawValue + ".png"))
        }
    }
}
