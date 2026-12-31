import AppKit

/// Tests/run.sh Tests/DisplayTests.swift. Only the test panels and synthetic pointer
/// positions move. No display settings, system Dock preferences or cursor changes.
@main @MainActor enum DisplayTests {
    static func main() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let domain = env["BEN_DOCK_DOMAIN"], domain.hasPrefix("app.dockie.tests."),
              env["BEN_HOME"] != nil, env["BEN_MOUSE"] == "none" else { fatalError("Use Tests/run.sh") }
        checkSpaces()

        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let file = Store.dir.appendingPathComponent("config.json")
        precondition(!FileManager.default.fileExists(atPath: file.path))
        var config = Config()
        precondition(config.allScreens, "New profiles should include external displays")
        config.welcomed = true
        config.autoUpdate = false
        config.replaceDock = false
        config.hideMode = .auto
        config.room = .none
        config.allScreens = false
        config.showOtherRunning = false
        config.addedCapture = true
        config.addedPet = true
        config.workspaces = [Workspace(name: "Test", symbol: "star", apps: [], folders: [], widgets: [])]
        try JSONEncoder().encode(config).write(to: file)

        let delegate = AppDelegate.shared
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
        defer {
            delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }
        let screens = NSScreen.screens
        precondition(!screens.isEmpty, "Run in a graphical session")
        let primary = Array(screens.prefix(1))
        func checkLayout(_ expected: [NSScreen]) {
            precondition(delegate.docks.map { $0.screen.frame } == expected.map(\.frame))
            precondition(delegate.docks.filter { $0.state.primary }.count == 1)
            for dock in delegate.docks {
                let frame = dock.screen.frame
                precondition(dock.panel.isVisible && !dock.panel.canHide)
                precondition(abs(dock.panel.frame.minX - frame.minX) < 1 && abs(dock.panel.frame.width - frame.width) < 1)
                precondition(abs(dock.dockRect.midX - frame.midX) < 1 && frame.contains(dock.dockRect))
            }
        }
        checkLayout(primary)
        Store.shared.config.allScreens = true
        try await Task.sleep(for: .milliseconds(100))
        checkLayout(screens)
        let previous = delegate.docks
        NotificationCenter.default.post(name: NSApplication.didChangeScreenParametersNotification, object: app)
        checkLayout(screens)
        precondition(previous.allSatisfy { !$0.panel.isVisible }, "Old display panels remained visible")

        for dock in delegate.docks {
            dock.fakeFull = .no
            dock.checkCover()
            // Simulate space reserved by the native Dock, even on an auto-hiding system.
            let screen = dock.screen.frame
            dock.panel.setFrameOrigin(NSPoint(x: screen.minX, y: screen.minY + 60))
            let x = dock.dockRect.midX
            for y in [screen.minY + 1, dock.panel.frame.minY + 1] {
                dock.pointer(NSPoint(x: x, y: screen.midY))
                precondition(!dock.edgeReveal)
                let edge = NSPoint(x: x, y: y)
                for other in delegate.docks {
                    other.pointer(edge)
                    precondition(other.edgeReveal == (other === dock), "Wrong display revealed at \(edge)")
                }
            }
            dock.fakeFull = .cover
            dock.checkCover()
            dock.pointer(NSPoint(x: x, y: screen.minY + 1))
            precondition(!dock.edgeReveal, "A full-screen cover should suppress edge reveal")
            dock.settle()
        }
        Store.shared.config.allScreens = false
        try await Task.sleep(for: .milliseconds(100))
        checkLayout(primary)
        print("Passed display selection, panel rebuilding and both bottom edges on \(screens.count) display(s).")
    }

    private static func checkSpaces() {
        func entry(_ id: String, _ type: Int) -> [String: Any] {
            ["Display Identifier": id, "Current Space": ["type": type]]
        }
        let shared = entry("Main", 4)
        let separate = [shared, entry("ABC-123", 0), entry("def-456", 4)]
        precondition(Full.space(displayID: "abc-123", in: [shared]))
        precondition(Full.space(displayID: "DEF-456", in: separate))
        precondition(!Full.space(displayID: "abc-123", in: separate))
        precondition(!Full.space(displayID: "unknown", in: separate))
        precondition(!Full.space(displayID: nil, in: separate))
    }
}
