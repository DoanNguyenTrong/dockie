import SwiftUI

// Lửa, nước và khói: cụm có vân tính sẵn thành ảnh, rồi thả thành dòng hạt.

/// Ảnh cụm khói, cụm lửa. Mỗi loại vài kiểu, tính một lần lúc dùng tới.
enum Puff: Int {
    case ember, ash, cloud, core, flame, dying, mist
    static let kinds = 6
    private static var cache: [Int: Image] = [:], asked = false
    private static let export = CommandLine.arguments.contains { $0.hasPrefix("--") }
    /// Chưa có ảnh thì tính ở luồng phụ, trong lúc đó bỏ qua để khỏi khựng hình. Xuất ảnh thì tính ngay.
    func image(_ n: Int) -> Image? {
        let id = rawValue * 10 + n % Self.kinds
        if let i = Self.cache[id] { return i }
        if Self.export { let i = Image(decorative: make(n % Self.kinds), scale: 1); Self.cache[id] = i; return i }
        Self.warm(); return nil
    }
    static func warm() {
        guard !asked else { return }; asked = true
        DispatchQueue.global(qos: .utility).async {
            let all = [Puff.ember, .ash, .cloud, .core, .flame, .dying, .mist].flatMap { p in (0..<kinds).map { (p.rawValue * 10 + $0, p.make($0)) } }
            DispatchQueue.main.async { for (id, i) in all { cache[id] = Image(decorative: i, scale: 1) } }
        }
    }
    private static func value(_ x: Double, _ y: Double, _ s: Int) -> Double {
        let i = Int(x.rounded(.down)), j = Int(y.rounded(.down)), u = x - Double(i), v = y - Double(j), a = u * u * (3 - 2 * u), b = v * v * (3 - 2 * v)
        func q(_ p: Int, _ r: Int) -> Double { Dockie.hash(p &* 57 &+ r, s) }
        return (q(i, j) * (1 - a) + q(i + 1, j) * a) * (1 - b) + (q(i, j + 1) * (1 - a) + q(i + 1, j + 1) * a) * b
    }
    /// Vân nhiều tầng.
    private static func grain(_ x: Double, _ y: Double, _ s: Int) -> Double { var o = 0.0, a = 0.5, f = 1.0; for n in 0..<4 { o += a * value(x * f, y * f, s + n); a *= 0.5; f *= 2.05 }; return o / 0.9375 }
    private static func mix(_ stops: [(Double, UInt32)], _ v: Double) -> (Double, Double, Double) {
        func rgb(_ c: UInt32) -> (Double, Double, Double) { (Double(c >> 16 & 255), Double(c >> 8 & 255), Double(c & 255)) }
        guard let j = stops.firstIndex(where: { $0.0 >= v }) else { return rgb(stops.last!.1) }; if j == 0 { return rgb(stops[0].1) }
        let p = stops[j - 1], q = stops[j], u = (v - p.0) / (q.0 - p.0), a = rgb(p.1), b = rgb(q.1); return (a.0 + (b.0 - a.0) * u, a.1 + (b.1 - a.1) * u, a.2 + (b.2 - a.2) * u)
    }
    private func make(_ n: Int) -> CGImage {
        let N = 88, seed = rawValue * 100 + n * 7, fire = self == .core || self == .flame || self == .dying, c = CGContext(data: nil, width: N, height: N, bitsPerComponent: 8, bytesPerRow: N * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let d = c.data!.assumingMemoryBound(to: UInt8.self); var H = [Double](repeating: 0, count: N * N), D = H
        // Khói là nhiều khối tròn nhỏ chồng lên nhau, nhìn cuộn như súp lơ.
        let balls: [(Double, Double, Double)] = [(0, 0, 0.6)] + (0..<20).map { j in let a = Double(j) * 2.4 + Dockie.hash(j, seed), q = 0.2 + 0.44 * Dockie.hash(j, seed + 1).squareRoot(); return (cos(a) * q, sin(a) * q, 0.18 + 0.17 * Dockie.hash(j, seed + 2)) }
        for y in 0..<N { for x in 0..<N { let X = Double(x) / Double(N) * 2 - 1, Y = Double(y) / Double(N) * 2 - 1, r = (X * X + Y * Y).squareRoot(); guard r < 1 else { continue }
            let e = min(1, (1 - r) * 5), v = Self.grain(X * 1.7 + 9, Y * 1.7 + 9, seed); if fire { D[y * N + x] = max(0, 1 - r * 1.12 + (v - 0.5) * 1.5) * e; continue }
            let A = X + (v - 0.5) * 0.34, B = Y + (Self.grain(X * 1.7 + 30, Y * 1.7 + 4, seed + 9) - 0.5) * 0.34; var top = 0.0, cover = 0.0
            for (n, b) in balls.enumerated() { let dx = A - b.0, dy = B - b.1, q = b.2 * b.2 - dx * dx - dy * dy; guard q > 0 else { continue }; let z = q.squareRoot() + (n == 0 ? 0 : 0.34 * (1 - (b.0 * b.0 + b.1 * b.1))), m = max(0, 0.09 - abs(z - top)) / 0.09; top = max(top, z) + m * m * 0.0225; cover = max(cover, q / (b.2 * b.2)) }
            D[y * N + x] = self == .mist ? cover * (1 - r * r) * (0.45 + v) : cover * e; H[y * N + x] = top } }
        let tone: [(Double, UInt32)] = switch self {
        case .ember: [(0, 0x4A2430), (0.4, 0x9A3C2A), (0.7, 0xF0803A), (1, 0xFFD28A)]
        case .ash: [(0, 0x33283A), (0.45, 0x65525F), (0.75, 0xA58C8A), (1, 0xE6C9B4)]
        case .cloud: [(0, 0x75646E), (0.45, 0xA8949A), (0.75, 0xDCC8C0), (1, 0xFFF0E0)]
        case .core: [(0, 0xFF8A1E), (0.3, 0xFFC03C), (0.6, 0xFFEFA6), (1, 0xFFFFF4)]
        case .flame: [(0, 0xD8340C), (0.3, 0xFF6A12), (0.65, 0xFFA92C), (1, 0xFFE27A)]
        case .dying: [(0, 0x7A1408), (0.35, 0xC42C0C), (0.75, 0xF2641A), (1, 0xFFA63A)]
        case .mist: [(0, 0x9CC4EA), (0.5, 0xD6EAFA), (1, 0xFFFFFF)] }
        for y in 1..<N - 1 { for x in 1..<N - 1 { let i = y * N + x, q = D[i]; guard q > 0 else { continue }
            let s = fire ? 0.16 : self == .mist ? 1.0 : 0.62, m = min(1, q / s), a = m * m * (3 - 2 * m)
            // Khói sáng ở phía trên bên trái như có nắng; lửa sáng ở chỗ dày.
            let G = Double(N) / 4 * (self == .mist ? 0.45 : 0.8), nx = (H[i - 1] - H[i + 1]) * G, ny = (H[i - N] - H[i + N]) * G, L = (nx * -0.5 + ny * -0.72 + 0.62) / (nx * nx + ny * ny + 1).squareRoot()
            let p = Self.mix(tone, fire ? min(1, q * 1.25) : min(1, max(0, 0.36 + 0.62 * L))), o = d + i * 4
            o[0] = UInt8(p.0 * a); o[1] = UInt8(p.1 * a); o[2] = UInt8(p.2 * a); o[3] = UInt8(255 * a) } }
        return c.makeImage()!
    }
}

/// Cầu Rồng phun gì, lúc nào. Chia thời gian thành từng lượt, mỗi lượt bốc thăm lửa, nước hay nghỉ, bắt đầu lúc nào và dài bao lâu.
struct Breath {
    enum Kind { case fire, water }
    var kind: Kind, f: Double, dur: Double       // f: đã phun được mấy giây
    static let turn = 22.0, tail = 2.6
    static let forced = ProcessInfo.processInfo.environment["BEN_DRAGON"]
    /// Mỗi lần mở app một bộ thăm khác; khi xuất ảnh thì cố định để ra đúng hình.
    static let luck = CommandLine.arguments.contains { $0.hasPrefix("--") } || ProcessInfo.processInfo.environment["BEN_T"] != nil ? 7 : Int.random(in: 1...999_999)
    static func at(_ t: Double, luck: Int = luck) -> Breath? {
        if let k = forced { return .init(kind: k == "water" ? .water : .fire, f: t.truncatingRemainder(dividingBy: 10), dur: 6.5) }
        let n = Int((t / turn).rounded(.down)), r = hash(n, luck); guard r < 0.84 else { return nil }
        let f = t - Double(n) * turn - 1 - 8 * hash(n, luck + 1), dur = 5 + 4 * hash(n, luck + 2)
        return f >= 0 && f < dur + tail ? .init(kind: r < 0.42 ? .fire : .water, f: f, dur: dur) : nil
    }
    /// Sức phun lúc giây thứ `e`: bùng lên, phập phồng từng hơi rồi tắt.
    func force(_ e: Double) -> Double { e < 0 || e > dur ? 0 : min(1, 0.25 + e * 1.7) * min(1, (dur - e) * 1.1 + 0.12) * (kind == .fire ? 0.78 + 0.22 * sin(e * 4.4) * sin(e * 1.9 + 1) : 0.92 + 0.08 * sin(e * 5)) }
}

extension Pen {
    /// Thả hạt đều đặn, hạt già trước. `u` đi từ 0 lúc sinh tới 1 lúc tan.
    func stream(_ rate: Double, _ life: Double, _ f: (_ id: Int, _ u: Double, _ born: Double) -> Void) {
        let last = Int((t * rate).rounded(.down)); for m in (last - Int(rate * life))...last { let b = Double(m) / rate, u = (t - b) / life; if u >= 0, u < 1 { f(m, u, b) } }
    }
    func puff(_ p: Puff, _ n: Int, _ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ rot: Double, _ a: Double, _ gg: GraphicsContext? = nil) {
        guard a > 0.01, let i = p.image(n) else { return }
        (gg ?? g).scoped { l in l.opacity = min(1, a); l.translateBy(x: x, y: y); l.rotate(by: .radians(rot)); l.draw(i, in: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)) }
    }

    /// Rồng phun lửa sang trái từ miệng (mx, my). `z` là cỡ cầu.
    func dragonFire(_ b: Breath, _ mx: Double, _ my: Double, _ z: Double) {
        let start = t - b.f, now = b.force(b.f), flick = 0.86 + 0.14 * sin(t * 21) * sin(t * 13.7)
        func way(_ u: Double, _ m: Int, _ e: Double) -> P {
            let s = (1 - exp(-2.4 * u)) / 0.909, R = (84 + 22 * hash(m, 1)) * (0.45 + 0.55 * e)
            return pt(mx - R * s * z, my + ((hash(m, 2) - 0.5) * 24 * pow(s, 1.3) - 17 * pow(u, 2.1) + 2.6 * u * sin(t * 6 + Double(m) * 1.7)) * z)
        }
        // Ánh lửa hắt lên trời, mặt cầu và mặt sông
        g.scoped { l in l.translateBy(x: mx - 44 * z, y: my); l.scaleBy(x: 1, y: 0.5); glow(0, 0, 84 * z, 0xFF6A1A, 0.42 * now * flick, l) }
        inside { i in var l = i; l.translateBy(x: mx - 46 * z, y: top); l.scaleBy(x: 1, y: 0.34); glow(0, 0, 92 * z, 0xFF8A2A, 0.55 * now * flick, l) }
        // Khói mỏng bốc lên sau ngọn lửa
        stream(7, 2.3) { m, u, born in let e = b.force(born - start - 0.45); guard e > 0 else { return }
            let r = (5 + 13 * u) * z; puff(.ash, m, mx - (48 + 34 * hash(m, 4) + 16 * u) * z, my - (6 + 30 * u) * z, r * 1.2, r, hash(m, 5) - 0.5, 0.34 * e * min(1, u * 5) * (1 - u)) }
        // Thân lửa: xa thì đỏ và rách, gần miệng thì vàng trắng
        stream(58, 0.95) { m, u, born in let e = b.force(born - start); guard e > 0 else { return }
            let p = way(u, m, e), q = way(max(0, u - 0.05), m, e), r = (2.6 + 12.5 * pow(u, 0.75)) * z * (0.72 + 0.56 * hash(m, 3)) * (0.6 + 0.4 * e), dir = atan2(p.y - q.y, p.x - q.x) + (hash(m, 6) - 0.5) * 1.1 * u, a = min(1, u * 14) * pow(1 - u, 0.65)
            let hot = max(0, 1 - u / 0.42), cold = max(0, (u - 0.36) / 0.5)
            g.scoped { l in if u < 0.5 { l.blendMode = .plusLighter }
                puff(.dying, m, p.x, p.y, r * 1.45, r, dir, a * min(1, cold), l); puff(.flame, m + 1, p.x, p.y, r * 1.6, r * 0.94, dir, a * (1 - min(1, cold)) * 0.85, l); puff(.core, m + 2, p.x, p.y, r * 1.5, r * 0.62, dir, a * hot * 0.8, l) } }
        // Hơi lửa ở miệng và tàn lửa bay
        g.scoped { l in l.blendMode = .plusLighter; l.translateBy(x: mx - 7 * z, y: my); l.scaleBy(x: 1.9, y: 1); glow(0, 0, 9 * z, 0xFFF0B0, 0.85 * now * flick, l) }
        stream(16, 1.5) { m, u, born in let e = b.force(born - start); guard e > 0 else { return }
            let s = 1 - exp(-2.2 * u), X = mx - (30 + 92 * hash(m, 7)) * s * z, Y = my + ((hash(m, 8) - 0.5) * 34 * s - 26 * u * u + 3 * sin(t * 5 + Double(m))) * z, r = (0.5 + 0.7 * hash(m, 9)) * z * (1 - 0.6 * u)
            g.fill(oval(X, Y, r, r), with: c(u < 0.4 ? 0xFFE79A : 0xFF8A34, (1 - u) * e)) }
    }

    /// Rồng phun nước: tia trắng vòng xuống mặt sông, bụi nước bay theo.
    func dragonWater(_ b: Breath, _ mx: Double, _ my: Double, _ z: Double) {
        let start = t - b.f, now = b.force(b.f), sea = top + 5 * z, fall = sea - my
        func way(_ u: Double, _ m: Int, _ e: Double) -> P {
            let s = (1 - exp(-1.2 * u)) / 0.699, R = (74 + 30 * hash(m, 1)) * (0.4 + 0.6 * e) * z, a = (56 + 26 * (hash(m, 2) - 0.5)) * z * (0.5 + 0.5 * e)
            return pt(mx - R * s, my - a * u + (fall + a) * u * u)
        }
        g.scoped { l in l.translateBy(x: mx - 34 * z, y: my + 4 * z); l.scaleBy(x: 1, y: 0.5); glow(0, 0, 70 * z, 0x6FC8FF, 0.3 * now, l) }
        // Bụi nước
        stream(26, 1.15) { m, u, born in let e = b.force(born - start); guard e > 0 else { return }
            let p = way(u, m, e), r = (1.8 + 10.5 * pow(u, 0.85)) * z * (0.75 + 0.5 * hash(m, 3)); puff(.mist, m, p.x, p.y - 3 * u * z, r * 1.35, r, hash(m, 4) * 6, 0.62 * min(1, u * 12) * pow(1 - u, 0.6)) }
        // Tia nước
        var thick = Path(), thin = Path(), drops = Path()
        stream(120, 0.95) { m, u, born in let e = b.force(born - start); guard e > 0 else { return }
            let p = way(u, m, e), q = way(max(0, u - 0.03 - 0.035 * hash(m, 5)), m, e)
            if hash(m, 6) < 0.35, u > 0.25 { let r = (0.45 + 0.6 * hash(m, 7)) * z; drops.addEllipse(in: CGRect(x: p.x - r + (hash(m, 8) - 0.5) * 7 * u * z, y: p.y - r, width: r * 2, height: r * 2.4)) }
            else if u < 0.45 { thick.move(to: q); thick.addLine(to: p) } else { thin.move(to: q); thin.addLine(to: p) } }
        g.stroke(thick, with: c(0xF4FBFF, 0.72), style: StrokeStyle(lineWidth: 1.15 * z, lineCap: .round)); g.stroke(thin, with: c(0xCFE9FF, 0.62), style: StrokeStyle(lineWidth: 0.75 * z, lineCap: .round)); g.fill(drops, with: c(0xE8F6FF, 0.85))
        // Nước chạm sông: vòng sóng loang và hạt bắn lên
        var spray = Path()
        inside { l in stream(11, 1.0) { m, u, born in let e = b.force(born - start - 0.95); guard e > 0 else { return }
            let x = mx - (50 + 50 * hash(m, 1)) * z, y = top + (2 + 11 * hash(m, 2)) * z, r = (2 + 13 * u) * z; l.stroke(oval(x, y, r, r * 0.28), with: c(0xDDF1FF, 0.7 * (1 - u)), lineWidth: 0.8) } }
        stream(46, 0.42) { m, u, born in guard b.force(born - start - 0.95) > 0 else { return }
            let x = mx - (48 + 54 * hash(m, 1)) * z + (hash(m, 2) - 0.5) * 12 * u * z, y = top + 2 * z - (5 + 7 * hash(m, 3)) * 4 * u * (1 - u) * z, r = (0.4 + 0.5 * hash(m, 4)) * z; spray.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
        g.fill(spray, with: c(0xF0FAFF, 0.8))
        stream(7, 1.7) { m, u, born in guard b.force(born - start - 0.9) > 0 else { return }; let r = (5 + 9 * u) * z; puff(.mist, m, mx - (52 + 46 * hash(m, 1) + 10 * u) * z, top - (1 + 7 * u) * z, r * 1.7, r * 0.7, 0, 0.36 * min(1, u * 5) * (1 - u)) }
    }

    /// Cột khói núi lửa: phụt lên từ miệng, cuộn nở ra rồi ngả theo gió.
    func plume(_ x: Double, _ y: Double, _ z: Double) {
        stream(5, 8.5) { m, u, born in
            let gust = 0.8 + 0.3 * sin(born * 0.55) + 0.14 * sin(born * 1.7), a1 = hash(m, 1) - 0.5, up = 1 - exp(-3.4 * u), wind = 122 * pow(u, 2) * (0.85 + 0.3 * hash(m, 2))
            let r = (6 + 14 * pow(u, 0.75)) * gust * (0.82 + 0.36 * hash(m, 3)) * k * z, X = x + (wind + a1 * 15 * up + 1.6 * sin(t * 0.5 + Double(m))) * k * z, Y = max(y - (20 * up + 4 * (hash(m, 4) - 0.5) * up) * k * z, r * 0.94 + 0.5)      // cụm lớn hạ thấp xuống để không bị xén ở mép trên
            let fade = min(1, u * 16) * pow(1 - u, 0.8), old = min(1, u / 0.6), hot = max(0, 1 - u / 0.13), rot = a1 * 0.7 + (a1 > 0 ? 0.55 : -0.55) * u
            puff(.ash, m, X, Y, r * 1.12, r, rot, fade * (1 - old * 0.75)); puff(.cloud, m, X, Y, r * 1.12, r, rot, fade * old * 0.8); puff(.ember, m, X, Y, r * 1.12, r, rot, fade * hot * 0.9) }
    }
}
