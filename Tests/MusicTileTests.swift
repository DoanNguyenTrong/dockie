import Foundation

/// Tests/run.sh Tests/MusicTileTests.swift. No player, music service or dock windows.
@main enum MusicTileTests {
    static func main() {
        let full: [MusicTileControl] = [.previous, .toggle, .next]
        precondition(full.map(\.rawValue) == ["previous track", "playpause", "next track"])
        for span in WidgetKind.music.sizes {
            for hovered in [false, true] {
                let idle = MusicTileLayout(span: span, hasTrack: false, hovered: hovered)
                precondition(idle.controls.isEmpty)
                let active = MusicTileLayout(span: span, hasTrack: true, hovered: hovered)
                let expected: [MusicTileControl] = switch span {
                case 2: [.toggle, .next]
                case 3: hovered ? full : []
                case 4: full
                default: []
                }
                precondition(active.controls == expected)
                for scale: CGFloat in [0.48, 32.0 / 46, 1, 72.0 / 46] {
                    check(active: active, idle: idle, span: span, scale: scale)
                }
            }
        }
        print("Passed idle and active media hit targets at all four widget sizes and scales.")

        let old = AppLanguage.current
        defer { AppLanguage.current = old }
        for language in AppLanguage.allCases {
            AppLanguage.current = language
            let toggle = MusicTileControl.toggle
            precondition(toggle.title(playing: true, system: false) == tr("Tạm dừng", "Pause"))
            precondition(toggle.title(playing: false, system: false) == tr("Phát", "Play"))
            for control in full {
                let system = control.title(playing: true, system: true)
                precondition(system.contains(tr("hệ thống", "System")))
                precondition(system != control.title(playing: true, system: false))
            }
        }
        print("Passed bilingual direct and system media control labels.")
    }

    private static func check(active: MusicTileLayout, idle: MusicTileLayout, span: Int, scale: CGFloat) {
        let center = CGPoint(x: 541.5, y: 34.25)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: center.x + (x - WidgetKind.width(span) / 2) * scale, y: center.y + (24 - y) * scale)
        }
        func hit(_ x: CGFloat, _ y: CGFloat) -> MusicTileControl? {
            let p = point(x, y)
            precondition(idle.control(at: p, center: center, scale: scale) == nil)
            return active.control(at: p, center: center, scale: scale)
        }
        // Artwork, titles and padding open the panel. The hover row must stay below the title.
        for y: CGFloat in [4, 12, 24, 36, 44] {
            precondition(hit(26, y) == nil && hit(46, y) == nil && hit(active.width - 1, y) == nil)
        }
        if span >= 3 { precondition(hit(110, 11.5) == nil) }
        if span == 4 { precondition(hit(110, 32) == nil) }
        for i in active.controls.indices {
            let box = active.frame(at: i)
            precondition(box.width >= 28 && box.height >= 24)
            precondition(box.minX > 46 && box.maxX < active.width && box.minY >= 0 && box.maxY <= 48)
            precondition(hit(box.midX, box.midY) == active.controls[i])
            precondition(hit(box.minX + 0.1, box.minY + 0.1) == active.controls[i])
            precondition(hit(box.maxX - 0.1, box.maxY - 0.1) == active.controls[i])
            precondition(hit(box.midX, box.minY - 0.1) == nil && hit(box.midX, box.maxY + 0.1) == nil)
            if i > 0 { precondition(hit(box.minX - 0.1, box.midY) == active.controls[i - 1]) }
        }
    }
}
