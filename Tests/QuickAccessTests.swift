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

        let trim = QuickAccess.shared
        let dockRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").isEmpty
        trim.setEnabled(true)
        precondition(trim.isRunning == (AXIsProcessTrusted() && dockRunning))
        trim.setEnabled(false)
        precondition(!trim.isRunning)
        print("Passed native app switcher placement and enable/disable tests.")

        let folder = URL(fileURLWithPath: "build/app-switcher", isDirectory: true)
        let save = CommandLine.arguments.contains("--render")
        if save { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        for id in ThemeID.allCases {
            try autoreleasepool {
                try checkArtwork(id, output: save ? folder.appendingPathComponent(id.rawValue + ".png") : nil)
            }
        }
        print("Passed transparent app switcher rendering for \(ThemeID.allCases.count) themes.")
    }

    private static func checkArtwork(_ id: ThemeID, output: URL?) throws {
        let size = CGSize(width: 850, height: 176)
        let view = AppSwitcherTrim(size: size, theme: Theme.all[id]!)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        renderer.isOpaque = false
        guard let image = renderer.cgImage else { preconditionFailure("Cannot render \(id)") }
        precondition(image.width == 858 && image.height == 248, "Incorrect trim size for \(id)")
        let bitmap = NSBitmapImageRep(cgImage: image)
        if let output { try bitmap.representation(using: .png, properties: [:])!.write(to: output) }

        // Inspect the full icon area. A faint tint there can obscure the system switcher.
        func hasArtwork(in rect: CGRect) -> Bool {
            for y in Int(rect.minY)..<Int(rect.maxY) {
                for x in Int(rect.minX)..<Int(rect.maxX) {
                    if bitmap.colorAt(x: x, y: y)!.alphaComponent > 0 { return true }
                }
            }
            return false
        }
        let native = CGRect(origin: CGPoint(x: 4, y: 68), size: size)
        precondition(!hasArtwork(in: native.insetBy(dx: 24, dy: 24)), "Trim overlaps native icons for \(id)")
        let border = CGRect(x: native.midX - 4, y: native.maxY - 2, width: 8, height: 4)
        precondition(hasArtwork(in: border), "Missing trim around \(id)")
        if id == .hanoi {
            let skyline = CGRect(x: 4, y: 0, width: size.width, height: 54)
            precondition(hasArtwork(in: skyline), "Hanoi skyline is missing above the switcher")
        }
    }
}
