import AppKit

/// Keep activation order only while the switcher is enabled. A native switcher
/// snapshot can supply the order of apps last used before Dockie started.
@MainActor final class SwitcherOrder {
    private let center = NSWorkspace.shared.notificationCenter
    private var observers: [NSObjectProtocol] = []
    private var recent: [pid_t] = []

    deinit { for observer in observers { center.removeObserver(observer) } }

    func setEnabled(_ enabled: Bool) {
        guard enabled else {
            for observer in observers { center.removeObserver(observer) }
            observers.removeAll()
            recent.removeAll()
            return
        }
        guard observers.isEmpty else { return }
        if let app = NSWorkspace.shared.frontmostApplication { update(app, active: true) }
        for name in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            let observer = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                MainActor.assumeIsolated {
                    guard let self, !self.observers.isEmpty,
                          let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
                    self.update(app, active: name == NSWorkspace.didActivateApplicationNotification)
                }
            }
            observers.append(observer)
        }
    }

    private func update(_ app: NSRunningApplication, active: Bool) {
        let pid = app.processIdentifier
        recent.removeAll { $0 == pid }
        if active, app.activationPolicy == .regular, !app.isTerminated { recent.insert(pid, at: 0) }
    }

    func seed(_ pids: [pid_t]) {
        guard !observers.isEmpty else { return }
        recent = pids
    }

    func snapshot() -> [NSRunningApplication] {
        let workspace = NSWorkspace.shared
        let apps = workspace.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier > 0 }
        let byPID = Dictionary(apps.map { ($0.processIdentifier, $0) }, uniquingKeysWith: { first, _ in first })
        let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let windows = list.compactMap { info -> pid_t? in
            guard info[kCGWindowLayer as String] as? Int == 0 else { return nil }
            return info[kCGWindowOwnerPID as String] as? pid_t
        }
        let order = Self.rankedPIDs(running: apps.map(\.processIdentifier), front: workspace.frontmostApplication?.processIdentifier,
                                    recent: recent, windows: windows)
        return order.compactMap { byPID[$0] }
    }

    /// Only the first occurrence of each eligible process wins. Windowless,
    /// hidden and newly launched apps still have a place in the final pass.
    nonisolated static func rankedPIDs(running: [pid_t], front: pid_t?, recent: [pid_t], windows: [pid_t]) -> [pid_t] {
        var remaining = Set(running)
        let priority = (front.map { [$0] } ?? []) + recent + windows + running
        return priority.filter { remaining.remove($0) != nil }
    }
}
