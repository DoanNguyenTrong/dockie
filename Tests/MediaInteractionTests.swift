import AppKit

/// Exercise DockContainer with local mouse events on each attached display.
/// The isolated profile disables real media monitoring, commands and artwork requests.
@main @MainActor enum MediaInteractionTests {
    static func main() throws {
        let env = ProcessInfo.processInfo.environment
        precondition(env["BEN_HOME"]?.isEmpty == false && env["BEN_DOCK_DOMAIN"]?.hasPrefix("app.dockie.tests.") == true
                     && env["BEN_MOUSE"] == "none" && env["BEN_MEDIA"] == nil, "Run through Tests/run.sh")
        NSApplication.shared.setActivationPolicy(.accessory)
        // Seed the disposable workspace before Store can import the user's macOS Dock.
        let workspace = Workspace(name: "Media", symbol: "waveform", apps: [], folders: [], widgets: [.music])
        var config = Config()
        config.workspaces = [workspace]
        config.current = workspace.id
        config.addedCapture = true
        config.addedPet = true
        config.showOtherRunning = false
        config.language = .en
        config.theme = .tau
        config.hideMode = .always
        config.iconSize = 54
        config.magnifyOn = false
        try JSONEncoder().encode(config).write(to: Store.dir.appendingPathComponent("config.json"), options: .withoutOverwriting)
        let store = Store.shared
        precondition(store.ws.span(.music) == 3)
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
            func snapshot(_ target: NSView, _ frame: NSRect, save name: String? = nil) throws -> NSBitmapImageRep {
                target.layoutSubtreeIfNeeded()
                let rep = target.bitmapImageRepForCachingDisplay(in: frame)!
                target.cacheDisplay(in: frame, to: rep)
                if let name, CommandLine.arguments.contains("--render") {
                    let dir = URL(fileURLWithPath: "build/media", isDirectory: true)
                    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    try rep.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("\(name)-\(index).png"))
                }
                return rep
            }
            let tile = NSRect(x: slot.x - 9, y: 0, width: slot.w + 18, height: dock.state.height + 50)
            if CommandLine.arguments.contains("--render") {
                RunLoop.main.run(until: Date().addingTimeInterval(0.15))
                _ = try snapshot(view, tile, save: "default")
            }
            for (i, control) in layout.controls.enumerated() {
                let box = layout.frame(at: i)
                let p = point(box.midX, box.midY)
                dock.pointer(dock.screenPoint(p))
                precondition(dock.state.musicControl == control)
                if control == .toggle {
                    let radius = 10 * scale
                    let glyph = NSRect(x: p.x - radius, y: p.y - radius, width: 2 * radius, height: 2 * radius).integral
                    try checkPlayback(player) { phase in
                        precondition(dock.state.musicControl == .toggle && dock.state.hovered == slot.id)
                        let image = try snapshot(view, glyph)
                        if CommandLine.arguments.contains("--render") { _ = try snapshot(view, tile, save: phase) }
                        return image
                    }
                }
                click(p)
                precondition(!Popup.shared.isOpen)
            }
            for (i, p) in [point(26, 24), point(110, 11)].enumerated() {
                dock.pointer(dock.screenPoint(p))
                precondition(dock.state.musicControl == nil)
                click(p)
                precondition(Popup.shared.isOpen && Popup.shared.owner === dock)
                if i == 0 {
                    guard let panel = NSApp.windows.first(where: { $0 is KeyPanel && $0.isVisible }),
                          let host = panel.contentView else { fatalError("Missing Media panel") }
                    panel.orderOut(nil)
                    // Let the panel's presentation spring finish before measuring its toggle.
                    RunLoop.main.run(until: Date().addingTimeInterval(0.35))
                    try checkPlayback(player) { phase in
                        try snapshot(host, host.bounds, save: "panel-\(phase)")
                    }
                    precondition(Popup.shared.isOpen && Popup.shared.owner === dock)
                }
                Popup.shared.close()
            }
            print("Passed Media play/pause glyphs, hover, three buttons, artwork and title on display \(index + 1).")
        }
    }

    // Keep the same view, pointer and pinned source throughout. Check the button
    // while the command is pending, then confirm it using simulated audio events.
    private static func checkPlayback(_ player: Music, capture: (String) throws -> NSBitmapImageRep) throws {
        func expect(_ phase: String, playing: Bool) throws {
            precondition(player.source?.id == "com.apple.finder" && player.buttonPlaying == playing)
            RunLoop.main.run(until: Date().addingTimeInterval(0.21))
            let image = try capture(phase)
            let runs = symbolRuns(image)
            precondition(runs == (playing ? 2 : 1), "Wrong Media glyph for \(phase), saw \(runs) strokes")
        }
        try expect("hover", playing: true)
        for target in [false, true] {
            player.beginToggle()
            precondition(player.playing != target)
            try expect(target ? "resuming" : "pausing", playing: target)
            player.heard(target ? ["com.apple.Safari", "com.apple.finder"] : ["com.apple.Safari"], immediate: true)
            precondition(player.playing == target)
            try expect(target ? "resumed" : "paused", playing: target)
        }
    }

    // A horizontal scan through pause intersects two bars. Play intersects one triangle.
    // Ignore text, artwork, hover labels and the animated dock background.
    private static func symbolRuns(_ image: NSBitmapImageRep) -> Int {
        let x = image.pixelsWide / 2
        func color(_ x: Int, _ y: Int) -> NSColor { image.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)! }
        var y = image.pixelsHigh / 2, radius = x
        let panel = image.size.width > 100
        if panel {
            // The panel has a dark glyph on the train theme's gold 44 pt button.
            // Locate its center beside the glyph, independent of the source and permission rows.
            let scale = CGFloat(image.pixelsWide) / image.size.width
            let rows = (0..<image.pixelsHigh).filter { row in
                let c = color(x + Int(15 * scale), row)
                return c.redComponent > 0.85 && c.greenComponent > 0.6 && c.blueComponent < 0.55
            }
            guard let first = rows.first, let last = rows.last else { fatalError("Missing Media button") }
            y = (first + last) / 2
            radius = Int(12 * scale)
        }
        var runs = 0, previous = false
        for column in (x - radius)..<(x + radius) {
            let pixel = color(column, y)
            let ink = panel ? pixel.redComponent < 0.4 : pixel.redComponent > 0.8
            if ink && !previous { runs += 1 }
            previous = ink
        }
        return runs
    }
}
