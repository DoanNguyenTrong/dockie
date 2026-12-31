import AppKit
import SwiftUI

// Mảnh hình của nhóm Lịch sử Việt Nam. Trống, thuyền, nhà mái cong theo hoa văn Đông Sơn; tháp Chăm theo Po Klong Garai; điện Thái Hoà theo ảnh chụp.

enum Hat { case none, feather, dau, khan, canh, vua, helm, vanh, non, tuft }
enum Arm { case none, spear, axe, shield, bow, sword, pole, parasol, torch }

extension Ink {
    /// Mũ, khăn. Gốc toạ độ ở giữa đầu, đầu rộng chừng 4,4 đơn vị, mặt quay phải.
    func hat(_ h: Hat, _ x: Double, _ y: Double, _ z: Double = 1) {
        at(x, y, z) {
            switch h {
            case .none: break
            case .feather:
                for (j, a) in [-1.2, -0.8, -0.4, 0, 0.4].enumerated() {
                    at(-0.2, -1.2, 1, rot: a) {
                        v("M-0.7 0 C-1.6 -4 -1.2 -8 0 -10.4 C1.2 -8 1.6 -4 0.7 0 Z", j % 2 == 0 ? [0xFFF8E0, 0xE2B86C] : [0xF0D296, 0xB47A38])
                        f(oval(0, -8, 0.7, 1.3), 0xB8402A); l(0, 0, 0, -9, 0x7A4E22, 0.25)
                    }
                }
                f("M-2.7 -0.6 C-1.6 -2.7 1.8 -2.7 2.7 -0.8 L2.6 0.3 C1 -0.8 -1.2 -0.8 -2.6 0.4 Z", 0xB8402A); for j in 0..<4 { f(oval(-1.5 + Double(j), -1.4, 0.28, 0.28), 0xFFDF8A) }
            case .dau:
                v("M-4.6 -0.5 L-0.6 -4.6 L0.6 -4.6 L4.6 -0.5 C2 0.5 -2 0.5 -4.6 -0.5 Z", [0xF6D98A, 0xAE7430]); for d in [-2.4, 0, 2.4] { l(d * 0.2, -4.4, d, 0, 0x7A4E22, 0.25, 0.7) }
                f("M0 -4.6 C-1.6 -6.4 1.6 -6.8 0.8 -4.8 C2.8 -4.8 3 -3 2.6 -1.8 C1.8 -3 0.8 -3.6 0 -4 Z", 0xE0352B)
            case .khan:
                v("M-2.7 0.2 C-3.4 -4 2.8 -4.2 2.7 -0.9 C1 -1.5 -1 -0.9 -2.7 0.2 Z", [0xF0483A, 0xB81E1C]); f("M-2.2 -0.8 L-5.4 0.9 L-4.4 -1.2 L-6 -2.2 L-2.4 -2 Z", 0xD8322A)
            case .canh:
                v("M-2.8 -0.4 C-3 -3.2 -2 -5.2 -0.8 -5.2 L-0.4 -3.6 L1.4 -3.4 C2.7 -2.8 2.9 -1.4 2.7 -0.4 Z", [0x3A3448, 0x15121C]); f(r(-7.6, -2.3, 5, 1.1, 0.5), 0x1B1722); f(r(2.4, -2.3, 5, 1.1, 0.5), 0x1B1722)
                for d in [-1.0, 1] { l(d * 3, -1.8, d * 7, -1.8, 0xF2C94C, 0.25, 0.9) }; f(oval(1, -2.4, 0.6, 0.6), 0xF2C94C)
            case .vua:
                v("M-2.9 -0.3 C-3 -3 -2 -5.6 0 -6.2 C2 -5.6 3 -3 2.9 -0.3 Z", [0xFFE68A, 0xC9861E]); f(r(-3.1, -1.4, 6.2, 1.4, 0.4), 0xB3261E); for j in 0..<4 { f(oval(-2 + Double(j) * 1.35, -0.7, 0.36, 0.36), 0xFFF2B0) }
                for d in [-1.0, 0, 1] { f(poly([(d * 2 - 0.5, -4.4), (d * 2.3, -7.6 + abs(d)), (d * 2 + 0.5, -4.4)]), 0xF6C23E) }; f(oval(0, -3.4, 0.8, 0.9), 0xE0352B)
            case .helm:
                v("M-2.9 0 C-3 -4.4 3 -4.4 2.9 -0.2 L2.9 0.4 L1.6 -0.5 L-1.4 -0.5 L-2.9 1.6 Z", [0xDDE3EA, 0x6E7A88]); l(0, -3.3, 0, -5.4, 0xC9A050, 0.6); f("M0 -5.6 C-2.6 -7.4 -4.8 -5.6 -5.2 -2.8 C-3.6 -4.2 -1.6 -4.6 0 -4.4 Z", 0x2E4A7A)
            case .vanh:
                f(oval(-1.6, 1.2, 1.5, 2.4), 0x1E1512); for j in 0..<3 { s("M\(-3.2 + 0.3 * Double(j)) \(-0.7 - Double(j)) C-1.6 \(-2.6 - Double(j)) 1.6 \(-2.6 - Double(j)) \(3.2 - 0.3 * Double(j)) \(-0.9 - Double(j))", [0xE8A92E, 0xFFD96A, 0xFFF0B0][j], 1.1) }; f(oval(0.6, -3.6, 0.7, 0.8), 0xE0352B)
            case .non: Art.nonla(self, 0, -1, 1)
            case .tuft: f("M-0.8 -2 C-1.6 -4.6 1.6 -4.8 1 -2 Z", 0x231711); l(-0.9, -2.4, 1.1, -2.4, 0xD8322A, 0.5)
            }
        }
    }
    /// Đồ cầm tay, (0, 0) là chỗ nắm, mặt đất ở y = 10.
    func arm(_ a: Arm, _ x: Double, _ y: Double) {
        at(x, y) {
            switch a {
            case .none: break
            case .spear: l(0, 10, 0.6, -23, 0x7A5230, 0.8); l(-0.1, 10, 0.5, -23, 0xB98A54, 0.3); f(poly([(-0.6, -22.6), (0.7, -28.4), (1.8, -22.6), (0.6, -21.8)]), 0xDDE5EC); l(0.65, -27, 0.6, -22.4, 0x7E8A98, 0.3); f("M-0.4 -22 C-2 -20 -1.4 -18.6 -0.6 -17.6 L1.4 -18 C2 -20 1.6 -21.4 1.4 -22 Z", 0xD8322A)
            case .axe: l(0, 5, 0.6, -13, 0x7A5230, 0.9); v("M0.4 -13.6 L4 -15.6 C5.6 -12.6 5 -9.6 3.4 -7.8 L0.3 -10.8 Z", [0xD9B45E, 0x7E6430]); s("M4 -15.6 C5.6 -12.6 5 -9.6 3.4 -7.8", 0xFFE9A8, 0.4)
            case .shield: v(r(-1.8, -7.6, 5, 11.4, 1.4), [0xB4713A, 0x6E3E1E]); s(r(-1.8, -7.6, 5, 11.4, 1.4), 0xF0C04A, 0.5); f(oval(0.7, -1.9, 1.5, 1.7), 0xF0C04A); f(oval(0.7, -1.9, 0.7, 0.8), 0xB3261E)
            case .bow: s("M0 -7.6 C4.4 -4.6 4.4 3.6 0 6.6", 0x8A5A2E, 0.9); l(0, -7.6, 0, 6.6, 0xF6EEDC, 0.25); l(-3, -0.5, 5.4, -0.5, 0x6E4A2C, 0.45); f(poly([(5, -1.2), (6.8, -0.5), (5, 0.2)]), 0xE6EBF0)
            case .sword: l(-1, 1.4, 0, 0, 0x6E3E1E, 1); s("M0.2 -0.4 C3 -4 5 -8 5.6 -12", 0xE8EEF4, 1); s("M0.6 -0.8 C3.3 -4.4 5.2 -8.4 5.7 -11.8", 0x8E9AA8, 0.3); l(-0.6, -0.9, 1.2, 0.5, 0xF2C94C, 0.7)
            case .pole: l(0, 10, 0, -27, 0x7A4A24, 0.8); f(poly([(-0.7, -27), (0, -29.6), (0.7, -27)]), 0xF2C94C)
            case .parasol:
                l(0, 10, 0, -27, 0x9A2A1E, 0.8); v("M-8.4 -22.6 C-7 -28.6 7 -28.6 8.4 -22.6 Z", [0xFFE07A, 0xE09A26]); f(r(-8.4, -22.8, 16.8, 3.2, 0.4), 0xF6B93A); for j in 0..<9 { l(-7.6 + Double(j) * 1.9, -22.6, -7.6 + Double(j) * 1.9, -19.4, 0xB3261E, 0.35) }; l(-8.4, -22.6, 8.4, -22.6, 0xFFF2B0, 0.4); f(oval(0, -27.6, 0.9, 1), 0xE0352B)
            case .torch: l(0, 4, 0.8, -9, 0x6E4A2C, 0.9); f(oval(0.9, -9.6, 1.3, 1.3), 0x3A2418)
            }
        }
    }
}

extension Art {
    /// Mảng gạch, đá xếp hàng so le.
    static func bricks(_ i: Ink, _ p: Path, _ cs: [UInt32], _ s: Int, row: Double = 1.5, _ joint: UInt32 = 0x4A2014, across: Bool = true) {
        let b = p.boundingRect; i.v(p, cs, across: across)
        i.clip(p) {
            var y = b.minY, n = 0
            while y < b.maxY {
                i.l(b.minX, y, b.maxX, y, joint, 0.22, 0.4); var x = b.minX + (n % 2 == 0 ? 0 : 1.6), q = 0
                while x < b.maxX { i.l(x, y, x, y + row, joint, 0.2, 0.35); if hash(q, n + s) < 0.28 { i.f(i.r(x + 0.1, y + 0.1, 3, row - 0.2), hash(q, n + s + 9) < 0.5 ? 0xFFC890 : 0x2E100A, 0.18) }; x += 3.2; q += 1 }
                y += row; n += 1
            }
        }
    }

    // MARK: Người

    static let troopFrame = CGRect(x: -15, y: -44, width: 32, height: 46)
    /// Lính, dân: áo, quần, mũ, đồ cầm tay.
    static func troop(_ i: Ink, _ shirt: UInt32, _ pants: UInt32, _ h: Hat, _ a: Arm, step: Double = 1, skin: UInt32 = 0xC98F68, dress: Bool = false, belt: UInt32? = 0xB3261E) {
        let x = 2.9 - step; if a == .spear || a == .pole || a == .parasol { i.arm(a, x + 0.2, -10) }
        person(i, shirt, pants, step: step, skin: skin, dress: dress)
        if let belt { i.f(i.r(-2.8, -12, 5.6, 1.4), belt); i.f(i.r(-0.4, -11.4, 1.2, 4), belt) }
        i.hat(h, 0.3, -22.6); if a != .spear && a != .pole && a != .parasol { i.arm(a, x + 0.4, -10.2) }; i.f(oval(x, -10, 0.9, 0.9), skin)
    }
    static let kidFrame = CGRect(x: -7, y: -18, width: 14, height: 20)
    /// Em bé để chỏm, mặc yếm.
    static func kid(_ i: Ink, _ n: Int, _ st: Double) {
        let sk: UInt32 = [0xE8B48C, 0xD9A07A, 0xF0C4A0][n % 3], c: UInt32 = [0xE0483A, 0xF2B43C, 0x3E9A8E, 0xE87AA4][n % 4]
        for d in [-1.0, 1] { i.f(ribbon([(pt(d * 0.8, -5), 1.1), (pt(d * 0.9 + d * st * 0.6, -2.6), 0.9), (pt(d * 0.9 + d * st, -0.6), 0.8)]), sk) }
        i.f(oval(0, -6.4, 2.4, 2.8), sk); i.f("M-1.8 -8.4 L1.8 -8.4 L2.4 -5 C1 -3.6 -1 -3.6 -2.4 -5 Z", c); i.f(ribbon([(pt(1, -8), 0.8), (pt(2.6, -7.4 - st), 0.7), (pt(3.8, -8.6 - st), 0.6)]), sk); i.f(ribbon([(pt(-1, -8), 0.8), (pt(-2.6, -6.6 + st), 0.7), (pt(-3.4, -6 + st), 0.6)]), sk)
        i.f(oval(0, -12, 3, 2.9), sk); i.f("M-1 -14.6 C-1.6 -17 1.8 -17.2 1.2 -14.6 Z", 0x231711); for d in [-2.8, 2.7] { i.f(oval(d, -12.9, 0.6, 0.8), 0x231711) }
        i.f(oval(0.7, -12, 0.35, 0.45), 0x231711); i.f(oval(2.1, -12, 0.35, 0.45), 0x231711); i.s("M0.9 -10.7 Q1.5 -10.1 2.1 -10.7", 0x8A3A2A, 0.35); i.f(oval(0, -11, 0.5, 0.35), 0xF08A7A, 0.6)
    }
    /// Người ngồi (trên lưng voi, ngựa, trong thuyền): gốc ở chỗ ngồi, mặt quay phải.
    static func seat(_ i: Ink, _ shirt: UInt32, _ pants: UInt32, _ h: Hat, _ a: Arm = .none, skin: UInt32 = 0xD9A07A, legs: Bool = true, belt: UInt32 = 0xF2C94C) {
        if a == .spear || a == .parasol || a == .pole { i.at(0, 0, 0.9) { i.arm(a, 3.2, -4) } }
        if legs { i.f(ribbon([(pt(0, -1), 2), (pt(2.8, 1.4), 1.6), (pt(2.4, 5.6), 1.1)]), pants); i.f(oval(3, 6.4, 1.6, 0.8), 0x2B211B) }
        let b = "M-3 -7.2 C-2.5 -9.6 2.5 -9.6 3 -7.2 L2.9 0.4 L-2.9 0.4 Z"; i.v(b, [shirt, shirt]); i.clip(SVG.path(b)) { i.f(i.r(-3.2, -10, 2.2, 12), 0x000000, 0.14) }; i.f(i.r(-2.9, -1.8, 5.8, 1.4), belt)
        i.f(i.r(-0.7, -10.2, 1.6, 2), skin); i.f(oval(0.3, -11.8, 2.15, 2.5), skin); i.f("M-2.3 -10.8 C-3 -14.8 2 -15.4 2.4 -12.8 C1 -13.2 0 -12.8 -0.6 -11.8 L-0.9 -10 Z", 0x231711); i.f(oval(1.5, -11.8, 0.28, 0.35), 0x231711); i.hat(h, 0.3, -12.8)
        i.f(ribbon([(pt(0, -7.2), 1.2), (pt(1.4, -4.4), 1), (pt(3.2, -4), 0.8)]), shirt); if a != .spear && a != .parasol && a != .pole { i.arm(a, 3.4, -4.2) }; i.f(oval(3.4, -4, 0.85, 0.85), skin)
    }

    // MARK: Đông Sơn

    static let lacFrame = CGRect(x: -23, y: -17, width: 52, height: 34)
    /// Chim Lạc bay sang phải, `f` từ -1 (cánh hạ) tới 1 (cánh nâng).
    static func lac(_ i: Ink, _ f: Double, _ c: UInt32, _ line: UInt32) {
        func wing(_ x: Double, _ a: Double) { let tip = -13 * f; i.f("M\(x + 5) -1 L\(x - 3) -1 L\(x - 9) \(tip) C\(x - 4) \(tip * 0.86) \(x + 1) \(tip * 0.6) \(x + 5) -1 Z", c, a); for j in 1..<4 { let u = Double(j) / 4; i.l(x + 4 - 6 * u, -1, x + 2 - 10 * u, tip * (0.55 + 0.35 * u), line, 0.35, a) } }
        wing(3, 0.72); i.f("M-7 0 L-21 -4.4 L-18.6 0 L-21 4.4 L-7 1.6 Z", c); for y in [-2.4, 0, 2.4] { i.l(-8, 0.6, -19, y, line, 0.35) }
        i.f("M-8 1 C-4 -2.8 4 -3 8.4 -1.2 C4 2.4 -3 3 -8 1 Z", c); i.f(ribbon([(pt(7, -0.6), 1.5), (pt(11, -1.4), 1), (pt(15, -2), 1.5)]), c); i.f(poly([(15, -3.2), (27, -1.4), (15, -0.9)]), c); i.f("M15.6 -3.2 C12 -7.4 7 -7.2 4.4 -6 C8 -5.4 11 -4 12.6 -2 Z", c)
        i.f(oval(15, -2.2, 0.55, 0.55), line); i.l(-6, 0.4, 6, -0.4, line, 0.35); wing(0, 1)
    }
    static let faceFrame = CGRect(x: -52, y: -52, width: 104, height: 104)
    /// Mặt trống đồng: ngôi sao 14 cánh, vành răng lược, vòng tròn chấm giữa, vành người và vành chim.
    static func drumFace(_ i: Ink) {
        let g: UInt32 = 0xFFE09A, d: UInt32 = 0x2E2A16; i.f(oval(0, 0, 50.6, 50.6), 0x3A3018); i.v(oval(0, 0, 50, 50), [0xD9A850, 0x9A7434, 0x6E5A2E]); i.age(CGRect(x: -38, y: -38, width: 76, height: 76), 90, 4, [0x4E8A72, 0x6EA088, 0x5E4A1E], 0.16)
        for (R, a) in [(48.6, 1.0), (45, 0.9), (33.4, 0.9), (30, 0.9), (20.6, 0.9), (17.4, 0.9), (13.4, 0.9)] { i.s(oval(0, 0, R, R), d, 1, 0.6); i.s(oval(0, 0, R, R), g, 0.5, a) }
        func ring(_ n: Int, _ f: (Int, Double) -> Void) { for j in 0..<n { i.at(0, 0, 1, rot: Double(j) * 2 * .pi / Double(n)) { f(j, 0) } } }
        ring(120) { _, _ in i.l(0, -45.6, 0, -48, g, 0.4) }; ring(76) { _, _ in i.l(0, -30.6, 0, -32.8, g, 0.4) }; ring(34) { _, _ in i.s(oval(0, -19, 1.05, 1.05), g, 0.35); i.f(oval(0, -19, 0.35, 0.35), g) }; ring(14) { _, _ in i.l(-2.4, -13, 0, -9.4, g, 0.35); i.l(2.4, -13, 0, -9.4, g, 0.35) }
        ring(14) { _, _ in i.v("M-1.9 -5 L0 -13 L1.9 -5 L0 0 Z", [0xFFF6D0, 0xF0C25A]) }; i.v(oval(0, 0, 5, 5), [0xFFF6D0, 0xE8B84C]); i.s(oval(0, 0, 3, 3), 0x9A7434, 0.4)
        // Vành chim Lạc và hươu
        ring(16) { j, _ in if j % 4 == 3 { i.at(0, -36.4, 0.17) { i.cast("deer", 40, foot: 0, tone: 0xFFE09A) } } else { i.at(0, -39, 0.34) { Art.lac(i, 0.8, g, 0x5A4420) } } }
        // Vành người múa, nhà sàn
        ring(18) { j, _ in if j % 6 == 0 { i.at(0, -22, 0.17) { i.f("M-26 -30 C-14 -21 14 -21 26 -30 L18 -13 L-18 -13 Z", g); i.l(-14, -13, -14, 0, g, 2.4); i.l(14, -13, 14, 0, g, 2.4) } } else { i.f(ribbon([(pt(0, -26.4), 0.75), (pt(0.2, -24.4), 0.85), (pt(-0.6, -22), 0.4)]), g); i.l(0, -24.2, 1.2, -22, g, 0.6); i.l(0, -26, 1.8, -25.4, g, 0.5); i.f(oval(0.2, -27.2, 0.65, 0.65), g); for a in [-0.9, -0.3, 0.3] { i.at(0, -27.4, 1, rot: a) { i.l(0, 0, 0, -2.4, g, 0.45) } } } }
        i.s(oval(0, 0, 50, 50), 0xFFF0C0, 0.8, 0.8)
    }
    static let drumFrame = CGRect(x: -15, y: -25, width: 30, height: 27)
    /// Trống đồng nhìn ngang: tang phình, thân thắt, chân choãi.
    static func drum(_ i: Ink) {
        let p = SVG.path("M-11.6 -21 C-13.6 -18 -13.4 -14.4 -9.4 -12.4 C-8.4 -8 -9 -4 -12.4 1 L12.4 1 C9 -4 8.4 -8 9.4 -12.4 C13.4 -14.4 13.6 -18 11.6 -21 Z"); i.v(p, [0x8A6A30, 0xE6BC62, 0xA07C38, 0x5E4A22], across: true)
        i.clip(p) { i.age(CGRect(x: -13, y: -21, width: 26, height: 22), 34, 8, [0x4E8A72, 0x6EA088], 0.28); for y in [-19.4, -15.4, -12.4, -10.8, -3.4, -1.8] { i.s("M-14 \(y) Q0 \(y + 1.8) 14 \(y)", 0x4A3A18, 0.45, 0.8); i.s("M-14 \(y + 0.5) Q0 \(y + 2.3) 14 \(y + 0.5)", 0xFFE9A8, 0.3, 0.8) }; for j in 0..<5 { i.at(-9.6 + Double(j) * 4.8, -16 + 1.4 * (1 - abs(Double(j) - 2) / 2), 0.13) { Art.lac(i, 0.8, 0xFFE9A8, 0x5A4420) } }; for j in 0..<14 { i.l(-9 + Double(j) * 1.4, -9.4, -9 + Double(j) * 1.4, -4, 0x4A3A18, 0.25, 0.6) } }
        i.v(oval(0, -21, 11.6, 2.5), [0xFFE09A, 0xC0903C]); i.s(oval(0, -21, 11.6, 2.5), 0x5A4420, 0.4); i.s(oval(0, -21, 7, 1.5), 0x5A4420, 0.3); i.f(oval(0, -21, 2.4, 0.6), 0xFFF6D0); for d in [-1.0, 1] { i.s("M\(d * 11.6) -14.6 C\(d * 14.6) -14 \(d * 13.6) -9.6 \(d * 9.4) -10", 0xC0903C, 1) }
    }
    static let sanFrame = CGRect(x: -30, y: -42, width: 60, height: 44)
    /// Nhà sàn mái cong hình thuyền như trên mặt trống.
    static func san(_ i: Ink, _ n: Int) {
        for x in [-15.0, -7.5, 0, 7.5, 15] { i.v(i.r(x - 0.7, -9, 1.4, 10), [0x8A5E36, 0x4E3220]) }; i.v(i.r(-18, -10, 36, 2), [0xB98A54, 0x6E4A2C]); let w = i.r(-13.6, -19, 27.2, 9.2); i.v(w, [0xD8B07A, 0x9A6E3E]); i.clip(w) { for j in 0..<18 { i.l(-14 + Double(j) * 1.6, -20, -14 + Double(j) * 1.6, -9, 0x5E4024, 0.25, 0.7) }; for y in [-16.0, -13] { i.l(-14, y, 14, y, 0x5E4024, 0.3, 0.6) } }
        i.f(i.r(-3, -17.4, 6, 7.6), 0x3A2214); i.f(oval(0, -11.4, 2.4, 1.6), 0xFFA84A, 0.5); i.l(2, 0.4, 7, -9.6, 0x8A5E36, 1); i.l(4.6, 0.4, 9.6, -9.6, 0x8A5E36, 1); for j in 0..<5 { let u = Double(j) / 5 + 0.1; i.l(2 + 5 * u, 0.4 - 10 * u, 4.6 + 5 * u, 0.4 - 10 * u, 0xC89A60, 0.6) }
        let r = SVG.path("M-28 -38 C-16 -27 16 -27 28 -38 C24 -28 21 -21 18.4 -14.4 L-18.4 -14.4 C-21 -21 -24 -28 -28 -38 Z"); i.v(r, n % 2 == 0 ? [0xE8C478, 0xA87A3A, 0x7A5226] : [0xD8AE6A, 0x96682E, 0x664420])
        i.clip(r) { for j in 0..<34 { let u = Double(j) / 33 * 2 - 1; i.l(u * 27, -38, u * 18.4, -14, 0x5E3E1C, 0.35, 0.55) }; for q in 0..<4 { let y = -27.0 + Double(q) * 3.4; i.s("M-28 \(y - 6) C-14 \(y + 2) 14 \(y + 2) 28 \(y - 6)", 0xFFE6A8, 0.35, 0.5) } }
        i.s("M-28 -38 C-16 -27 16 -27 28 -38", 0x5E3E1C, 1.4); i.s("M-28 -38.4 C-16 -27.4 16 -27.4 28 -38.4", 0xF2D08A, 0.5); i.at(0, -31.6, 0.26) { Art.lac(i, 1, 0xF6E0A8, 0x7A5226) }
    }
    static let pirogueFrame = CGRect(x: -36, y: -32, width: 74, height: 40)
    /// Thuyền Đông Sơn mũi chim, chiến binh đội mũ lông chim. Mớn nước ở y = 0.
    static func pirogue(_ i: Ink, _ st: Double) {
        for (n, x) in [-17.0, -9, -1, 7, 15].enumerated() { let s = st * (n % 2 == 0 ? 1 : 0.7); i.at(x, -5.4, 0.72) { if n == 2 { Art.troopTop(i, 0x9A4A2A, .feather, .axe) } else { Art.troopTop(i, 0xB8743E, .feather, n == 4 ? .spear : .none) } }; if n != 2 && n != 4 { i.l(x + 2, -9, x - 3 - 3 * s, 4, 0xA87844, 0.6); i.f(oval(x - 3.4 - 3 * s, 4.4, 0.8, 1.8), 0xC89A60) } }
        let h = SVG.path("M-31 -13 C-29 -6 -24 -4.4 -18 -4.4 L18 -4.4 C24 -4.4 28 -7 30 -12 C30 -4 25 2.4 17 3.6 L-18 3.6 C-26 2.6 -31 -4 -31 -13 Z"); i.v(h, [0xB4743A, 0x6A3E20, 0x3E2414]); i.clip(h) { for j in 0..<20 { let x = -26 + Double(j) * 2.8; i.s("M\(x) -3.4 L\(x + 1.4) 0.4 L\(x + 2.8) -3.4", 0xF2C878, 0.4, 0.8) }; i.s("M-31 0.8 C-14 2.6 14 2.6 31 0", 0xF2C878, 0.4, 0.6) }
        i.f("M30 -12 C31 -17 34 -17.6 36.6 -15 L37.6 -13.4 L33.6 -13.2 C32.6 -11.6 31 -10.6 29.6 -10 Z", 0xD8923E); i.f(oval(33.4, -15, 0.55, 0.55), 0x2A1810); i.f("M-31 -13 C-34 -18 -33 -22 -29 -24 C-31 -20 -29.4 -17 -28.6 -13 Z", 0xD8923E); i.l(-31.6, -15, -30, -22, 0xFFE0A0, 0.4)
    }
    /// Nửa người trên, gốc ở thắt lưng.
    static func troopTop(_ i: Ink, _ shirt: UInt32, _ h: Hat, _ a: Arm) { seat(i, shirt, shirt, h, a, skin: 0xC98F68, legs: false) }
}
