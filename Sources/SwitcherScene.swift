import SwiftUI

/// The switcher owns its clock so it keeps moving with the dock hidden or disabled.
/// Keep the expensive static textures and the application row outside the animation timeline.
struct SwitcherScene: View {
    let theme: Theme
    let size: CGSize
    let focus: CGFloat
    let count: Int
    var time: Double? = nil
    var showBoat = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var started = Date()

    private var shape: DockShape { DockShape(radius: theme.radius, pixel: theme.pixel) }

    var body: some View {
        ZStack(alignment: .bottom) {
            backgroundLayer
            if Scene.moves(theme.id), size.width >= 96 {
                if let time {
                    foreground(at: time)
                } else if theme.live && !reduceMotion {
                    TimelineView(.animation(minimumInterval: 1.0 / 60)) { tick in
                        foreground(at: max(0, tick.date.timeIntervalSince(started)))
                    }
                } else {
                    foreground(at: 0)
                }
            }
        }
        .frame(width: size.width, height: size.height + Scene.head, alignment: .bottom)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var backgroundLayer: some View {
        switch theme.id {
        case .kinh, .kinhtrong, .suong:
            // An opaque frosted surface keeps the system icons from showing through.
            let light = theme.id == .suong || (theme.id == .kinh && scheme == .light)
            let colors: [UInt32] = light ? [0xF7FAFB, 0xDCE7EB, 0xEAF0F6] :
                (theme.id == .kinhtrong ? [0x4B5A6A, 0x233044, 0x334257] : [0x4A4C52, 0x2C2D34, 0x373942])
            shape.fill(LinearGradient(colors: colors.map { Color(hex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.8), .white.opacity(0.18)],
                                                          startPoint: .top, endPoint: .bottom), lineWidth: 1.2))
                .frame(width: size.width, height: size.height)
        case .ben:
            // Fill the valleys between waves at the top edge.
            shape.fill(River.colors(River.hour).top).frame(width: size.width, height: size.height)
            Shore(w: size.width, k: 1, hour: River.hour).equatable()
                .frame(width: size.width, height: Scene.head + 3).offset(y: 3 - size.height)
        default:
            Scene(theme: theme, w: size.width, h: size.height, k: 1, still: true)
        }
    }

    @ViewBuilder private func foreground(at elapsed: Double) -> some View {
        if theme.id == .ben {
            SwitcherRiver(size: size, radius: theme.radius, focus: focus, elapsed: elapsed, showBoat: showBoat)
        } else {
            // Start midway through a train crossing, then skip the dock's long idle interval.
            let t = theme.id == .tau ? 46 + (8 + elapsed).truncatingRemainder(dividingBy: 20) : 60 + elapsed
            let reactive = theme.reactive || theme.id == .beca
            SwitcherArtwork(theme: theme, focus: reactive ? focus : 0.5, time: t, count: count)
                .animation(reactive && !reduceMotion && time == nil ? .easeOut(duration: 0.18) : nil, value: focus)
        }
    }
}

private struct SwitcherArtwork: View, Animatable {
    let theme: Theme
    var focus: CGFloat
    let time: Double
    let count: Int

    var animatableData: CGFloat {
        get { focus }
        set { focus = newValue }
    }

    var body: some View {
        let playing = theme.id == .dan && Music.shared.playing
        Canvas { context, size in
            let w = Double(size.width), h = Double(size.height) - Scene.head
            let shape = DockShape(radius: theme.radius, pixel: theme.pixel)
            let groups = theme.id == .khay ? [10.0...(w - 10)] : []
            Pen(g: context, w: w, h: h, k: 1, t: time, cursor: Double(focus) * w, pull: 1,
                playing: playing, cars: min(count, Int(w / 100)), groups: groups, shape: shape).draw(theme)
        }
    }
}

private struct SwitcherRiver: View {
    let size: CGSize
    let radius: Double
    let focus: CGFloat
    let elapsed: Double
    let showBoat: Bool
    @State private var water = Water()

    var body: some View {
        let hour = River.hour
        let width = Double(size.width)
        water.step(max(0, elapsed - water.time))
        return ZStack(alignment: .bottom) {
            RiverSurface(water: water, frame: Int(elapsed * 60), hour: hour, radius: radius)
                .frame(width: size.width, height: size.height + 10)
            if showBoat {
                let timer = Focus.shared
                let u = 0.03 + 0.94 * (timer.active ? timer.progress : hour / 24)
                let slope = (water.height(u + 0.012, width) - water.height(u - 0.012, width)) / (0.024 * width)
                Boat(lantern: River.isNight(hour)).frame(width: 46, height: 46)
                    .rotationEffect(.radians(-atan(slope) * 1.6 + 0.03 * sin(elapsed * 0.9)), anchor: .bottom)
                    .position(x: u * width, y: Scene.head - water.height(u, width) - 18.5)
            }
        }
        .frame(width: size.width, height: size.height + Scene.head, alignment: .bottom)
        .onChange(of: focus) { _, x in water.poke(x, 1.3, width: 5) }
    }
}
