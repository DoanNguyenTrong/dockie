import AppKit

/// Exercise DockContainer with local mouse events on each attached display.
/// The isolated profile disables real media monitoring, commands and artwork requests.
@main @MainActor enum MediaInteractionTests {
    static func main() throws {
        let env = ProcessInfo.processInfo.environment
        precondition(env["BEN_HOME"] != nil && env["BEN_MOUSE"] == "none" && env["BEN_MEDIA"] == nil,
                     "Run through Tests/run.sh without a BEN_MEDIA override")
        NSApplication.shared.setActivationPolicy(.accessory)
        let store = Store.shared
        store.config.language = .en
        store.config.theme = .tau
        store.config.hideMode = .always
        store.config.iconSize = 54
        store.config.magnifyOn = false
        store.ws.widgets = [.music]
        store.ws.spans = ["music": 3]
        store.ws.apps = []
        store.ws.folders = []
        let player = Music.shared
        player.heard(["com.apple.finder", "com.apple.Safari"], immediate: true)
        player.choose("com.apple.finder")
        precondition(!NSScreen.screens.isEmpty, "Run in a graphical session")
        for (index, screen) in NSScreen.screens.enumerated() {
            let dock = DockController(screen: screen)
            defer { dock.close() }
            dock.panel.orderOut(nil)
            dock.state.reveal = 1
            guard let slot = dock.slot(id: "w:music"), let view = dock.panel.contentView else { fatalError() }
            let layout = MusicTileLayout(span: 3, hasTrack: true, hovered: true)
            let scale = dock.state.k * store.config.iconSize / 46
            func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
                NSPoint(x: slot.x + slot.w / 2 + (x - layout.width / 2) * scale,
                        y: DockController.margin + dock.state.height / 2 + (24 - y) * scale)
            }
            func click(_ p: NSPoint) {
                func event(_ type: NSEvent.EventType) -> NSEvent {
                    NSEvent.mouseEvent(with: type, location: p, modifierFlags: [], timestamp: 0,
                                       windowNumber: dock.panel.windowNumber, context: nil,
                                       eventNumber: 0, clickCount: 1, pressure: 1)!
                }
                view.mouseDown(with: event(.leftMouseDown))
                view.mouseUp(with: event(.leftMouseUp))
            }
            func render(_ name: String) throws {
                guard CommandLine.arguments.contains("--render") else { return }
                let dir = URL(fileURLWithPath: "build/media", isDirectory: true)
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let frame = NSRect(x: slot.x - 9, y: 0, width: slot.w + 18, height: dock.state.height + 50)
                RunLoop.main.run(until: Date().addingTimeInterval(0.15))
                view.layoutSubtreeIfNeeded()
                let rep = view.bitmapImageRepForCachingDisplay(in: frame)!
                view.cacheDisplay(in: frame, to: rep)
                try rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("\(name)-\(index).png"))
            }

            try render("default")
            for (i, control) in layout.controls.enumerated() {
                let box = layout.frame(at: i)
                let p = point(box.midX, box.midY)
                dock.pointer(dock.screenPoint(p))
                precondition(dock.state.musicControl == control)
                if control == .toggle { try render("hover") }
                click(p)
                precondition(!Popup.shared.isOpen)
            }
            for p in [point(26, 24), point(110, 11)] {
                dock.pointer(dock.screenPoint(p))
                precondition(dock.state.musicControl == nil)
                click(p)
                precondition(Popup.shared.isOpen && Popup.shared.owner === dock)
                Popup.shared.close()
            }
            print("Passed Media hover, three buttons, artwork and title on display \(index + 1).")
        }
    }
}
