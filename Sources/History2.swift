import AppKit
import SwiftUI

extension Art {
    // MARK: Lạc Long Quân, Âu Cơ

    static let eggFrame = CGRect(x: -30, y: -34, width: 60, height: 36)
    /// Bọc trăm trứng trên bệ đá.
    static func eggs(_ i: Ink) {
        i.v("M-28 1 C-26 -6 -20 -7 -15 -8 L15 -8 C20 -7 26 -6 28 1 Z", [0x9AA89A, 0x55685E]); for j in 0..<12 { bush(i, -26 + 52 * hash(j, 3), 0.6 - 4 * hash(j, 4), 1.6, 70 + j, [0x3E7A4A, 0x5E9A56, 0x9AC878]) }
        i.v("M-17 -8 C-22 -15 -19 -27 -8 -31 C-3 -33 4 -33 9 -31 C19 -27 22 -15 17 -8 Z", [0xFFF1D0, 0xF6BE8A]); var n = 0
        for (q, m) in [(0, 7), (1, 6), (2, 6), (3, 5), (4, 3)] { for j in 0..<m { let x = (Double(j) - Double(m - 1) / 2) * 4.7, y = -10.4 - Double(q) * 4.5; i.at(x, y, 1, rot: (hash(n, 5) - 0.5) * 0.7) { i.v(oval(0, 0, 2.5, 3.1), [0xFFFDF4, 0xF2CE9E]); i.f(oval(-0.8, -1.1, 0.7, 0.9), 0xFFFFFF, 0.9); i.s(oval(0, 0, 2.5, 3.1), 0xC08A5A, 0.25, 0.7) }; n += 1 } }
        i.s("M-17 -8 C-22 -15 -19 -27 -8 -31 C-3 -33 4 -33 9 -31 C19 -27 22 -15 17 -8", 0xFFFFFF, 0.7, 0.75); for (a, d) in [(-19.0, -1.0), (19, 1)] { i.v("M\(a) -7 C\(a - d * 1) -12 \(a + d * 6) -13 \(a + d * 7) -17 C\(a + d * 9) -11 \(a + d * 5) -7 \(a) -7 Z", [0xFFB6C8, 0xE8809A]) }
    }
    static let auFrame = CGRect(x: -22, y: -42, width: 40, height: 44)
    /// Âu Cơ: áo tiên trắng hồng, dải lụa bay, mũ lông chim.
    static func auCo(_ i: Ink) {
        i.s("M-1 -24 C-10 -30 -16 -26 -20 -32 M-1 -20 C-12 -20 -14 -12 -21 -14", 0xFFD0DC, 2.4, 0.9); i.s("M-1 -24 C-10 -30 -16 -26 -20 -32", 0xFFFFFF, 0.6, 0.9)
        i.v("M-3.4 -21 C-4 -13 -8 -5 -11 0.6 C-4 2 5 2 8 0.6 C5 -6 4 -13 3.4 -21 Z", [0xFFFDF8, 0xFFC4D2]); for x in [-6.0, -2.6, 1, 4] { i.s("M\(x * 0.3) -18 C\(x * 0.5) -10 \(x * 0.9) -5 \(x) 0.4", 0xE89AB0, 0.35, 0.8) }; i.f(i.r(-3.3, -17, 6.6, 1.8), 0xE0A03A); i.f(ribbon([(pt(0.4, -21), 1.4), (pt(5, -18.6), 1.4), (pt(9, -21.4), 1)]), 0xFFE4EA); i.f(oval(9.6, -21.8, 0.9, 0.8), 0xF2C8A8)
        i.f("M-2.6 -29 C-6 -24 -5 -16 -3.4 -14 C-1.8 -18 -1 -22 0 -25 Z", 0x1E1512); i.f(i.r(-0.8, -23.6, 1.7, 2.6), 0xF2C8A8); i.f(oval(0.3, -26, 2.4, 2.8), 0xF6D2B4); i.f("M-2.6 -25 C-3.4 -30.6 3 -30.6 2.7 -27 C1 -27.8 -0.6 -27 -1.4 -24.6 Z", 0x1E1512); i.f(oval(1.6, -26, 0.3, 0.4), 0x231711); i.f(oval(1.4, -24.8, 0.6, 0.35), 0xF08A9A, 0.7); i.at(0.2, -27, 0.86) { i.hat(.feather, 0, 0) }
    }
    static let longFrame = CGRect(x: -16, y: -46, width: 36, height: 48)
    /// Lạc Long Quân: áo choàng xanh biển, vảy vàng, cầm giáo.
    static func longQuan(_ i: Ink) {
        i.v("M-3 -23 C-8 -16 -12 -6 -14 0.6 L-1 0.6 L2 -22 Z", [0x2A8AA0, 0x0E3E5E]); i.s("M-3 -23 C-8 -16 -12 -6 -14 0.6", 0xF2C94C, 0.6); i.at(1, 0, 1.14) { troop(i, 0x1E6E86, 0xC98F68, .feather, .spear, step: 0.7, skin: 0xC98F68, belt: 0xF2C94C); for r in 0..<3 { for q in 0..<4 { i.s(Path { $0.addArc(center: pt(-1.7 + Double(q) * 1.2, -17 + Double(r) * 1.7), radius: 0.7, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false) }, 0xF6D97A, 0.3) } } }
    }
    static let lyHead = CGRect(x: -26, y: -26, width: 60, height: 42)
    /// Đầu rồng thời Lý: mào lửa vươn cao, bờm bay sau gáy. Quay phải, gốc ở gáy.
    static func dragonLy(_ i: Ink, _ cs: [UInt32], _ fin: [UInt32], _ line: UInt32) {
        for q in ["M4 -5 C-6 -10 -14 -9 -23 -17 C-19 -6 -9 0 1 1 Z", "M3 0 C-8 -2 -14 1 -24 -4 C-18 5 -8 7 2 5 Z", "M4 4 C-4 6 -10 10 -19 9 C-12 15 -2 13 6 8 Z"] { i.v(q, fin); i.s(q, line, 0.4, 0.8) }
        i.v("M2 2 C8 8 16 11 24 9.4 C27 8.6 28 6.8 26.6 5.6 C20 6.6 12 4 7 -1 Z", [cs[1], cs[2]]); i.s("M2 2 C8 8 16 11 24 9.4 C27 8.6 28 6.8 26.6 5.6", line, 0.5); i.f("M8 0 C13 4 20 6 26 5.4 L27 1 L12 -2 Z", 0xA8241E); i.v("M11 2 C16 3 22 3.6 29 1.6 C27 5 18 6 11 2 Z", [0xFF8A6A, 0xE0402E])
        let h = "M-3 5 C-7 -4 -2 -11 7 -10.6 C12 -10.4 15 -7 20 -6.6 C25 -6.6 29 -5.4 29.6 -2.4 C30 0 27 1.6 24 1.2 C17 1.6 11 0 6 4 Z"; i.v(h, cs); i.s(h, line, 0.5)
        i.v("M27 -5 C26 -10 31 -12 28 -18 C27 -20 29 -23 32 -24 C31 -19 34 -15 32 -9 C31 -6 30 -5 28 -4 Z", fin); i.s("M27 -5 C26 -10 31 -12 28 -18 C27 -20 29 -23 32 -24", line, 0.4); i.v("M3 -10 C0 -17 -7 -19 -13 -18 C-8 -16 -5 -13 -3 -7 Z", [0xFFF6D8, 0xC99A4A]); i.s("M3 -10 C0 -17 -7 -19 -13 -18 C-8 -16 -5 -13 -3 -7", line, 0.4)
        for x in [13.0, 17, 21, 25] { i.f(poly([(x, 0.8), (x + 1.8, 0.9), (x + 0.8, 4)]), 0xFFFDF0) }; i.f(poly([(24, 6), (25.8, 5.7), (25.2, 2.6)]), 0xFFFDF0); i.f(oval(26.4, -3.6, 0.9, 0.7), line)
        i.f(oval(10, -5.6, 2.6, 2.4), 0xFFFFFF); i.s(oval(10, -5.6, 2.6, 2.4), line, 0.4); i.f(oval(10.8, -5.4, 1.3, 1.4), 0x14100E); i.f(oval(10.3, -6, 0.5, 0.5), 0xFFFFFF); i.s("M6.6 -8.6 C9 -10.6 12 -10 14 -8", fin[0], 1.3); for q in ["M27 -1 C32 0 32 6 29 9", "M20 1 C22 8 18 12 15 14"] { i.s(q, line, 1.1, 0.8); i.s(q, fin[0], 0.7) }
        for j in 0..<4 { i.f(oval(0.6 + Double(j) * 1.4, -2 + Double(j % 2) * 2.4, 0.8, 0.7), 0xFFFFFF, 0.4) }
    }

    // MARK: Thánh Gióng

    static let giongFrame = CGRect(x: -40, y: -62, width: 76, height: 68)
    /// Thánh Gióng cưỡi ngựa sắt, vung cụm tre. Quay trái như bộ hình gốc.
    static func giong(_ i: Ink) {
        i.cast("horse", 46, foot: 1.2, tone: 0xB4C2D2); for (x, y) in [(-12.0, -31.0), (-8, -26), (6, -19), (12, -21)] { i.f(oval(x, y, 0.6, 0.6), 0xFFE9A8) }; i.f("M-6 -29 L10 -28 L12 -14 L8 -17 L4 -13.6 L0 -17 L-5 -14.6 L-7 -18 Z", 0xB3261E); i.s("M-6 -29 L10 -28 L12 -14 L8 -17 L4 -13.6 L0 -17 L-5 -14.6 L-7 -18 Z", 0xF2C94C, 0.7)
        i.at(3, -28, -1.34, 1.34) { seat(i, 0x7E8C9C, 0x5A6674, .tuft, skin: 0xE0A880); for r in 0..<4 { for q in 0..<4 { i.f(oval(-2 + Double(q) * 1.35 + (r % 2 == 0 ? 0 : 0.6), -7.4 + Double(r) * 1.6, 0.6, 0.5), 0xD6DEE8, 0.85) } }; i.f("M-3 -8 C-8 -6 -10 0 -12 3 C-7 3 -4 1 -2.6 -1 Z", 0xE0352B) }
        // Cụm tre nhổ bên đường
        i.at(-3, -34, 1, rot: -0.62) { for (d, H) in [(-1.6, 21.0), (0.4, 25), (2.2, 20)] { i.l(0, 6, d * 1.6, -H, 0xD9A92E, 1.5); i.l(-0.3, 6, d * 1.6 - 0.3, -H, 0xFFE68A, 0.45); for j in 0..<6 { let y = 3 - Double(j) * 4.4; i.l(d * 0.2 * Double(j) - 0.9, y, d * 0.2 * Double(j) + 0.9, y, 0x8A6418, 0.4) }; for j in 0..<9 { let y = -H + Double(j) * 2.2, s = j % 2 == 0 ? 1.0 : -1; i.f("M\(d * 1.5) \(y) Q\(d * 1.5 + s * 4) \(y - 3.4) \(d * 1.5 + s * 7.4) \(y - 0.6) Q\(d * 1.5 + s * 3.6) \(y + 0.8) \(d * 1.5) \(y) Z", [0x5E9A3A, 0x8ABF4A, 0x3E7A30][j % 3]) } } }
    }
    static let treFrame = CGRect(x: -26, y: -62, width: 52, height: 64)
    /// Bụi tre làng, hoặc tre đằng ngà thân vàng.
    static func tre(_ i: Ink, _ H: Double, _ s: Int, _ gold: Bool) {
        let lf: [UInt32] = gold ? [0xA8B83A, 0xD8CC4E, 0x7E9A32] : [0x2F7038, 0x4E9444, 0x86BE58]
        for j in 0..<8 { let u = (Double(j) - 3.5) / 3.5, h = H * (0.74 + 0.26 * hash(j, s)), b = u * 5, tx = u * 15 + 4 * (hash(j, s + 3) - 0.5); let p = Path { $0.move(to: pt(b, 1)); $0.addQuadCurve(to: pt(tx, -h), control: pt(b * 0.8, -h * 0.66)) }
            i.s(p, gold ? 0x9A6E1A : 0x3E6A2A, 1.7); i.s(p, gold ? 0xF2CC4A : 0x8ABF4E, 1.1); for q in 1..<8 { let v = Double(q) / 8, w = 1 - v, X = w * w * b + 2 * w * v * b * 0.8 + v * v * tx, Y = w * w + 2 * w * v * (-h * 0.66) - v * v * h; i.l(X - 0.8, Y, X + 0.8, Y, gold ? 0x7A5410 : 0x2F5420, 0.4)
                if q > 2 { for d in [-1.0, 1] { let L = 5 + 4 * hash(q + j * 9, s), a = d * (0.4 + 0.5 * hash(q, j + s)); i.at(X, Y, 1, rot: a) { i.f("M0 0 Q\(d * L * 0.5) -2.4 \(d * L) 0.8 Q\(d * L * 0.45) 1 0 0 Z", lf[(q + j) % 3]) } } } } }
    }
    static let potFrame = CGRect(x: -9, y: -15, width: 18, height: 17)
    /// Nồi cơm trên bếp kiềng.
    static func pot(_ i: Ink) { i.glow(0, -1, 8, 0xFF8A2A, 0.7); i.f("M-3 0.6 C-4 -2 -1 -2.6 -1.6 -5 C1 -3.6 0.6 -2.4 2 -3.6 C3.6 -1.6 3.4 0 2.6 0.6 Z", 0xFF9A3A); i.f("M-1.4 0.6 C-1.6 -1 0 -1.4 0 -2.8 C1.4 -1.4 1.6 -0.4 1.2 0.6 Z", 0xFFE79A); for d in [-1.0, 1] { i.l(d * 5, 1, d * 4, -4.4, 0x3A3230, 0.9) }; i.v("M-6 -10 C-7.6 -5 -4 -3.6 0 -3.6 C4 -3.6 7.6 -5 6 -10 Z", [0x6A5A50, 0x2E2624]); i.v(oval(0, -10, 6, 1.8), [0xFFFFFF, 0xE8E2D0]); i.f("M-5 -10 C-4 -13.4 4 -13.4 5 -10 Z", 0xFFFDF4); for j in 0..<7 { i.f(oval(-3.4 + Double(j) * 1.1, -11 - 0.8 * hash(j, 2), 0.35, 0.22), 0xD8CEB0) } }

    // MARK: Âu Lạc

    static let loaFrame = CGRect(x: -112, y: -58, width: 224, height: 60)
    /// Thành Cổ Loa: ba vòng luỹ đất, vọng lâu, cung An Dương Vương trên cùng.
    static func coLoa(_ i: Ink) {
        func tower(_ x: Double, _ y: Double, _ z: Double) { i.at(x, y, z) { for d in [-3.6, 3.6] { i.l(d, 1, d * 0.8, -12, 0x5E3E1C, 1) }; i.l(-3.6, -1, 3, -11, 0x7A5226, 0.5); i.l(3.6, -1, -3, -11, 0x7A5226, 0.5); i.v(i.r(-5, -15, 10, 4), [0xC89A60, 0x7A5226]); i.v("M-9 -23 C-5 -19 5 -19 9 -23 L6.4 -14.6 L-6.4 -14.6 Z", [0xE0B468, 0x8A5E2E]); i.s("M-9 -23 C-5 -19 5 -19 9 -23", 0x5E3E1C, 0.7) } }
        for (n, q) in [(108.0, 90.0, 0.0, 14.0), (76, 60, 13, 26), (46, 33, 25, 36)].enumerated() {
            let p = SVG.path("M\(-q.0) \(1 - q.2) L\(-q.1) \(-q.3) L\(q.1) \(-q.3) L\(q.0) \(1 - q.2) Z"); i.v(p, [0xC8925A, 0x7E4E30]); i.clip(p) { for j in 0..<5 { let y = -q.2 - Double(j) * 2.6; i.s("M\(-q.0) \(y) C-40 \(y - 1.4) 40 \(y + 1.2) \(q.0) \(y)", 0x5A3420, 0.35, 0.6) }; i.age(CGRect(x: -q.0, y: -q.3, width: q.0 * 2, height: q.3 - q.2), 80, n + 3, [0x5A3420, 0xE8BC84, 0x6E8A3E], 0.3) }
            for j in 0..<Int(q.1 * 0.62) { let x = -q.1 + 1 + Double(j) * (q.1 * 2 - 2) / Double(Int(q.1 * 0.62) - 1); i.f(poly([(x - 0.8, -q.3 + 0.6), (x - 0.8, -q.3 - 3.2), (x, -q.3 - 4.6), (x + 0.8, -q.3 - 3.2), (x + 0.8, -q.3 + 0.6)]), j % 2 == 0 ? 0x9A6A38 : 0x7A5028) }; i.l(-q.1, -q.3 - 1.4, q.1, -q.3 - 1.4, 0x4E3018, 0.5)
            for j in 0..<Int(q.0 / 5) { let x = -q.0 + q.0 * 2 * hash(j, n + 40); i.f(oval(x, 0.6 - q.2, 1.8 + 2 * hash(j, 6), 1.1), j % 2 == 0 ? 0x5E8A3A : 0x86AE4E) }
        }
        // Cửa thành và đường xoắn lên
        for (x, y, z) in [(-30.0, 1.0, 1.3), (22, -12, 1.0), (-8, -24.4, 0.8)] { i.at(x, y, z) { i.f(i.r(-5, -12, 10, 12), 0x5A3420); i.arch(-3.4, 0, 6.8, 10.4, 0x2A1810, frame: 0xE8BC84); i.f(i.r(-6.4, -13.6, 12.8, 2), 0x9A6A38) } }
        for (x, y, z) in [(-84.0, -13.6, 0.9), (84, -13.6, 0.9), (-55, -25.6, 0.8), (55, -25.6, 0.8)] { tower(x, y, z) }
        // Cung điện
        i.at(4, -35.6, 0.62) { i.v(i.r(-26, -5, 52, 5), [0xB4743A, 0x6A3E20]); for j in 0..<7 { i.v(i.r(-22 + Double(j) * 7, -15, 1.6, 10), [0xD8402F, 0x8A1E18]) }; i.f(i.r(-21, -14.6, 42, 4), 0x3A1E14, 0.7); i.v("M-34 -33 C-18 -24 18 -24 34 -33 C30 -25 27 -19 25 -14 L-25 -14 C-27 -19 -30 -25 -34 -33 Z", [0xF0CC7A, 0xA8763A]); for j in 0..<30 { let u = Double(j) / 29 * 2 - 1; i.l(u * 32, -31 + 5 * (1 - u * u), u * 24, -14, 0x5E3E1C, 0.35, 0.5) }; i.s("M-34 -33 C-18 -24 18 -24 34 -33", 0x7A1E14, 1.4); i.at(0, -30, 0.4) { Art.lac(i, 1, 0xFFE9A8, 0x7A5226) } }
    }
    static let noFrame = CGRect(x: -24, y: -32, width: 50, height: 34)
    /// Nỏ thần đặt trên giá, bắn sang phải.
    static func no(_ i: Ink, _ loaded: Bool) {
        for (a, b) in [(-9.0, -13.0), (7, 12)] { i.l((a + b) / 2 * 0.6, -13, b, 1, 0x5E3A1E, 1.8); i.l((a + b) / 2 * 0.6, -13, a * 0.6, 1, 0x7A5028, 1.5) }; i.l(-10, -4, 9, -4, 0x5E3A1E, 1)
        i.at(0, -15, 1, rot: -0.22) { i.v(i.r(-17, -2, 33, 4, 1), [0xB87A40, 0x5E3A1E]); i.f(i.r(-17, -2, 33, 0.8, 0.4), 0xE8BC7A); i.s("M9 -14 C17 -9 17 9 9 14", 0x3E2414, 2.6); i.s("M9 -14 C17 -9 17 9 9 14", 0xD89A4A, 1.4); for y in [-14.0, 14] { i.f(oval(9, y, 1.2, 1.2), 0xF2C94C) }
            i.s(loaded ? "M9 -14 L-9 -0.6 L9 14" : "M9 -14 L8.6 0 L9 14", 0xFFF6E0, 0.45); if loaded { for y in [-1.8, -0.8, 0.2] { i.l(-9, y - 0.6, 18, y - 0.6, 0x7A5028, 0.45); i.f(poly([(17.4, y - 1.4), (21, y - 0.6), (17.4, y + 0.2)]), 0xE0B45A) } }
            i.v("M-11 -2 C-13 -6 -9 -8 -7 -5.6 C-8.6 -5.4 -8.6 -3.4 -7 -2 Z", [0xFFE68A, 0xD0922A]); i.v(i.r(-10, 1.4, 4, 5, 1), [0xF2C94C, 0xA87420]) }
    }

    // MARK: Voi trận

    static let voiFrame = CGRect(x: -34, y: -74, width: 68, height: 78)
    /// Voi chiến phủ gấm chở tướng, quay trái như bộ hình gốc. Người ngồi vẽ quay phải rồi lật.
    static func voi(_ i: Ink, _ cloth: UInt32, _ trim: UInt32, tone: UInt32? = nil, _ rider: (Ink) -> Void) {
        i.cast("elephant", 50, foot: 6.8, tone: tone, 0.55); let c = SVG.path("M-4 -36 L17 -36 L19 -17 L15.6 -19.4 L12 -15.6 L8 -19.4 L4 -15.6 L0 -19.4 L-4 -16 Z"); i.v(c, [cloth, cloth]); i.clip(c) { i.f(i.r(-6, -22, 30, 8), 0x000000, 0.14); for r in 0..<2 { for q in 0..<4 { let x = -0.6 + Double(q) * 5.4, y = -31.6 + Double(r) * 7; i.s(oval(x, y, 2, 2), trim, 0.5); i.f(oval(x, y, 0.8, 0.8), trim) } } }; i.s(c, trim, 0.9)
        for (x, y) in [(-4.0, -15.4), (4, -15), (12, -15)] { i.f(oval(x, y, 0.8, 1), trim) }; i.v(i.r(-3.4, -39, 18, 3.6, 1.4), [0xB3261E, 0x6E1414]); i.l(-3.4, -39, 14.6, -39, trim, 0.7)
        i.at(4, -39, -1.12, 1.12) { rider(i) }; i.s("M-11 -34 C-15 -35 -18 -33 -20 -29", trim, 1); i.f(oval(-15.4, -34, 1.4, 1.4), trim); i.f(oval(-15.4, -34, 0.6, 0.6), 0xE0352B)
    }
    static let warDrum = CGRect(x: -14, y: -30, width: 28, height: 32)
    /// Trống trận đỏ trên giá.
    static func trong(_ i: Ink) { for d in [-1.0, 1] { i.l(d * 10, 1, d * 6, -24, 0x5E2A16, 1.6) }; i.l(-9, -3, 9, -3, 0x5E2A16, 1.4); i.v("M-9 -24 C-12.6 -20 -12.6 -11 -9 -7 L9 -7 C12.6 -11 12.6 -20 9 -24 Z", [0xE0402E, 0x7E1614], across: false); i.v(oval(0, -15.5, 8, 8.4), [0xFFF2D8, 0xE0BC8A]); i.s(oval(0, -15.5, 8, 8.4), 0xF2C94C, 1.1); for j in 0..<16 { let a = Double(j) / 16 * 2 * .pi; i.f(oval(cos(a) * 8, -15.5 + sin(a) * 8.4, 0.45, 0.45), 0x5E2A16) }; i.s(oval(0, -15.5, 3.4, 3.6), 0xB3261E, 0.5); i.f(oval(0, -15.5, 1.2, 1.3), 0xB3261E) }
}
