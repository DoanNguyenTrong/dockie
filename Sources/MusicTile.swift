import SwiftUI

enum MusicTileControl: String, CaseIterable {
    case previous = "previous track", toggle = "playpause", next = "next track"

    func title(playing: Bool, system: Bool) -> String {
        if system {
            return switch self {
            case .previous: tr("Bài trước qua hệ thống", "System Previous Track")
            case .toggle: tr("Phát hoặc tạm dừng qua hệ thống", "System Play/Pause")
            case .next: tr("Bài tiếp qua hệ thống", "System Next Track")
            }
        }
        return switch self {
        case .previous: tr("Bài trước", "Previous Track")
        case .toggle: playing ? tr("Tạm dừng", "Pause") : tr("Phát", "Play")
        case .next: tr("Bài tiếp", "Next Track")
        }
    }

    func symbol(playing: Bool) -> String {
        switch self {
        case .previous: "backward.end.fill"
        case .toggle: playing ? "pause.fill" : "play.fill"
        case .next: "forward.end.fill"
        }
    }

    func perform() {
        guard Music.shared.hasTrack else { return }
        Music.shared.command(rawValue)
    }
}

/// Keep the button and its hit area still while the two glyphs trade places.
/// The short, interruptible transition also handles a rapid pause followed by play.
struct MediaControlIcon: View {
    let control: MusicTileControl
    let playing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if control == .toggle {
            ZStack {
                Image(systemName: "play.fill")
                    .scaleEffect(playing ? 0.65 : 1).opacity(playing ? 0 : 1)
                Image(systemName: "pause.fill")
                    .scaleEffect(playing ? 1 : 0.65).opacity(playing ? 1 : 0)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: playing)
            .accessibilityElement(children: .ignore)
        } else {
            Image(systemName: control.symbol(playing: playing))
        }
    }
}

/// DockContainer receives mouse events for the entire dock. Draw and hit-test the
/// same rectangles in a 48 pt content area centered in the scaled widget.
struct MusicTileLayout {
    let width: CGFloat
    let controls: [MusicTileControl]
    private let row: CGRect

    init(span: Int, hasTrack: Bool, hovered: Bool) {
        width = WidgetKind.width(span)
        switch span {
        case 2 where hasTrack:
            controls = [.toggle, .next]
            row = CGRect(x: 50, y: 8, width: 60, height: 32)
        case 3 where hasTrack && hovered:
            controls = MusicTileControl.allCases
            row = CGRect(x: 53, y: 21, width: 114, height: 26)
        case 4 where hasTrack:
            controls = MusicTileControl.allCases
            row = CGRect(x: 140, y: 8, width: 90, height: 32)
        default:
            controls = []
            row = .zero
        }
    }

    func frame(at index: Int) -> CGRect {
        guard controls.indices.contains(index) else { return .zero }
        let w = row.width / CGFloat(controls.count)
        return CGRect(x: row.minX + CGFloat(index) * w, y: row.minY, width: w, height: row.height)
    }

    /// Convert bottom-up AppKit coordinates. The center excludes the slot's outer padding.
    func control(at point: CGPoint, center: CGPoint, scale: CGFloat) -> MusicTileControl? {
        guard scale > 0 else { return nil }
        let local = CGPoint(x: width / 2 + (point.x - center.x) / scale, y: 24 + (center.y - point.y) / scale)
        return controls.indices.first { frame(at: $0).contains(local) }.map { controls[$0] }
    }
}

extension WidgetTile {
    var musicTile: some View {
        let m = Music.shared
        let playing = m.buttonPlaying
        let n = span == 0 ? WidgetKind.music.natural : span
        let layout = MusicTileLayout(span: n, hasTrack: m.hasTrack, hovered: hovered)
        let open = hovered && (musicControl == nil || !m.hasTrack)
        return ZStack(alignment: .topLeading) {
            ArtView(size: (n == 1 ? 42 : 40) * k, radius: (theme.tileRadius - 6) * k)
                .overlay(alignment: .bottomTrailing) {
                    if open || (m.hasTrack && playing && layout.controls.isEmpty) {
                        Image(systemName: open ? "chevron.up" : "waveform")
                            .font(f(9, .bold)).foregroundStyle(.white)
                            .frame(width: 16 * k, height: 16 * k).background(.black.opacity(0.74), in: Circle())
                            .offset(x: k, y: k)
                    }
                }
                .position(x: (n == 1 ? 27 : 26) * k, y: 24 * k)
            if n >= 3 || (n == 2 && !m.hasTrack) {
                let expanded = n == 3 && !layout.controls.isEmpty
                let width = (n == 4 && m.hasTrack ? 81 : layout.width - 60) * k
                VStack(alignment: .leading, spacing: 1 * k) {
                    Text(m.hasTrack ? m.title : WidgetKind.music.title)
                        .font(f(12.5, .semibold))
                    if !expanded {
                        Text(m.hasTrack ? m.subtitle : tr("Chưa phát", "Not Playing"))
                            .font(f(11)).foregroundStyle(look.sub)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.85)
                .frame(width: width, alignment: .leading)
                .position(x: 53 * k + width / 2, y: (expanded ? 11.5 : 24) * k)
            }
            ForEach(layout.controls.indices, id: \.self) { index in
                let control = layout.controls[index], box = layout.frame(at: index)
                let active = musicControl == control
                MediaControlIcon(control: control, playing: playing)
                    .font(f(control == .toggle ? 14 : 12, .semibold))
                    .frame(width: (box.width - 2) * k, height: (box.height - 2) * k)
                    .background(look.ink.opacity(active ? 0.24 : control == .toggle ? 0.11 : 0), in: Capsule())
                    .position(x: box.midX * k, y: box.midY * k)
                    .accessibilityLabel(control.title(playing: playing, system: m.usesMediaKeys))
            }
        }
        .frame(width: layout.width * k, height: 48 * k)
    }
}
