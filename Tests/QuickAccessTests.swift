import AppKit
import ApplicationServices
import Carbon.HIToolbox

@main enum QuickAccessTests {
    static func main() throws {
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
        if CommandLine.arguments.contains("--windows") { try exerciseWindows() }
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
