import AppKit
import Carbon.HIToolbox

/// Tests/run.sh Tests/CompactSwitcherTests.swift
/// Route events directly, without posting input or activating other applications.
@main @MainActor enum CompactSwitcherTests {
    static func main() async throws {
        precondition(ProcessInfo.processInfo.environment["BEN_HOME"] != nil)
        NSApplication.shared.setActivationPolicy(.accessory)
        var activations: [pid_t] = []
        let router = CompactSwitcher { activations.append($0.processIdentifier) }
        let source = CGEventSource(stateID: .privateState)
        func press(_ key: Int, _ flags: CGEventFlags = .maskCommand, repeatKey: Bool = false) -> Bool {
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(key), keyDown: true)!
            event.flags = flags
            if repeatKey { event.setIntegerValueField(.keyboardEventAutorepeat, value: 1) }
            return router.handle(.keyDown, event)
        }
        func release() async throws {
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Command), keyDown: false)!
            event.flags = []
            precondition(!router.handle(.flagsChanged, event))
            try await Task.sleep(for: .milliseconds(40))
        }

        precondition(!press(kVK_Tab, []))
        precondition(!press(kVK_Tab, .maskAlternate))
        precondition(!press(kVK_Tab, [.maskControl, .maskCommand]))
        precondition(!press(kVK_ANSI_F))
        precondition(!press(kVK_Tab, repeatKey: true))
        precondition(!press(kVK_LeftArrow))

        let list = router.order.snapshot()
        guard !list.isEmpty, NSScreen.main != nil else { print("No active graphical session"); return }
        router.order.setEnabled(true)
        router.order.seed(list.map(\.processIdentifier))
        precondition(press(kVK_Tab))
        precondition(press(kVK_Escape))
        try await release()
        precondition(activations.isEmpty)
        precondition(press(kVK_Tab))
        try await release()
        precondition(activations == [list[1 % list.count].processIdentifier])
        precondition(press(kVK_Tab, [.maskShift, .maskCommand]))
        try await release()
        precondition(activations.last == list.last?.processIdentifier)
        precondition(press(kVK_Tab))
        precondition(press(kVK_LeftArrow))
        precondition(press(kVK_Return))
        try await release()
        precondition(activations.count == 3 && activations.last == list[0].processIdentifier)
        precondition(press(kVK_Tab))
        precondition(!router.handle(.tapDisabledByTimeout, CGEvent(source: source)!))
        try await release()
        precondition(activations.count == 3)
        router.order.setEnabled(false)
        print("Passed compact shortcut routing, reverse, release, Return, Escape, timeout and unrelated keys.")
    }
}
