import AppKit
import Carbon.HIToolbox
import SwiftUI

/// The system AXProcessSwitcherList has read-only bounds. Below full size we
/// handle Command-Tab before the system opens it, so there is only one row.
@MainActor final class CompactSwitcher {
    let order = SwitcherOrder()
    private let activate: (NSRunningApplication) -> Void

    init(activate: @escaping (NSRunningApplication) -> Void = { target in
        if target.isHidden { target.unhide() }
        target.bring()
    }) {
        self.activate = activate
    }

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var panel: NSPanel?
    private var apps: [NSRunningApplication] = []
    private var selected = 0
    private var layout: SwitcherLayout?
    private var display: NSScreen?
    private var timer: Timer?
    private var lastPoint = NSPoint.zero
    private var badges: [String: String] = [:]
    private var swallowMouseUp = false
    private var switching: Bool { !apps.isEmpty }
    var isEnabled: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    func configure(enabled: Bool) {
        order.setEnabled(enabled)
        let wanted = enabled && Store.shared.config.switcher.iconSize < 128 && AXIsProcessTrusted()
        if !wanted {
            guard tap != nil else { return }
            if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
            if let tap { CFMachPortInvalidate(tap) }
            source = nil
            tap = nil
            swallowMouseUp = false
            dismiss()
            return
        }
        if let tap {
            if !isEnabled { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }

        let events: [CGEventType] = [.keyDown, .flagsChanged, .leftMouseDown, .leftMouseUp, .rightMouseDown]
        let mask = events.reduce(CGEventMask(0)) { $0 | 1 << $1.rawValue }
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                options: .defaultTap, eventsOfInterest: mask, callback: { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let owner = Unmanaged<CompactSwitcher>.fromOpaque(context).takeUnretainedValue()
            let handled = MainActor.assumeIsolated { owner.handle(type, event) }
            return handled ? nil : Unmanaged.passUnretained(event)
        }, userInfo: Unmanaged.passUnretained(self).toOpaque()),
              let loop = CFMachPortCreateRunLoopSource(nil, port, 0) else { return }
        tap = port
        source = loop
        CFRunLoopAddSource(CFRunLoopGetMain(), loop, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
    }

    /// Only the switcher shortcut starts a session. Never interpret typed text.
    func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            dismiss()
            swallowMouseUp = false
            return false
        }
        if type == .leftMouseUp, swallowMouseUp { swallowMouseUp = false; return true }
        if type == .flagsChanged, switching, !event.flags.contains(.maskCommand) {
            commit()
            return false
        }
        if switching, type == .leftMouseDown || type == .rightMouseDown {
            if type == .leftMouseDown, let top = NSScreen.screens.first?.frame.maxY,
               let hit = hit(NSPoint(x: event.location.x, y: top - event.location.y)) {
                selected = hit
                swallowMouseUp = true
                commit()
                return true
            }
            dismiss()
            return false
        }
        guard type == .keyDown else { return false }
        guard event.flags.contains(.maskCommand) else {
            if switching { dismiss() }
            return false
        }
        let key = Int(event.getIntegerValueField(.keyboardEventKeycode))
        if !switching {
            guard key == kVK_Tab, event.flags.intersection([.maskControl, .maskAlternate]).isEmpty,
                  event.getIntegerValueField(.keyboardEventAutorepeat) == 0,
                  let screen = Self.currentDisplay else { return false }
            apps = order.snapshot()
            guard switching else { return false }
            display = screen
            lastPoint = NSEvent.mouseLocation
            badges = Apps.shared.badges
            selected = 0
        }
        switch key {
        case kVK_Tab: advance(event.flags.contains(.maskShift) ? -1 : 1)
        case kVK_LeftArrow, kVK_ANSI_Grave: advance(-1)
        case kVK_RightArrow: advance(1)
        case kVK_Escape: dismiss()
        case kVK_Return, kVK_Space: commit()
        case kVK_ANSI_H, kVK_ANSI_Q:
            // Only act on a visible selection. Leave system shortcuts such as
            // Control-Command-Q alone, and never repeat a hide or quit command.
            guard event.flags.intersection([.maskShift, .maskControl, .maskAlternate]).isEmpty else {
                dismiss()
                return false
            }
            if panel != nil, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                let target = apps[selected]
                DispatchQueue.main.async {
                    if key == kVK_ANSI_H { target.hide() } else { target.terminate() }
                }
            }
        default: dismiss(); return false
        }
        return true
    }

    private static var currentDisplay: NSScreen? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main
    }

    private func advance(_ delta: Int) {
        selected = (selected + delta + apps.count) % apps.count
        // Defer AppKit rendering until after the event callback returns. A fast
        // tap and release can switch apps without creating a window at all.
        DispatchQueue.main.async { [weak self] in self?.present() }
    }

    private func present() {
        guard switching, let display else { return }
        let appearance = Store.shared.config.switcher
        let geometry = SwitcherLayout(count: apps.count, appearance: appearance,
                                      maxWidth: display.frame.width - 48)
        let body = geometry.size
        let bounds = CGRect(x: (display.frame.midX - body.width / 2).rounded(),
                            y: (display.frame.midY - body.height / 2).rounded(),
                            width: body.width, height: body.height)
        let frame = CGRect(x: bounds.minX - 4, y: bounds.minY - 4,
                           width: bounds.width + 8, height: bounds.height + Scene.head + 8)
        layout = geometry
        let entries = apps.enumerated().map { i, app in
            let path = app.bundleURL?.path
            let icon = path.map { Apps.shared.icon($0) } ?? app.icon ?? NSImage(named: NSImage.applicationIconName) ?? NSImage()
            return SwitcherEntry(name: app.localizedName ?? path.map { Apps.shared.name($0) } ?? "",
                                 icon: icon, badge: path.flatMap { badges[$0] },
                                 frame: geometry.frame(at: i))
        }
        let view = AppSwitcherView(size: body, theme: Theme.all[appearance.theme]!,
                                   entries: entries, selected: selected, appearance: appearance)
        if let panel, let host = panel.contentView as? NSHostingView<AppSwitcherView> {
            host.rootView = view
            panel.setFrame(frame, display: true)
            return
        }
        let window = QuickAccess.makePanel(frame)
        let host = NSHostingView(rootView: view)
        host.sizingOptions = []
        window.contentView = host
        window.setFrame(frame, display: true)
        window.orderFrontRegardless()
        panel = window
        let poll = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.update() }
        }
        RunLoop.main.add(poll, forMode: .common)
        timer = poll
        // The Dock's badge reader may be off. Fetch only for this open row
        // and never start the dock's background polling or bounce notifications.
        let config = Store.shared.config
        if appearance.badges && !(config.dockEnabled && config.badges) {
            Task { [weak self, weak window] in
                let result = await Task.detached(priority: .userInitiated) { Apps.fetchBadges()?.0 }.value
                guard let self, let window, self.panel === window, let result, result != self.badges else { return }
                self.badges = result
                self.present()
            }
        }
    }

    private func hit(_ point: NSPoint) -> Int? {
        guard let panel else { return nil }
        return layout?.index(at: CGPoint(x: point.x - panel.frame.minX - 4,
                                         y: panel.frame.maxY - point.y - Scene.head - 4))
    }

    private func update() {
        guard switching, isEnabled, let display, NSScreen.screens.contains(display) else { dismiss(); return }
        if apps.contains(where: \.isTerminated) {
            let previous = apps[selected]
            apps.removeAll(where: \.isTerminated)
            guard switching else { dismiss(); return }
            selected = apps.firstIndex(of: previous) ?? min(selected, apps.count - 1)
            present()
        }
        let point = NSEvent.mouseLocation
        guard point != lastPoint else { return }
        lastPoint = point
        if let index = hit(point), index != selected { selected = index; present() }
    }

    private func commit() {
        let target = apps[selected]
        dismiss()
        DispatchQueue.main.async { [activate] in
            if !target.isTerminated { activate(target) }
        }
    }

    private func dismiss() {
        timer?.invalidate()
        timer = nil
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
        display = nil
        layout = nil
        apps.removeAll()
        badges.removeAll()
    }
}
