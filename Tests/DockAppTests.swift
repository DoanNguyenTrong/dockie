import AppKit

/// Tests/run.sh Tests/DockAppTests.swift
@main enum DockAppTests {
    static func main() {
        let chrome = "/Applications/Google Chrome.app", other = "/Applications/Chrome Copy.app"
        let first = Apps.Info(path: chrome, name: "Chrome", bundleID: "com.google.Chrome", pid: 101, hidden: false)
        let second = Apps.Info(path: chrome, name: "Chrome", bundleID: first.bundleID, pid: 202, hidden: true)
        let copy = Apps.Info(path: other, name: "Chrome", bundleID: first.bundleID, pid: 303, hidden: false)
        let own = Apps.Info(path: "/Dockie.app", name: "Dockie", bundleID: "app.dockie.mac", pid: 404, hidden: false)
        let running = Apps.ordered([first, copy, second, own, first], previous: [])
        precondition(running == [first, copy, second, own])

        func items(_ pins: [String], _ processes: [Apps.Info], show: Bool = true) -> [DockItem] {
            DockApp.items(pins: pins, running: processes, showOtherRunning: show, ownPath: own.path)
        }
        func apps(_ items: [DockItem]) -> [DockApp] {
            items.compactMap { if case .app(let app) = $0 { return app }; return nil }
        }
        let unpinned = items([], running)
        precondition(unpinned.first == .sep(0))
        let entries = apps(unpinned)
        precondition(entries.map(\.running) == [first, second, copy])
        precondition(entries.map(\.number) == [1, 2, nil])
        precondition(entries.map(\.primary) == [true, false, true])
        precondition(Set(unpinned.map(\.id)).count == unpinned.count)
        precondition(entries[0].label != entries[1].label)
        precondition(entries.allSatisfy { $0.hasSibling(in: running) })
        precondition(entries[0].hasSibling(in: [first, second]))
        precondition(entries[0].hasSibling(in: [first, copy]))
        precondition(!entries[0].hasSibling(in: [first, own]))

        let pinned = items([chrome, chrome], running)
        precondition(pinned[1] == .sep(0) && apps(pinned) == entries)
        precondition(pinned.first?.id == "a:" + chrome)
        precondition(items([chrome], [first]) == items([chrome], [first], show: false))
        precondition(items([], running, show: false).isEmpty)
        precondition(items([chrome], running, show: false).count == 1)
        precondition(items([], [own]).isEmpty)

        // Activation, hiding and a shuffled workspace snapshot must not swap the icons.
        var shown = second
        shown.hidden = false
        let reordered = Apps.ordered([shown, copy, first, own], previous: running)
        let same = items([chrome], reordered)
        precondition(same.map(\.id) == pinned.map(\.id))
        precondition(apps(same).map(\.running) == [first, shown, copy])

        let remaining = items([chrome], [second])
        precondition(remaining.count == 1 && remaining.first?.id == pinned.first?.id)
        precondition(apps(remaining).first?.running == second && apps(remaining).first?.number == nil)
        let closed = items([chrome], [])
        precondition(closed.count == 1 && closed.first?.id == pinned.first?.id && apps(closed).first?.running == nil)
        precondition(items([], []).isEmpty)
        print("Passed duplicate app instances, pins, hidden copies, stable order, and exits.")
    }
}
