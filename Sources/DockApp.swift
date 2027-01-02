import AppKit

/// A workspace pins a bundle once. Only its first process occupies the pin.
/// Extra processes are temporary and never become workspace paths.
struct DockApp: Equatable, Identifiable {
    let path: String
    let running: Apps.Info?
    let number: Int?

    var primary: Bool { number == nil || number == 1 }
    var id: String {
        if !primary, let running { return "pid:\(running.pid)" }
        return "a:" + path
    }

    var label: String {
        let name = Apps.shared.name(path)
        return number.map { "\(name) · \($0)" } ?? name
    }

    var application: NSRunningApplication? {
        guard let running, let app = NSRunningApplication(processIdentifier: running.pid),
              !app.isTerminated, app.bundleURL?.path == path else { return nil }
        return app
    }

    func hasSibling(in processes: [Apps.Info]) -> Bool {
        guard let running else { return false }
        return processes.contains {
            $0.pid != running.pid && ($0.path == path || (running.bundleID != nil && $0.bundleID == running.bundleID))
        }
    }

    @discardableResult func open(files: [URL] = []) -> Bool {
        // Preserve normal reopen behavior for an app with no other running copies.
        guard number != nil || hasSibling(in: Apps.shared.running) else {
            Apps.shared.open(path, files: files)
            return true
        }
        guard let app = application else { return false }
        if !files.isEmpty {
            // NSWorkspace opens files by bundle URL, which could pick the other copy.
            let target = NSAppleEventDescriptor(processIdentifier: app.processIdentifier)
            let event = NSAppleEventDescriptor(eventClass: AEEventClass(kCoreEventClass),
                eventID: AEEventID(kAEOpenDocuments), targetDescriptor: target,
                returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
            let list = NSAppleEventDescriptor.list()
            for file in files { list.insert(NSAppleEventDescriptor(fileURL: file), at: 0) }
            event.setParam(list, forKeyword: AEKeyword(keyDirectObject))
            do { _ = try event.sendEvent(options: [.noReply, .neverInteract], timeout: 1) }
            catch { NSSound.beep(); return false }
        }
        if app.isHidden { app.unhide() }
        return app.bring()
    }

    static func items(pins: [String], running: [Apps.Info], showOtherRunning: Bool,
                      ownPath: String = Bundle.main.bundlePath) -> [DockItem] {
        let groups = Dictionary(grouping: running, by: \.path)
        var pinned = Set<String>(), result: [DockItem] = []
        for path in pins where pinned.insert(path).inserted {
            let matches = groups[path] ?? []
            result.append(.app(DockApp(path: path, running: matches.first, number: matches.count > 1 ? 1 : nil)))
        }
        guard showOtherRunning else { return result }
        var seen = Set<String>(), extras: [DockItem] = []
        for app in running where app.path != ownPath && seen.insert(app.path).inserted {
            let matches = groups[app.path] ?? []
            for (index, process) in matches.enumerated() {
                if index == 0 && pinned.contains(app.path) { continue }
                extras.append(.app(DockApp(path: app.path, running: process, number: matches.count > 1 ? index + 1 : nil)))
            }
        }
        if !extras.isEmpty { result.append(.sep(0)); result += extras }
        return result
    }
}
