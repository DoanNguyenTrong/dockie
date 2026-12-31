import AppKit

/// Tests/run.sh Tests/WidgetSectionsTests.swift [--drag]
@main @MainActor enum WidgetSectionsTests {
    static func main() throws {
        let env = ProcessInfo.processInfo.environment
        guard let home = env["BEN_HOME"], !home.isEmpty,
              env["BEN_DOCK_DOMAIN"]?.hasPrefix("app.dockie.tests.") == true else { fatalError("Use Tests/run.sh") }

        // Seed the isolated profile before Store can import the user's macOS Dock.
        let first = Workspace(name: "First", symbol: "star", apps: [], folders: [], widgets: [.voice, .clock, .music])
        let second = Workspace(name: "Second", symbol: "moon", apps: [], folders: [], widgets: [.quota, .clock])
        var config = Config()
        config.workspaces = [first, second]
        config.current = first.id
        config.addedCapture = true
        config.addedPet = true
        config.dockEnabled = false
        try JSONEncoder().encode(config).write(to: Store.dir.appendingPathComponent("config.json"), options: .withoutOverwriting)

        let store = Store.shared, arranger = Arranger.shared
        func check(_ expected: [WidgetKind], line: UInt = #line) {
            let sections = arranger.widgetSections
            let available = WidgetKind.allCases.filter { !expected.contains($0) }
            precondition(sections.inUse == expected, "Unexpected in-use order at line \(line): \(sections.inUse)")
            precondition(sections.available == available, "Unexpected available widgets at line \(line): \(sections.available)")
        }

        // Add and remove remain usable with the dock hidden. Sizes belong to each workspace.
        check(first.widgets)
        store.ws.setSpan(.clock, 3)
        store.ws.widgets.removeAll { $0 == .clock }
        check([.voice, .music])
        store.ws.widgets.append(.clock)
        check([.voice, .music, .clock])
        precondition(store.ws.span(.clock) == 3)
        store.nextWorkspace()
        check(second.widgets)
        store.ws.setSpan(.clock, 1)
        store.ws.widgets.swapAt(0, 1)
        check([.clock, .quota])
        store.nextWorkspace()
        check([.voice, .music, .clock])
        precondition(store.ws.span(.clock) == 3)
        store.nextWorkspace()
        check([.clock, .quota])
        precondition(store.ws.span(.clock) == 1)

        let duplicates: [WidgetKind] = [.quota, .music, .quota, .clock, .music]
        store.ws.widgets = duplicates
        check([.quota, .music, .clock])
        precondition(store.ws.widgets == duplicates, "Reading the gallery changed the workspace")
        store.ws.widgets = []
        check([])
        let full = Array(WidgetKind.allCases.reversed())
        store.ws.widgets = full
        check(full)
        print("Passed widget ordering, membership, workspace sizes, duplicates, and empty and full sections.")

        guard CommandLine.arguments.contains("--drag") else { return }
        // Exercise the nonactivating drag preview offscreen, without launching the app delegate.
        _ = NSApplication.shared
        precondition(AppDelegate.shared.docks.isEmpty && !arranger.editing)
        let outside = NSPoint(x: (NSScreen.screens.map { $0.frame.maxX }.max() ?? 0) + 500, y: 0)
        store.config.dockEnabled = true
        store.nextWorkspace()
        let before = store.ws
        arranger.begin(.clock, outside, fromDock: false)
        precondition(store.ws.widgets == [.voice, .music])
        check(before.widgets)
        arranger.cancel()
        precondition(store.ws == before)
        check(before.widgets)

        arranger.begin(.clock, outside, fromDock: true)
        check(before.widgets)
        arranger.end(outside)
        precondition(store.ws.widgets == [.voice, .music] && arranger.kind == nil)
        check([.voice, .music])
        precondition(store.ws.span(.clock) == 3)

        // Simulate the provisional insertion made when an available card crosses the dock.
        arranger.begin(.clock, outside, fromDock: false)
        store.ws.widgets.insert(.clock, at: 0)
        check([.voice, .music])
        arranger.cancel()
        precondition(store.ws.widgets == [.voice, .music])
        check([.voice, .music])
        print("Passed stable widget sections during drag, cancellation, and removal.")
    }
}
