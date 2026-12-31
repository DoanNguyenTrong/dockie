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
        guard AXObserverCreate(id, { _, _, _, _ in
            // This observer is registered only on the main run loop.
            MainActor.assumeIsolated { QuickAccess.shared.requestRefresh() }
        }, &result) == .success, let result else { return }
        let app = AXUIElementCreateApplication(id)
        AXUIElementSetMessagingTimeout(app, 0.08)
        let notifications = [kAXCreatedNotification, kAXFocusedUIElementChangedNotification, kAXUIElementDestroyedNotification]
        let registered = notifications.map { AXObserverAddNotification(result, app, $0 as CFString, nil) }
        guard registered[0] == .success || registered[1] == .success else { return }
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

    /// The Dock's compositor window spans an entire display. The focused list gives us
    /// the actual strip bounds, without inspecting its items or capturing any pixels.
    private func switcherBounds() -> CGRect? {
        guard let dock else { return nil }
        var focus: CFTypeRef?
        guard AXUIElementCopyAttributeValue(dock, kAXFocusedUIElementAttribute as CFString, &focus) == .success,
              let focus, CFGetTypeID(focus) == AXUIElementGetTypeID() else { return nil }
        let list = focus as! AXUIElement
        AXUIElementSetMessagingTimeout(list, 0.08)
        let keys = [kAXSubroleAttribute, kAXPositionAttribute, kAXSizeAttribute] as CFArray
        var values: CFArray?
        guard AXUIElementCopyMultipleAttributeValues(list, keys, [], &values) == .success,
              let attributes = values as? [AnyObject], attributes.count == 3,
              attributes[0] as? String == "AXProcessSwitcherList",
              CFGetTypeID(attributes[1]) == AXValueGetTypeID(),
              CFGetTypeID(attributes[2]) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(attributes[1] as! AXValue, .cgPoint, &point),
              AXValueGetValue(attributes[2] as! AXValue, .cgSize, &size),
              size.width >= 48, size.height >= 48 else { return nil }
        return CGRect(origin: point, size: size)
    }

    static func panelFrame(for bounds: CGRect, primaryTop: CGFloat) -> CGRect {
        CGRect(x: bounds.minX - 4, y: primaryTop - bounds.maxY - 4,
               width: bounds.width + 8, height: bounds.height + 8 + Scene.head)
    }

    private func refresh() {
        guard let bounds = switcherBounds(), let primary = NSScreen.screens.first else { dismiss(); return }
        let frame = Self.panelFrame(for: bounds, primaryTop: primary.frame.maxY)
        let theme = Store.shared.theme
        if let panel, panel.frame == frame, let host = panel.contentView as? NSHostingView<AppSwitcherTrim>,
           host.rootView.theme.id == theme.id { return }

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
            p.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) + 2)
            panel = p
            // Recover if the Dock misses a destruction notification. Only runs while visible.
            let timer = Timer(timeInterval: 0.15, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            RunLoop.main.add(timer, forMode: .common)
            visibleCheck = timer
        }
        let hosting = NSHostingView(rootView: AppSwitcherTrim(size: bounds.size, theme: theme))
        hosting.sizingOptions = []
        p.contentView = hosting
        p.setFrame(frame, display: true)
        p.orderFrontRegardless()
    }

    private func dismiss() {
        visibleCheck?.invalidate()
        visibleCheck = nil
        panel?.orderOut(nil)
        panel?.close()
        panel = nil
    }
}

/// Only the perimeter and the space above the switcher are painted. Its icons,
/// selection highlight, notification badges and selected app label stay native.
struct AppSwitcherTrim: View {
    let size: CGSize
    let theme: Theme

    var body: some View {
        let radius = min(30, size.height * 0.15)
        let border = theme.tint ?? Color.white
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .stroke(border.opacity(theme.tint == nil ? 0.45 : 0.82), lineWidth: 2)
                .frame(width: size.width, height: size.height)
                .padding(.top, Scene.head)
            if Scene.moves(theme.id) {
                DockStrip(id: theme.id, W: size.width, H: 56, k: 1)
                    .frame(width: size.width, height: Scene.head + 56, alignment: .bottom)
                    .mask(alignment: .top) {
                        VStack(spacing: 0) {
                            Color.black.frame(height: Scene.head)
                            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: min(16, size.height * 0.09))
                        }
                    }
            }
        }
        .frame(width: size.width, height: size.height + Scene.head, alignment: .top)
        .padding(4)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
