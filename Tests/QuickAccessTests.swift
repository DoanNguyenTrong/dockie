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
        let movement = sampleCount(in: skyline) { x, y in
            first.colorAt(x: x, y: y) != later.colorAt(x: x, y: y)
        }
        precondition(movement > 50, "The train scene did not animate")

        let moved = render(.tau, entries: entries, selected: 3)
        for i in [1, 3] {
            let tile = entries[i].frame.offsetBy(dx: 4, dy: 68)
            let changed = sampleCount(in: tile) { x, y in
                first.colorAt(x: x, y: y) != moved.colorAt(x: x, y: y)
            }
            precondition(changed > 50, "Selection did not update at icon \(i)")
        }
        _ = render(.hanoi, entries: [entries[0]], selected: 0)
        let compact = (entries + entries).enumerated().map { i, entry in
            SwitcherEntry(name: entry.name, icon: entry.icon, badge: entry.badge,
                          frame: CGRect(x: 24 + 62 * i, y: 24, width: 56, height: 56))
        }
        _ = render(.ben, entries: compact, selected: compact.count - 1)
        print("Passed animation, selection, single-app and compact layout tests.")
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

    private static func render(_ id: ThemeID, entries: [SwitcherEntry], selected: Int = 1, time: Double = 0.25) -> NSBitmapImageRep {
        let last = entries.last!.frame
        let size = CGSize(width: last.maxX + 24, height: last.maxY + 24)
        let view = AppSwitcherView(size: size, theme: Theme.all[id]!,
                                   entries: entries, selected: selected, time: time)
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
