import AppKit
import ApplicationServices
import SwiftUI

/// Observe the Dock's own application switcher. macOS handles all keyboard and mouse input.
@MainActor final class QuickAccess {
    static let shared = QuickAccess()

    private var observer: AXObserver?
    private var dock: AXUIElement?
    private var pid: pid_t?
    private var check: Timer?
    private var visibleCheck: Timer?
    private var panel: NSPanel?
    private var requestedFrame: CGRect?
    private var buttons: [AXUIElement] = []
    private var refreshPending = false
    var isRunning: Bool { observer != nil }

    func setEnabled(_ enabled: Bool) {
        guard enabled != (check != nil) else { return }
        guard enabled else {
            check?.invalidate()
            check = nil
            disconnect()
            return
        }
        // Reattach after a permission change, a Dock restart, or a change of dock mode.
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.connect() }
        }
        timer.tolerance = 0.3
        RunLoop.main.add(timer, forMode: .common)
        check = timer
        connect()
    }

    private func connect() {
        guard AXIsProcessTrusted(),
              let process = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        else { disconnect(); return }
        guard pid != process.processIdentifier else { return }
        disconnect()
        let id = process.processIdentifier
        var result: AXObserver?
        guard AXObserverCreate(id, { _, _, notification, _ in
            // This observer is registered only on the main run loop.
            MainActor.assumeIsolated {
                let switcher = QuickAccess.shared
                switcher.requestRefresh()
                // AXCreated can arrive before the Dock publishes its buttons or selection.
                if CFEqual(notification, kAXCreatedNotification as CFString) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.04) {
                        if switcher.panel == nil, switcher.isRunning { switcher.requestRefresh() }
                    }
                }
            }
        }, &result) == .success, let result else { return }
        let app = AXUIElementCreateApplication(id)
        AXUIElementSetMessagingTimeout(app, 0.08)
        let created = AXObserverAddNotification(result, app, kAXCreatedNotification as CFString, nil)
        let focused = AXObserverAddNotification(result, app, kAXFocusedUIElementChangedNotification as CFString, nil)
        guard created == .success || focused == .success else { return }
        AXObserverAddNotification(result, app, kAXUIElementDestroyedNotification as CFString, nil)
        AXObserverAddNotification(result, app, kAXSelectedChildrenChangedNotification as CFString, nil)
        observer = result
        dock = app
        pid = id
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(result), .commonModes)
        refresh()
    }

    private func disconnect() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        dock = nil
        pid = nil
        dismiss()
    }

    /// The Dock sends both creation and focus notifications in one run-loop pass.
    private func requestRefresh() {
        guard !refreshPending else { return }
        refreshPending = true
        DispatchQueue.main.async { [weak self] in
            self?.refreshPending = false
            self?.refresh()
        }
    }

    private struct Strip {
        let bounds: CGRect
        let buttons: [AXUIElement]
        let selected: Int
    }

    /// The system decides app order and hit targets, including after hiding or quitting
    /// an app while holding Command. Leave macOS visible if the list is incomplete.
    private func switcher() -> Strip? {
        guard let dock else { return nil }
        var focus: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dock, kAXFocusedUIElementAttribute as CFString, &focus) == .success,
              let focus, CFGetTypeID(focus) == AXUIElementGetTypeID() else { return nil }
        let list = focus as! AXUIElement
        AXUIElementSetMessagingTimeout(list, 0.08)
        let keys = [kAXSubroleAttribute, kAXPositionAttribute, kAXSizeAttribute, kAXChildrenAttribute, kAXSelectedChildrenAttribute]
        guard let info = attributes(list, keys), info[0] as? String == "AXProcessSwitcherList",
              let bounds = rect(info[1], info[2]),
              let children = info[3] as? [AXUIElement], let selection = info[4] as? [AXUIElement],
              let button = selection.first, let index = children.firstIndex(of: button) else { return nil }
        return Strip(bounds: bounds, buttons: children, selected: index)
    }

    private func attributes(_ item: AXUIElement, _ keys: [String]) -> [AnyObject]? {
        var result: CFArray?
        guard AXUIElementCopyMultipleAttributeValues(item, keys as CFArray, [], &result) == .success,
              let values = result as? [AnyObject], values.count == keys.count else { return nil }
        return values
    }

    private func rect(_ position: AnyObject, _ size: AnyObject) -> CGRect? {
        guard CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero, dimensions = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &dimensions),
              dimensions.width > 0, dimensions.height > 0 else { return nil }
        return CGRect(origin: origin, size: dimensions)
    }

    /// The process switcher exposes app titles, not URLs. Resolve localized names
    /// first, then bundle names, consuming each candidate at most once.
    private func entries(for strip: Strip) -> [SwitcherEntry]? {
        let keys = [kAXTitleAttribute, kAXPositionAttribute, kAXSizeAttribute, "AXStatusLabel"]
        var items: [(name: String, frame: CGRect, badge: String?)] = []
        for button in strip.buttons {
            AXUIElementSetMessagingTimeout(button, 0.08)
            guard let values = attributes(button, keys), let name = values[0] as? String,
                  let rect = rect(values[1], values[2]), strip.bounds.intersects(rect) else { return nil }
            let target = rect.offsetBy(dx: -strip.bounds.minX, dy: -strip.bounds.minY)
            items.append((name, target, values[3] as? String))
        }
        var apps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated }
        var matched: [Int: NSRunningApplication] = [:]
        for i in items.indices {
            if let j = apps.firstIndex(where: { $0.localizedName == items[i].name }) {
                matched[i] = apps.remove(at: j)
            }
        }
        for i in items.indices where matched[i] == nil {
            let name = items[i].name.lowercased()
            if let j = apps.firstIndex(where: { app in
                guard let url = app.bundleURL else { return false }
                return url.deletingPathExtension().lastPathComponent.lowercased() == name ||
                    Apps.shared.name(url.path).lowercased() == name || app.localizedName?.lowercased() == name
            }) { matched[i] = apps.remove(at: j) }
        }
        if matched.count == items.count - 1, apps.count == 1, let i = items.indices.first(where: { matched[$0] == nil }) {
            matched[i] = apps[0]
        }
        var entries: [SwitcherEntry] = []
        for (i, item) in items.enumerated() {
            guard let app = matched[i], let icon = app.bundleURL.map({ Apps.shared.icon($0.path) }) ?? app.icon else {
                return nil
            }
            entries.append(SwitcherEntry(name: item.name, icon: icon, badge: item.badge, frame: item.frame))
        }
        return entries
    }

    static func panelFrame(for bounds: CGRect, primaryTop: CGFloat) -> CGRect {
        CGRect(x: bounds.minX - 4, y: primaryTop - bounds.maxY - 4,
               width: bounds.width + 8, height: bounds.height + 8 + Scene.head)
    }

    private func refresh() {
        guard let strip = switcher(), let primary = NSScreen.screens.first else { dismiss(); return }
        let frame = Self.panelFrame(for: strip.bounds, primaryTop: primary.frame.maxY)
        let theme = Store.shared.theme
        // NSPanel can round the requested frame to display pixels. Keep the animation
        // clock and selection spring alive on displays with fractional coordinates.
        if let panel, requestedFrame == frame, buttons == strip.buttons,
           let host = panel.contentView as? NSHostingView<AppSwitcherView>, host.rootView.theme.id == theme.id {
            // Preserve the running scene when only the selected app changes.
            if host.rootView.selected != strip.selected { host.rootView.selected = strip.selected }
            return
        }
        guard let entries = entries(for: strip) else { dismiss(); return }
        buttons = strip.buttons

        let p = panel ?? NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        if panel == nil {
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.ignoresMouseEvents = true
            p.isReleasedWhenClosed = false
            p.hidesOnDeactivate = false
            p.canHide = false
            p.animationBehavior = .none
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            // The Dock's full-screen switcher composites above ordinary overlay and
            // menu panels, even when its reported CG window level is lower.
            p.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.draggingWindow)))
            panel = p
            // Avoid waiting for a delayed or coalesced AX notification during key repeat.
            // Track the native selection at 30 Hz only while the switcher is open.
            let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            RunLoop.main.add(timer, forMode: .common)
            visibleCheck = timer
        }
        let hosting = NSHostingView(rootView: AppSwitcherView(size: strip.bounds.size, theme: theme,
                                                             entries: entries, selected: strip.selected))
        hosting.sizingOptions = []
        p.contentView = hosting
        p.setFrame(frame, display: true)
        requestedFrame = frame
        p.orderFrontRegardless()
    }

    private func dismiss() {
        visibleCheck?.invalidate()
        visibleCheck = nil
        requestedFrame = nil
        buttons.removeAll()
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
    }
}

struct SwitcherEntry {
    let name: String
    let icon: NSImage
    var badge: String? = nil
    let frame: CGRect
}

/// A single row over the live dock scene. The panel ignores clicks, so the centers
/// of our icons must stay on the corresponding native buttons as they magnify.
struct AppSwitcherView: View {
    let size: CGSize
    let theme: Theme
    let entries: [SwitcherEntry]
    var selected: Int
    var time: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var presented = false

    private var focus: CGRect { entries[selected].frame }
    private var scheme: ColorScheme {
        theme.scheme ?? (NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light)
    }
    private var motion: Animation? {
        reducedMotion || time != nil ? nil : .spring(duration: 0.18, bounce: 0.12)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            SwitcherScene(theme: theme, size: size, focus: focus.midX / size.width,
                          count: entries.count, time: time)
            ZStack(alignment: .topLeading) {
                // A soft fade keeps the name legible over patterned artwork without
                // putting a second, competing selection shape under the icon.
                let shade: Color = scheme == .dark ? .black : .white
                DockShape(radius: theme.radius, pixel: theme.pixel)
                    .fill(LinearGradient(colors: [.clear, shade.opacity(0.24), shade.opacity(0.38)],
                                         startPoint: UnitPoint(x: 0.5, y: 1 - 46 / size.height),
                                         endPoint: .bottom))
                    .frame(width: size.width, height: size.height)
                ForEach(entries.indices, id: \.self) { index in
                    item(entries[index], selected: index == selected)
                }
                caption
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .clipShape(DockShape(radius: theme.radius, pixel: theme.pixel))
            .animation(motion, value: selected)
            .padding(.top, Scene.head)
        }
        .frame(width: size.width, height: size.height + Scene.head, alignment: .topLeading)
        .padding(4)
        .environment(\.colorScheme, scheme)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(motion) { presented = true } }
    }

    private var caption: some View {
        let name = entries[selected].name
        let measured = (name as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 14, weight: .semibold)])
        let width = min(size.width - 36, min(260, ceil(measured.width) + 6))
        let x = min(size.width - width / 2 - 18, max(width / 2 + 18, focus.midX))
        let shade: Color = scheme == .dark ? .black : .white
        return Text(verbatim: name)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(scheme == .dark ? .white : Color(hex: 0x18202B))
            .lineLimit(1)
            .shadow(color: shade.opacity(0.65), radius: 2, y: 1)
            .frame(width: width, height: 21)
            .background { Rectangle().fill(shade.opacity(0.42)).blur(radius: 9) }
            .position(x: x, y: size.height - 17)
    }

    private func item(_ entry: SwitcherEntry, selected: Bool) -> some View {
        let frame = entry.frame
        let side = min(frame.width, frame.height, size.height - 42)
        let active = selected && (time != nil || presented || reducedMotion)
        let scale = min(1.25, max(1.08, Store.shared.config.magnify))
        let magnify = Store.shared.config.magnifyOn ? scale : 1
        let icon = theme.pixel ? Apps.shared.pixelated(entry.icon) : entry.icon
        let shape = DockShape(radius: min(side * 0.25, theme.tileRadius * 1.6), pixel: theme.pixel)
        let lift = min(10, side * 0.09)
        return ZStack {
            shape.fill(theme.accent.opacity(0.2))
                .overlay(shape.strokeBorder(theme.accent.opacity(0.8), lineWidth: 1.5))
                .opacity(active ? 1 : 0)
            Image(nsImage: icon)
                .resizable().interpolation(theme.pixel ? .none : .high)
                .saturation(theme.icon == .mono && !selected ? 0 : 1)
                .shadow(color: .black.opacity(active ? 0.32 : 0.18), radius: active ? 6 : 3, y: active ? 5 : 2)
                .overlay(alignment: .topTrailing) {
                    if let badge = entry.badge, !badge.isEmpty {
                        Text(badge).font(.system(size: min(14, side * 0.15), weight: .bold))
                            .lineLimit(1).foregroundStyle(.white).padding(.horizontal, 6)
                            .frame(minWidth: 20, minHeight: 20)
                            .background(Color(hex: 0xE5372B), in: Capsule())
                            .padding(side * 0.05)
                    }
                }
                .scaleEffect(active ? 1 : 1 / magnify)
        }
        .frame(width: side, height: side)
        .position(x: frame.midX, y: frame.midY - (active ? lift : 0))
    }
}
