import AppKit
import SwiftUI

// Fixed samples keep the two previews comparable, even when no apps are running.
private enum PreviewApps {
    static let paths = ["finder", "Safari", "Preview", "MobileSMS", "systempreferences"].compactMap {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple." + $0)?.path
    }
    static let fullSize = SwitcherLayout(count: paths.count, appearance: .init(), maxWidth: .greatestFiniteMagnitude).size

    static func entries(in layout: SwitcherLayout) -> [SwitcherEntry] {
        paths.enumerated().map { i, path in
            SwitcherEntry(name: Apps.shared.name(path), icon: Apps.shared.icon(path), badge: i == 3 ? "3" : nil,
                          frame: layout.frame(at: i))
        }
    }
}

struct AppearancePreview: View {
    let isSwitcher: Bool

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xA8C8D8), Color(hex: 0x7898B1), Color(hex: 0x506782)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            if isSwitcher {
                SwitcherPreview(settings: Store.shared.config.switcher)
            } else {
                DockPreview()
            }
        }
        .frame(height: 162)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct SwitcherPreview: View {
    let settings: SwitcherAppearance
    var thumbnail = false
    @State private var hovered: Int?

    var body: some View {
        let layout = SwitcherLayout(count: PreviewApps.paths.count, appearance: settings, maxWidth: .greatestFiniteMagnitude)
        let entries = PreviewApps.entries(in: layout)
        GeometryReader { proxy in
            // Fit the largest possible switcher once, so smaller slider values look smaller.
            let maximum = PreviewApps.fullSize
            let scale = min((proxy.size.width - 20) / (maximum.width + 8),
                            (proxy.size.height - 6) / (maximum.height + Scene.head + 8))
            if !entries.isEmpty, scale > 0 {
                AppSwitcherView(size: layout.size, theme: Theme.all[settings.theme]!,
                                entries: entries, selected: hovered ?? entries.count / 2,
                                time: thumbnail ? 0 : nil, appearance: settings)
                    .overlay {
                        if !thumbnail {
                            // Transform the hover surface with the art so points stay in body coordinates.
                            Color.clear.frame(width: layout.size.width, height: layout.size.height)
                                .contentShape(Rectangle())
                                .onContinuousHover { phase in
                                    switch phase {
                                    case .active(let point): hovered = layout.index(at: point)
                                    case .ended: hovered = nil
                                    }
                                }
                                .padding(.top, Scene.head)
                        }
                    }
                    .scaleEffect(scale)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2 - 9)
            }
        }
    }
}

private struct DockPreview: View {
    @State private var hovered: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let config = Store.shared.config
        let theme = Theme.all[config.theme]!
        let side = config.iconSize
        let scale = config.magnifyOn ? config.magnify : 1
        let paths = PreviewApps.paths
        let height = side + 22
        let width = (side + 9) * Double(paths.count) + 24 + side * (scale - 1)
        let fit = min(1, 140 / (side * scale + 24))
        ZStack(alignment: .bottom) {
            if theme.id == .ben {
                SwitcherScene(theme: theme, size: CGSize(width: width, height: height), focus: 0.5,
                              count: paths.count, time: 0, showBoat: config.showBoat)
            } else {
                DockStrip(id: theme.id, W: width, H: height, k: 1)
            }
            HStack(alignment: .bottom, spacing: 9) {
                ForEach(paths.indices, id: \.self) { i in
                    let icon = Apps.shared.icon(paths[i])
                    let active = (hovered ?? paths.count / 2) == i
                    Image(nsImage: theme.pixel ? Apps.shared.pixelated(icon) : icon)
                        .resizable().interpolation(theme.pixel ? .none : .high)
                        .saturation(theme.icon == .mono ? 0 : 1)
                        .frame(width: side, height: side)
                        .scaleEffect(active ? scale : 1, anchor: .bottom)
                        .overlay(alignment: .top) {
                            if config.showLabels, hovered == i {
                                Text(Apps.shared.name(paths[i])).font(.caption.bold()).foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4).background(.black.opacity(0.65), in: Capsule())
                                    .fixedSize().offset(y: -24 - side * (scale - 1))
                            }
                        }
                        .frame(width: active ? side * scale : side)
                }
            }
            .padding(.bottom, 11)
            .frame(width: width, height: height, alignment: .bottom)
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let point):
                    let index = Int(point.x * Double(paths.count) / width)
                    hovered = paths.indices.contains(index) ? index : nil
                case .ended: hovered = nil
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: hovered)
        }
        .frame(height: height, alignment: .bottom)
        .scaleEffect(fit, anchor: .bottom)
        .offset(y: 19)
    }
}
