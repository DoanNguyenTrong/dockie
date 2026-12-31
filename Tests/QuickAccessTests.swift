import AppKit
import ApplicationServices
import Carbon.HIToolbox
import SwiftUI

@main enum QuickAccessTests {
    @MainActor static func main() throws {
        if CommandLine.arguments.contains("--fixture") { fixture(); return }
        var keys = QuickAccessKeys()
        func press(_ key: Int, _ flags: CGEventFlags) -> QuickAccessKeys.Action? {
            let result = keys.handle(.keyDown, key: key, flags: flags)
            precondition(keys.handle(.keyUp, key: key, flags: []).consume == result.consume)
            return result.action
        }
        func release() -> QuickAccessKeys.Action? {
            let result = keys.handle(.flagsChanged, key: kVK_Option, flags: [])
            precondition(!result.consume)
            return result.action
        }
        precondition(press(kVK_Tab, []) == nil)
        precondition(press(kVK_Tab, [.maskAlternate, .maskCommand]) == nil)
        precondition(press(kVK_Tab, [.maskAlternate, .maskControl]) == nil)
        precondition(press(kVK_Escape, []) == nil)
        precondition(press(kVK_Tab, .maskAlternate) == .step(1))
        precondition(keys.handle(.flagsChanged, key: kVK_Shift, flags: [.maskAlternate, .maskShift]).action == nil)
        precondition(press(kVK_Tab, [.maskAlternate, .maskShift]) == .step(-1))
        precondition(press(kVK_Escape, .maskAlternate) == .cancel && release() == nil)
        precondition(press(kVK_Tab, .maskAlternate) == .step(1))
        precondition(release() == .select && release() == nil)
        precondition(press(kVK_Tab, .maskAlternate) == .step(1))
        precondition(press(kVK_Return, .maskAlternate) == .select && release() == nil)

        let forward = QuickAccessSession(1)
        precondition(forward.index(count: 0, hasCurrent: false) == nil)
        precondition(forward.index(count: 1, hasCurrent: true) == 0)
        precondition(forward.index(count: 3, hasCurrent: true) == 1)
        precondition(forward.index(count: 3, hasCurrent: false) == 0)
        forward.steps += 2
        precondition(forward.index(count: 3, hasCurrent: true) == 0)
        let reverse = QuickAccessSession(-1)
        precondition(reverse.index(count: 3, hasCurrent: false) == 2)
        reverse.steps -= 4
        precondition(reverse.index(count: 3, hasCurrent: true) == 1)
        print("Passed shortcut, cancellation, modifier and selection tests.")
        exerciseLayout()
        try exerciseThemes(save: CommandLine.arguments.contains("--render"))
        if CommandLine.arguments.contains("--windows") { try exerciseWindows() }
    }

    private static func exerciseLayout() {
        precondition(QuickAccessLayout(count: 1, selected: 0, screenWidth: 320).visible == 0..<1)
        precondition(QuickAccessLayout(count: 4, selected: 2, screenWidth: 800).visible == 0..<4)

        let count = 30
        for screenWidth: CGFloat in [320, 800, 1440] {
            let first = QuickAccessLayout(count: count, selected: 0, screenWidth: screenWidth)
            precondition(first.visible.count < count)
            for selected in 0..<count {
                let layout = QuickAccessLayout(count: count, selected: selected, screenWidth: screenWidth)
                let visible = layout.visible
                precondition(visible.contains(selected) && visible.lowerBound >= 0 && visible.upperBound <= count)
                precondition(layout.width == first.width, "Paging must keep the switcher width stable")
                precondition(layout.itemWidth > 0 && layout.spacing >= 0)
                let row = CGFloat(visible.count) * layout.itemWidth + CGFloat(visible.count - 1) * layout.spacing
                precondition(row <= layout.width + 0.5 && layout.width + 16 <= screenWidth)
            }
        }
        print("Passed single-row sizing and paging tests.")
    }

    /// Render one live switcher, changing only the shared Appearance preference.
    /// Use icons from familiar apps if already running. Never query their windows.
    @MainActor private static func exerciseThemes(save: Bool) throws {
        precondition(ProcessInfo.processInfo.environment["BEN_HOME"] != nil, "Use Tests/QuickAccess.sh")
        NSApplication.shared.setActivationPolicy(.accessory)
        let store = Store.shared
        store.config.language = .en
        store.config.quickAccessEnabled = true
        store.config.dockEnabled = false
        let apps = [
            "com.apple.finder", "com.apple.Safari", "com.apple.Notes", "com.apple.mail",
            "com.apple.iCal", "com.apple.Music", "com.apple.Terminal", "com.apple.Preview",
            "com.google.Chrome", "com.microsoft.VSCode", "com.apple.systempreferences"
        ].compactMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0).first }
        let windows = ["Downloads", "Design Review", "Project Notes", "Team Calendar"].enumerated().map { i, title in
            QuickWindow(app: i < apps.count ? apps[i] : .current,
                        element: AXUIElementCreateApplication(getpid()), title: title,
                        minimized: i == 3, current: i == 0, rank: i)
        }
        let frame = CGRect(x: 0, y: 0, width: 1280, height: 800)
        let host = NSHostingView(rootView: QuickAccessView(windows: windows, selected: 1, frame: frame) { _ in })
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.contentView = host
        panel.setFrame(CGRect(origin: CGPoint(x: -4000, y: -4000), size: host.fittingSize), display: true)
        panel.orderBack(nil)
        defer { panel.orderOut(nil) }

        let previews = URL(fileURLWithPath: "build/quick-access", isDirectory: true)
        if save { try FileManager.default.createDirectory(at: previews, withIntermediateDirectories: true) }
        let samples: [ThemeID] = [.sonmai, .hanoi, .cyberpunk, .suong, .ben]
        var colors: [ThemeID: [CGFloat]] = [:]
        for enabled in [false, true] {
            store.config.dockEnabled = enabled
            for theme in save && !enabled ? ThemeID.allCases : samples {
                store.config.theme = theme
                // Let SwiftUI update the scene, then lay out again after its skyline changes height.
                RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                panel.setContentSize(host.fittingSize)
                RunLoop.main.run(until: Date().addingTimeInterval(0.1))
                host.layoutSubtreeIfNeeded()
                precondition(host.bounds.width > host.bounds.height * 2, "Expected a single row of four apps")
                guard let image = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
                    preconditionFailure("Cannot capture \(theme) switcher")
                }
                host.cacheDisplay(in: host.bounds, to: image)
                if save, !enabled {
                    try image.representation(using: .png, properties: [:])!.write(to: previews.appendingPathComponent(theme.rawValue + ".png"))
                }
                guard samples.contains(theme) else { continue }
                // Probe between the middle tiles, 5pt inside the panel after its 8pt outer margin.
                let y = image.pixelsHigh - Int(13 * panel.backingScaleFactor)
                let color = image.colorAt(x: image.pixelsWide / 2, y: y)!.usingColorSpace(.sRGB)!
                let rgb = [color.redComponent, color.greenComponent, color.blueComponent]
                func distance(_ other: [CGFloat]) -> CGFloat { zip(rgb, other).map { abs($0 - $1) }.max()! }
                if let previous = colors[theme] {
                    precondition(distance(previous) < 0.04, "Dock visibility changed \(theme) switcher colors")
                } else {
                    for (id, other) in colors {
                        precondition(distance(other) > 0.04, "Switcher looks unchanged between \(id) and \(theme): \(other), \(rgb)")
                    }
                    colors[theme] = rgb
                }
            }
        }
        print("Passed live Quick Access theme changes with and without the dock.")
    }

    /// Launch a separate process so the AX calls use the same cross-process path as Dockie.
    private static func fixture() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        let windows = ["First", "Second"].enumerated().map { i, title in
            let window = NSWindow(contentRect: CGRect(x: 200 + 30 * i, y: 200, width: 256, height: 128),
                                  styleMask: [.titled, .miniaturizable], backing: .buffered, defer: false)
            window.title = title
            window.orderBack(nil)
            return window
        }
        FileHandle.standardOutput.write(Data([1]))
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { NSApp.terminate(nil) }
        withExtendedLifetime(windows) { NSApp.run() }
    }

    private static func exerciseWindows() throws {
        _ = NSApplication.shared
        guard AXIsProcessTrusted() else { print("Skipped window tests. The test process needs Accessibility."); return }
        let old = NSWorkspace.shared.frontmostApplication
        let process = Process(), ready = Pipe()
        process.executableURL = Bundle.main.executableURL
        process.arguments = ["--fixture"]
        process.standardOutput = ready
        try process.run()
        defer { process.terminate(); old?.activate() }
        precondition(ready.fileHandleForReading.readData(ofLength: 1) == Data([1]))
        let app = NSRunningApplication(processIdentifier: process.processIdentifier)!
        func wait(_ check: () -> Bool) -> Bool {
            let end = Date().addingTimeInterval(2)
            repeat {
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                if check() { return true }
            } while Date() < end
            return false
        }
        precondition(wait { QuickWindow.snapshot([app]).count == 2 })
        let windows = QuickWindow.snapshot([app])
        for name in ["First", "Second"] {
            let target = windows.first { $0.title == name }!
            if name == "Second" {
                AXUIElementSetAttributeValue(target.element, kAXMinimizedAttribute as CFString, kCFBooleanTrue)
                precondition(wait { QuickWindow.snapshot([app]).last?.minimized == true })
            }
            QuickWindow.snapshot([app]).first { $0.title == name }!.activate()
            precondition(wait {
                guard let first = QuickWindow.snapshot([app]).first else { return false }
                return first.title == name && first.current && !first.minimized
            })
        }
        QuickAccess.shared.setEnabled(true)
        precondition(QuickAccess.shared.isRunning)
        QuickAccess.shared.setEnabled(false)
        precondition(!QuickAccess.shared.isRunning)
        print("Passed AX discovery, focus, restore and event tap lifecycle tests.")
    }
}
