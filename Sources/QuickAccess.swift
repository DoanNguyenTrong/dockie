import AppKit
import ApplicationServices
import Carbon.HIToolbox
import SwiftUI

/// Keep the event tap cheap. Only consume our shortcut, Escape/Return during a switch,
/// and the matching key-ups. In particular, never intercept ⌘Tab or ⌃⌥ shortcuts.
struct QuickAccessKeys {
    enum Action: Equatable { case step(Int), select, cancel }
    private var holding = false
    private var captured = Set<Int>()

    mutating func endHold() { holding = false }

    mutating func handle(_ type: CGEventType, key: Int, flags: CGEventFlags) -> (consume: Bool, action: Action?) {
        let option = flags.contains(.maskAlternate)
        if type == .keyUp { return (captured.remove(key) != nil, nil) }
        if type == .flagsChanged, holding, !option {
            holding = false
            return (false, .select)
        }
        guard type == .keyDown else { return (false, nil) }
        if key == kVK_Tab, option, flags.isDisjoint(with: [.maskCommand, .maskControl]) {
            holding = true
            captured.insert(key)
            return (true, .step(flags.contains(.maskShift) ? -1 : 1))
        }
        if holding {
            holding = false
            if key == kVK_Escape { captured.insert(key); return (true, .cancel) }
            if key == kVK_Return { captured.insert(key); return (true, .select) }
            return (false, .cancel)
        }
        return (false, nil)
    }
}

/// A snapshot is fixed for one hold of Option, even if other windows move.
/// Count steps while the AX queries are in flight, including a quick tap and release.
final class QuickAccessSession {
    var windows: [QuickWindow]?
    var released = false
    private let initial: Int
    var steps: Int

    init(_ direction: Int) { initial = direction; steps = direction }

    func index(count: Int, hasCurrent: Bool) -> Int? {
        guard count > 0 else { return nil }
        let offset = steps - (!hasCurrent && initial > 0 ? 1 : 0)
        return (offset % count + count) % count
    }
}

struct QuickWindow {
    let app: NSRunningApplication
    let element: AXUIElement
    let title: String
    let minimized: Bool
    let current: Bool
    let rank: Int

    /// Match public AX frames to the compositor's front-to-back list. No screenshots,
    /// private window IDs, or Screen Recording permission are needed.
    static func snapshot(_ apps: [NSRunningApplication]) -> [QuickWindow] {
        let stack = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var frames: [pid_t: [(Int, CGRect)]] = [:]
        for (i, info) in stack.enumerated() {
            guard info[kCGWindowLayer as String] as? Int == 0, let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary, let frame = CGRect(dictionaryRepresentation: bounds) else { continue }
            frames[pid, default: []].append((i, frame))
        }
        // An unresponsive app must not block the event tap or every other app.
        let lock = NSLock()
        var groups = Array(repeating: [QuickWindow](), count: apps.count)
        DispatchQueue.concurrentPerform(iterations: apps.count) { i in
            let app = apps[i]
            let windows = Self.read(app, frames[app.processIdentifier] ?? [])
            lock.withLock { groups[i] = windows }
        }
        return groups.flatMap { $0 }.sorted { $0.rank < $1.rank }
    }

    private static func read(_ app: NSRunningApplication, _ stack: [(Int, CGRect)]) -> [QuickWindow] {
        let owner = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(owner, 0.15)
        var list: CFTypeRef?
        guard AXUIElementCopyAttributeValue(owner, kAXWindowsAttribute as CFString, &list) == .success,
              let windows = list as? [AXUIElement] else { return [] }
        let keys = [kAXSubroleAttribute, kAXTitleAttribute, kAXMinimizedAttribute, kAXMainAttribute, kAXPositionAttribute, kAXSizeAttribute] as CFArray
        var remaining = stack
        var result = [QuickWindow]()
        for window in windows {
            AXUIElementSetMessagingTimeout(window, 0.15)
            var attributes: CFArray?
            let status = AXUIElementCopyMultipleAttributeValues(window, keys, [], &attributes)
            if status == .cannotComplete { break }
            guard status == .success, let values = attributes as? [Any], values.count == 6 else { continue }
            let role = values[0] as? String
            guard role == kAXStandardWindowSubrole || role == kAXDialogSubrole || role == kAXSystemDialogSubrole || role == nil else { continue }
            let title = (values[1] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let minimized = values[2] as? Bool == true
            let current = app.isActive && !minimized && values[3] as? Bool == true
            var rank = current ? -1 : Int.max - 1
            var point = CGPoint.zero, size = CGSize.zero
            if minimized || app.isHidden { rank = Int.max }
            else if let p = axValue(values[4]), let s = axValue(values[5]),
                    AXValueGetValue(p, .cgPoint, &point), AXValueGetValue(s, .cgSize, &size),
                    let i = remaining.firstIndex(where: { _, frame in
                        abs(point.x - frame.minX) < 2 && abs(point.y - frame.minY) < 2 &&
                        abs(size.width - frame.width) < 2 && abs(size.height - frame.height) < 2
                    }) {
                let position = remaining.remove(at: i).0
                if !current { rank = position }
            }
            result.append(QuickWindow(app: app, element: window, title: title, minimized: minimized, current: current, rank: rank))
        }
        return result
    }

    private static func axValue(_ value: Any) -> AXValue? {
        guard CFGetTypeID(value as CFTypeRef) == AXValueGetTypeID() else { return nil }
        return (value as! AXValue)
    }

    func activate() {
        guard !app.isTerminated else { return }
        if app.isHidden { app.unhide() }
        app.activate()
        DispatchQueue.global(qos: .userInitiated).async {
            if minimized { AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse) }
            AXUIElementSetAttributeValue(element, kAXMainAttribute as CFString, kCFBooleanTrue)
            AXUIElementPerformAction(element, kAXRaiseAction as CFString)
        }
    }
}

final class QuickAccess {
    static let shared = QuickAccess()
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var timer: Timer?
    private var keys = QuickAccessKeys()
    private var session: QuickAccessSession?
    private var panel: NSPanel?
    var isRunning: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    func setEnabled(_ enabled: Bool) {
        guard enabled != (timer != nil) else { return }
        if !enabled {
            timer?.invalidate()
            timer = nil
            stop()
            return
        }
        // Accessibility can be granted or revoked while Dockie is running.
        let check = Timer(timeInterval: 3, repeats: true) { [weak self] _ in self?.checkAccess() }
        check.tolerance = 0.5
        RunLoop.main.add(check, forMode: .common)
        timer = check
        checkAccess()
    }

    private func checkAccess() {
        guard AXIsProcessTrusted() else { if tap != nil { stop() }; return }
        guard !isRunning else { return }
        stop()
        let events: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown]
        let mask = events.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                           eventsOfInterest: mask, callback: { _, type, event, _ in
            QuickAccess.shared.receive(type, event) ? nil : Unmanaged.passUnretained(event)
        }, userInfo: nil), let source = CFMachPortCreateRunLoopSource(nil, port, 0) else { return }
        self.tap = port
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
    }

    private func stop() {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        source = nil
        tap = nil
        keys = QuickAccessKeys()
        dismiss()
    }

    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        guard let tap else { return false }
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            keys = QuickAccessKeys()
            dismiss()
            if type == .tapDisabledByTimeout { CGEvent.tapEnable(tap: tap, enable: true) }
            return false
        }
        if type == .leftMouseDown || type == .rightMouseDown {
            if session != nil, panel?.frame.contains(NSEvent.mouseLocation) != true {
                keys.endHold()
                dismiss()
            }
            return false
        }
        let result = keys.handle(type, key: Int(event.getIntegerValueField(.keyboardEventKeycode)), flags: event.flags)
        if let action = result.action {
            DispatchQueue.main.async { [weak self] in
                guard let self, self.tap === tap else { return }
                self.handle(action)
            }
        }
        return result.consume
    }

    private func handle(_ action: QuickAccessKeys.Action) {
        switch action {
        case .step(let direction):
            if let session, !session.released {
                session.steps += direction
                update(session)
                return
            }
            dismiss()
            let active = QuickAccessSession(direction)
            session = active
            let apps = NSWorkspace.shared.runningApplications.filter {
                $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != getpid()
            }
            DispatchQueue.global(qos: .userInitiated).async {
                let windows = QuickWindow.snapshot(apps)
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.session === active else { return }
                    active.windows = windows
                    self.update(active)
                }
            }
        case .select:
            if let session { session.released = true; update(session) }
        case .cancel:
            dismiss()
        }
    }

    private func update(_ active: QuickAccessSession) {
        guard let windows = active.windows else { return }
        guard let selected = active.index(count: windows.count, hasCurrent: windows.first?.current == true) else { dismiss(); return }
        if active.released {
            dismiss()
            windows[selected].activate()
            return
        }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { dismiss(); return }
        let view = QuickAccessView(windows: windows, selected: selected, frame: frame) { [weak self] index in
            guard let self, self.session === active else { return }
            self.keys.endHold()
            self.dismiss()
            windows[index].activate()
        }
        if let hosting = panel?.contentView as? NSHostingView<QuickAccessView> {
            hosting.rootView = view
            return
        }
        let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isReleasedWhenClosed = false
        p.level = .popUpMenu
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        p.isOpaque = false
        p.backgroundColor = .clear
        p.animationBehavior = .none
        p.hidesOnDeactivate = false
        let hosting = NSHostingView(rootView: view)
        p.contentView = hosting
        let size = hosting.fittingSize
        p.setFrame(CGRect(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2, width: size.width, height: size.height), display: true)
        panel = p
        p.orderFrontRegardless()
    }

    private func dismiss() {
        session = nil
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
    }
}

struct QuickAccessView: View {
    let windows: [QuickWindow]
    let selected: Int
    let frame: CGRect
    let choose: (Int) -> Void

    @Environment(\.colorScheme) private var systemScheme
    private var theme: Theme { Store.shared.theme }
    private var accent: Color { theme.tint ?? theme.accent }
    private let sceneScale = 0.86
    private var topMargin: Double { Room.gap(.full, theme, sceneScale, pets: 0) }

    private var visible: Range<Int> {
        let count = min(7, windows.count, max(1, Int((Double(frame.height) - 112 - topMargin) / 56)))
        let start = min(max(0, selected - count / 2), windows.count - count)
        return start..<(start + count)
    }

    var body: some View {
        let width = min(470, frame.width - 40)
        let shape = DockShape(radius: theme.radius, pixel: theme.pixel)
        VStack(spacing: 4) {
            HStack {
                Image(systemName: "macwindow.on.rectangle").foregroundStyle(accent)
                Text(tr("Truy cập nhanh", "Quick Access"))
                Spacer()
                Text("\(selected + 1) / \(windows.count)").monospacedDigit().foregroundStyle(accent)
            }.font(.headline).padding(.horizontal, 12).padding(.vertical, 7)
            ForEach(visible, id: \.self) { i in
                Button { choose(i) } label: { row(windows[i], i == selected) }
                    .buttonStyle(.plain).accessibilityAddTraits(i == selected ? .isSelected : [])
            }
            HStack {
                Text(tr("Thả ⌥ để chuyển cửa sổ", "Release ⌥ to switch"))
                Spacer()
                Text(tr("Esc để huỷ", "Esc to cancel"))
            }.font(.callout).foregroundStyle(Theme.dim).padding(.horizontal, 12).padding(.vertical, 6)
        }
        .padding(10)
        .frame(width: width)
        .background(alignment: .top) {
            // Reuse the theme preview as a still. Fade its texture before the window list.
            if Scene.moves(theme.id) {
                let head = Scene.head * sceneScale
                DockStrip(id: theme.id, W: width, H: 56, k: sceneScale)
                    .frame(height: head + 56, alignment: .bottom)
                    .mask(LinearGradient(stops: [
                        .init(color: .black, location: 0.49),
                        .init(color: .black.opacity(0.28), location: 0.64),
                        .init(color: .clear, location: 0.9)
                    ], startPoint: .top, endPoint: .bottom))
                    .offset(y: -head)
                    .allowsHitTesting(false)
            }
        }
        .background {
            if let backing = theme.panelBacking {
                shape.fill(backing).background(.regularMaterial, in: shape)
                    .overlay(shape.strokeBorder(theme.separator.opacity(0.6)))
            } else if theme.id == .kinhtrong {
                shape.fill(.black.opacity(0.45)).glassEffect(.clear, in: shape)
                    .overlay(shape.strokeBorder(theme.separator))
            } else {
                Color.clear.glassEffect(.regular, in: shape)
            }
        }
        .padding(.top, topMargin)
        .padding([.horizontal, .bottom], 8)
        .fixedSize()
        .environment(\.colorScheme, theme.scheme ?? systemScheme)
        .environment(\.locale, AppLanguage.current.locale)
    }

    private func row(_ window: QuickWindow, _ active: Bool) -> some View {
        let shape = DockShape(radius: theme.tileRadius, pixel: theme.pixel)
        return HStack(spacing: 12) {
            if let icon = window.app.bundleURL.map({ Apps.shared.icon($0.path) }) ?? window.app.icon {
                Image(nsImage: theme.pixel ? Apps.shared.pixelated(icon) : icon)
                    .resizable().interpolation(theme.pixel ? .none : .high)
                    .saturation(theme.icon == .mono && !active ? 0 : 1)
                    .frame(width: 36, height: 36)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(window.title.isEmpty ? tr("Cửa sổ không tên", "Untitled Window") : window.title)
                    .font(.system(size: 14, weight: .semibold)).truncationMode(.middle)
                Text(window.app.localizedName ?? "").font(.callout).foregroundStyle(Theme.dim)
            }.lineLimit(1)
            Spacer()
            if window.minimized { Image(systemName: "minus.circle").accessibilityLabel(tr("Đã thu nhỏ", "Minimized")) }
            else if window.app.isHidden { Image(systemName: "eye.slash").accessibilityLabel(tr("Đã ẩn", "Hidden")) }
            if active { Image(systemName: "return").foregroundStyle(accent) }
        }
        .padding(.horizontal, 12).frame(height: 52)
        .background(accent.opacity(active ? 0.18 : 0), in: shape)
        .overlay(shape.strokeBorder(accent.opacity(active ? 0.85 : 0), lineWidth: 1.5))
        .contentShape(Rectangle())
    }
}
