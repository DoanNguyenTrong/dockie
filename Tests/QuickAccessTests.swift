import AppKit
import ApplicationServices
import SwiftUI

@main @MainActor enum QuickAccessTests {
    static func main() throws {
        NSApplication.shared.setActivationPolicy(.accessory)
        let bounds = CGRect(x: 2256, y: 18, width: 1248, height: 176)
        let panel = QuickAccess.panelFrame(for: bounds, primaryTop: 1117)
        precondition(panel == CGRect(x: 2252, y: 919, width: 1256, height: 248),
                     "Incorrect Quartz to AppKit conversion on a second display: \(panel)")

        let switcher = QuickAccess.shared
        let dockRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").isEmpty
        switcher.setEnabled(true)
        precondition(switcher.isRunning == (AXIsProcessTrusted() && dockRunning))
        switcher.setEnabled(false)
        precondition(!switcher.isRunning)
        print("Passed native app switcher placement and enable/disable tests.")

        let folder = URL(fileURLWithPath: "build/app-switcher", isDirectory: true)
        let save = CommandLine.arguments.contains("--render")
        if save { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        precondition(ProcessInfo.processInfo.environment["BEN_HOME"] != nil, "Use Tests/QuickAccess.sh")
        Store.shared.config.dockEnabled = false
        let entries = sampleApps()
        var missingIcon: [ThemeID] = []
        var missingBackground: [ThemeID] = []
        for id in ThemeID.allCases {
            try autoreleasepool {
                let image = render(id, entries: entries)
                if save {
                    let output = folder.appendingPathComponent(id.rawValue + ".png")
                    try image.representation(using: .png, properties: [:])!.write(to: output)
                }
                // Between icons the panel must obscure the system switcher underneath.
                let gap = image.colorAt(x: image.pixelsWide / 2, y: 156)!
                if gap.alphaComponent < 0.98 { missingBackground.append(id) }
                // Check the compass face inside the selected Safari icon.
                let safari = entries[1].frame.offsetBy(dx: 4, dy: 68).insetBy(dx: 18, dy: 18)
                let blue = sampleCount(in: safari) { x, y in
                    let c = image.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!
                    return c.blueComponent > 0.45 && c.blueComponent - c.redComponent > 0.10
                }
                if blue < 100 { missingIcon.append(id) }
            }
        }
        precondition(missingBackground.isEmpty, "Transparent panel for \(missingBackground)")
        precondition(missingIcon.isEmpty, "Missing colored app icon for \(missingIcon)")
        print("Passed app switcher background and icon tests for \(ThemeID.allCases.count) themes.")

        let first = render(.tau, entries: entries)
        let later = render(.tau, entries: entries, time: 1.25)
        let skyline = CGRect(x: 4, y: 4, width: first.pixelsWide - 8, height: 64)
        let movement = different(first, later, in: skyline)
        precondition(movement > 50, "The train scene did not animate")

        let moved = render(.tau, entries: entries, selected: 3)
        for i in [1, 3] {
            let tile = entries[i].frame.offsetBy(dx: 4, dy: 68)
            let changed = different(first, moved, in: tile)
            precondition(changed > 50, "Selection did not update at icon \(i)")
        }
        _ = render(.hanoi, entries: [entries[0]], selected: 0)
        let compact = (entries + entries).enumerated().map { i, entry in
            SwitcherEntry(name: entry.name, icon: entry.icon, badge: entry.badge,
                          frame: CGRect(x: 24 + 62 * i, y: 24, width: 56, height: 56))
        }
        try checkAppearance(entries, compact: compact, saveTo: save ? folder : nil)
        try checkPanelSizes(entries, saveTo: save ? folder : nil)
        print("Passed animation, selection, single-app and compact layout tests.")
    }

    private static func different(_ a: NSBitmapImageRep, _ b: NSBitmapImageRep, in rect: CGRect? = nil) -> Int {
        let whole = CGRect(x: 0, y: 0, width: a.pixelsWide, height: a.pixelsHigh)
        return sampleCount(in: rect ?? whole) { x, y in
            let lhs = a.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!
            let rhs = b.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!
            // After rendering all themes, antialiasing at the river's edge can
            // differ by a single 8-bit step even with a fixed animation time.
            let delta = max(abs(lhs.redComponent - rhs.redComponent), abs(lhs.greenComponent - rhs.greenComponent),
                            abs(lhs.blueComponent - rhs.blueComponent), abs(lhs.alphaComponent - rhs.alphaComponent))
            return (delta * 255).rounded() > 1
        }
    }

    private static func checkAppearance(_ entries: [SwitcherEntry], compact: [SwitcherEntry], saveTo folder: URL?) throws {
        func bright(_ image: NSBitmapImageRep, in rect: CGRect) -> Int {
            sampleCount(in: rect) { x, y in
                image.colorAt(x: x, y: y)!.usingColorSpace(.sRGB)!.blueComponent > 0.55
            }
        }
        let store = Store.shared
        store.config.switcher = SwitcherAppearance(theme: .ben)
        let river = render(.ben, entries: entries, appearance: store.config.switcher)
        store.config.theme = .tau
        store.config.iconSize = 32
        store.config.magnifyOn = false
        store.config.showLabels = false
        store.config.showBoat = false
        store.config.badges = false
        let unchanged = render(.ben, entries: entries, appearance: store.config.switcher)
        precondition(different(river, unchanged) == 0, "Dock settings changed the app switcher")
        store.config.switcher.showBoat = false
        let noBoat = render(.ben, entries: entries, appearance: store.config.switcher)
        let skyline = CGRect(x: 4, y: 4, width: river.pixelsWide - 8, height: 64)
        precondition(different(river, noBoat, in: skyline) > 10, "Boat preference had no effect")

        var options = SwitcherAppearance(theme: .muc, iconSize: 128, magnify: 2)
        let maximum = render(.muc, entries: entries, appearance: options)
        options.magnifyOn = false
        let uniform = render(.muc, entries: entries, appearance: options)
        let finder = entries[0].frame.offsetBy(dx: 4, dy: 68)
        let safari = entries[1].frame.offsetBy(dx: 4, dy: 68)
        precondition(bright(uniform, in: finder) > 2 * bright(maximum, in: finder), "Missing magnification")
        precondition(bright(maximum, in: safari) == bright(uniform, in: safari), "Focus exceeded configured size")
        options.badges = false
        let noBadges = render(.muc, entries: entries, appearance: options)
        let messages = entries[4].frame.offsetBy(dx: 4, dy: 68)
        precondition(different(uniform, noBadges, in: messages) > 10, "Badge preference had no effect")
        options.iconSize = 56
        options.magnifyOn = true
        let minimum = render(.muc, entries: entries, appearance: options)
        precondition(bright(minimum, in: safari) > 40 && bright(maximum, in: safari) > 3 * bright(minimum, in: safari),
                     "Icon size did not change on the native target")
        let name = CGRect(x: safari.minX, y: safari.midY + 34, width: safari.width, height: 22)
        options.showLabels = false
        let noLabel = render(.muc, entries: entries, appearance: options)
        precondition(bright(minimum, in: name) > 5 && bright(noLabel, in: name) == 0, "Missing or misplaced label")

        options = SwitcherAppearance(theme: .ben, iconSize: 128, magnifyOn: false)
        let crowded = render(.ben, entries: compact, selected: compact.count - 1, appearance: options)
        options.iconSize = 56
        let fitted = render(.ben, entries: compact, selected: compact.count - 1, appearance: options)
        precondition(different(fitted, crowded) == 0, "A large icon overflowed a compact native button")
        if let folder {
            for (name, image) in [("compact", crowded), ("uniform", uniform)] {
                let output = folder.appendingPathComponent("switcher-\(name).png")
                try image.representation(using: .png, properties: [:])!.write(to: output)
            }
        }
        print("Passed independent appearance, icon limits, magnification, caption, badge and boat tests.")
    }

    private static func checkPanelSizes(_ apps: [SwitcherEntry], saveTo folder: URL?) throws {
        var previous = CGSize.zero
        for (name, points) in [("small", 56.0), ("medium", 92.0), ("large", 128.0)] {
            let appearance = SwitcherAppearance(theme: .dienbien, iconSize: points)
            let layout = SwitcherLayout(count: apps.count, appearance: appearance, maxWidth: 1600)
            let entries = apps.enumerated().map { i, app in
                SwitcherEntry(name: app.name, icon: app.icon, badge: app.badge, frame: layout.frame(at: i))
            }
            let view = AppSwitcherView(size: layout.size, theme: Theme.all[.dienbien]!, entries: entries,
                                       selected: 1, time: 0.25, appearance: appearance)
            guard let image = ImageRenderer(content: view).cgImage else { preconditionFailure("Missing row") }
            let actual = CGSize(width: image.width, height: image.height)
            precondition(actual.width > previous.width && actual.height > previous.height)
            precondition(abs(actual.width - layout.size.width - 8) <= 1)
            precondition(abs(actual.height - layout.size.height - Scene.head - 8) <= 1)
            previous = actual
            if let folder {
                let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
                try png.write(to: folder.appendingPathComponent("switcher-\(name).png"))
            }
        }
        print("Passed rendered switcher resizing at 56, 92 and 128 pt.")
    }

    private static func sampleApps() -> [SwitcherEntry] {
        let apps: [(String, String, String?)] = [
            ("Finder", "com.apple.finder", nil), ("Safari", "com.apple.Safari", nil),
            ("Calendar", "com.apple.iCal", "3"), ("Preview", "com.apple.Preview", nil),
            ("Messages", "com.apple.MobileSMS", "12"), ("System Settings", "com.apple.systempreferences", nil)
        ]
        let workspace = NSWorkspace.shared
        return apps.enumerated().map { i, app in
            let (name, id, badge) = app
            guard let url = workspace.urlForApplication(withBundleIdentifier: id) else {
                preconditionFailure("Missing system app \(id)")
            }
            return SwitcherEntry(name: name, icon: Apps.shared.icon(url.path), badge: badge,
                                 frame: CGRect(x: 24 + 134 * i, y: 24, width: 128, height: 128))
        }
    }

    private static func render(_ id: ThemeID, entries: [SwitcherEntry], selected: Int = 1, time: Double = 0.25,
                               appearance: SwitcherAppearance = .init()) -> NSBitmapImageRep {
        let last = entries.last!.frame
        let size = CGSize(width: last.maxX + 24, height: last.maxY + 24)
        let view = AppSwitcherView(size: size, theme: Theme.all[id]!,
                                   entries: entries, selected: selected, time: time, appearance: appearance)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        guard let image = renderer.cgImage else { preconditionFailure("Cannot render \(id)") }
        precondition(image.width == Int(size.width) + 8 && image.height == Int(size.height) + 72,
                     "Incorrect switcher size for \(id)")
        return NSBitmapImageRep(cgImage: image)
    }

    private static func sampleCount(in rect: CGRect, matching test: (Int, Int) -> Bool) -> Int {
        var matches = 0
        for y in stride(from: Int(rect.minY), to: Int(rect.maxY), by: 3) {
            for x in stride(from: Int(rect.minX), to: Int(rect.maxX), by: 3) where test(x, y) { matches += 1 }
        }
        return matches
    }
}
