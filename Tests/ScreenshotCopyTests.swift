import AppKit

/// Tests/run.sh Tests/ScreenshotCopyTests.swift. Never use the user's clipboard or Pictures folder.
@main @MainActor enum ScreenshotCopyTests {
    static func main() throws {
        precondition(ProcessInfo.processInfo.environment["BEN_HOME"] != nil, "Use Tests/run.sh")
        let clipboard = NSPasteboard.withUniqueName()
        defer { clipboard.releaseGlobally() }
        Store.shared.config.shotCopy = false

        let url = try Media.new("Screenshot", "PNG", Media.shots)
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 813, pixelsHigh: 467,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        var red = [255, 0, 0, 255]
        bitmap.setPixel(&red, atX: 812, y: 466)
        let png = bitmap.representation(using: .png, properties: [:])!
        try png.write(to: url)

        precondition(ScreenshotClipboard.canCopy(url))
        precondition(ScreenshotClipboard.copy(url, to: clipboard))
        precondition(clipboard.data(forType: .png) == png)
        precondition(clipboard.pasteboardItems?.count == 1 && clipboard.data(forType: .fileURL) == nil)
        let image = NSBitmapImageRep(data: clipboard.data(forType: .tiff)!)!
        precondition(image.pixelsWide == 813 && image.pixelsHigh == 467)
        precondition(image.colorAt(x: 812, y: 466)!.redComponent > 0.95)
        precondition(!Store.shared.config.shotCopy, "A manual copy must leave automatic copying off")

        let video = try Media.new("Screen Recording", "mp4", Media.shots)
        try png.write(to: video)
        let broken = try Media.new("Unreadable", "png", Media.shots)
        try Data("invalid".utf8).write(to: broken)
        let missing = Media.shots.appendingPathComponent("Deleted.png")
        let count = clipboard.changeCount
        precondition(!ScreenshotClipboard.canCopy(video))
        for file in [video, broken, missing] {
            precondition(!ScreenshotClipboard.copy(file, to: clipboard))
            precondition(clipboard.changeCount == count && clipboard.data(forType: .png) == png)
        }
        print("Passed full-resolution image copy, PNG and TIFF, manual copy with auto-copy off, video exclusion and failed reads.")
    }
}
