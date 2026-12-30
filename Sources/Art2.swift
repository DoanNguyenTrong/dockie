import SwiftUI

extension Art {
    // MARK: Sông nước

    /// Thuyền buồm cánh dơi. Khung 48 x 48, mớn nước ở y = 0.
    static let junkFrame = CGRect(x: -26, y: -46, width: 52, height: 54)
    static func junk(_ i: Ink, lantern: Bool) {
        func sail(_ mx: Double, _ top: Double, _ foot: Double, _ back: Double, _ front: Double, _ a: UInt32, _ b: UInt32) {
            let n = 6; var L: [P] = [], R: [P] = []
            for j in 0...n { let u = Double(j) / Double(n), y = top + (foot - top) * u; L.append(pt(mx - back * (0.34 + 0.66 * sin(min(1, u * 1.15) * .pi / 2)), y + 2.4 * (1 - u))); R.append(pt(mx + front * (0.2 + 0.8 * sin(min(1, u * 1.1) * .pi / 2)), y - 1.6 * u)) }
            var p = Path(); p.move(to: L[0]); p.addLine(to: R[0]); for j in 1...n { p.addQuadCurve(to: R[j], control: lerp(R[j - 1], R[j], 0.5) + pt(1.5, 0.2)) }; p.addLine(to: L[n]); for j in stride(from: n - 1, through: 0, by: -1) { p.addQuadCurve(to: L[j], control: lerp(L[j + 1], L[j], 0.5) + pt(-1.4, 0.4)) }; p.closeSubpath()
            i.v(p, [a, b], across: true)
            i.clip(p) { for j in 0..<n { let q = Path { $0.move(to: L[j]); $0.addLine(to: R[j]); $0.addLine(to: R[j + 1]); $0.addLine(to: L[j + 1]); $0.closeSubpath() }; i.v(q, [0xFFD9A0, 0x3A0F0A], [0.22, 0.24]) }; for j in 0..<4 { let x = mx - back + (back + front) * (Double(j) + 0.7) / 4.4; i.l(x, top - 2, x - 1, foot + 2, 0x5A1D12, 0.25, 0.5) }; i.f(i.r(mx - back * 0.62, foot - 13, 4, 3.4), 0xE08A5A, 0.8); i.s(i.r(mx - back * 0.62, foot - 13, 4, 3.4), 0x6E2A18, 0.25) }
            for j in 0...n { i.l(L[j].x - 0.6, L[j].y, R[j].x + 0.6, R[j].y, 0x4A2114, 0.6) }
        }
        i.v(i.r(-3.6, -45, 1.3, 42), [0x8A5A38, 0x4A2C1A]); i.v(i.r(12.4, -33, 1.1, 30), [0x8A5A38, 0x4A2C1A]); i.v(i.r(-17.4, -27, 0.9, 24), [0x8A5A38, 0x4A2C1A])
        i.l(-3, -44, 21, -5, 0x3E2A1E, 0.3, 0.8); i.l(-3, -44, -22, -8, 0x3E2A1E, 0.3, 0.8)
        i.v("M-3 -45.4 C0 -46.6 2 -44.4 5 -45.4 L5 -42.4 C2 -41.4 0 -43.6 -3 -42.4 Z", [0xE0352B, 0xB7211C]); i.f(oval(1, -43.9, 0.75, 0.75), 0xFFD84A)
        sail(-17, -25, -9, 5, 4.4, 0xB4532F, 0x8A3820); sail(-3, -41, -8, 11, 9, 0xD07040, 0x9C4326); sail(13, -30, -8, 5.4, 6.4, 0xC0603A, 0x8F3C22)
        let hull = SVG.path("M-24 -9.6 L-21.4 -9.8 L-20.6 -5.4 C-10 -2.4 8 -2.6 17 -5 L24.6 -8.6 C24 -3 20.4 2.4 15 4.6 L-15 4.6 C-20 3 -23.4 -3 -24 -9.6 Z"); i.v(hull, [0x8A5532, 0x5A3420, 0x35201A])
        i.clip(hull) { for j in 0..<5 { let y = -4.4 + Double(j) * 1.8; i.s("M-25 \(y - 2) C-10 \(y + 1.6) 8 \(y + 1.4) 26 \(y - 2.4)", 0x24140D, 0.35, 0.75) }; i.s("M-25 -5 C-10 -1 8 -1.2 26 -6.4", 0xD9A466, 0.9); for j in 0..<16 { i.f(oval(-20 + Double(j) * 2.7, -0.4 + 0.8 * abs(Double(j) - 8) * -0.12, 0.22, 0.22), 0xC79A66, 0.7) } }
        i.f(oval(19.4, -4, 1.7, 1.2), 0xF7EFE0); i.f(oval(19.8, -4, 0.75, 0.75), 0x1A1210); i.s(oval(19.4, -4, 1.7, 1.2), 0xB3261E, 0.35)
        i.v("M-15 -4 L-15 -8 C-13 -11 -7 -11 -5.6 -8 L-5.6 -4 Z", [0xC9A063, 0x7D592F]); for j in 0..<5 { i.l(-14 + Double(j) * 1.9, -9.6, -14 + Double(j) * 1.9, -4, 0x5E4122, 0.3) }; i.f("M-9.6 -4 L-9.6 -7.6 C-9 -8.6 -7.4 -8.6 -6.8 -7.6 L-6.8 -4 Z", 0x2A1810)
        i.at(-19, -6, 0.42) { person(i, 0x4E3A6E, 0x1E1B22, hat: true) }; i.l(-18.2, -10, -25, 4, 0x6B4A2E, 0.6); i.at(5.6, -3.4, 0.4) { person(i, 0xE9E2D2, 0x2A2630, hat: true) }
        for (x, y) in [(2.0, -4.0), (9.4, -4.2)] { i.v(i.r(x - 1.3, y - 2, 2.6, 2.6, 0.6), [0xB0703E, 0x6B3D1E]) }
        if lantern { for (x, y) in [(-22.0, -13.0), (21, -11.4)] { i.glow(x, y, 7, 0xFFB44A, 0.8); i.f(oval(x, y, 1.3, 1.6), 0xFFE3A1); i.s(oval(x, y, 1.3, 1.6), 0xC2402C, 0.5) } }
    }
    /// Thuyền nan có người chèo.
    static let sampanFrame = CGRect(x: -20, y: -20, width: 42, height: 24)
    static func sampan(_ i: Ink, lantern: Bool) {
        i.at(-9.4, -2.6, 0.6) { person(i, 0x3E6E7C, 0x232029, hat: true) }; i.l(-6.6, -11, -14, 3, 0xA87B4C, 0.6)
        i.v("M-3 -2.6 L-2 -7 C1 -9.6 7 -9.6 9.6 -7 L10.6 -2.6 Z", [0xC49A5C, 0x7D5A30]); for j in 0..<7 { i.s("M\(-2 + Double(j) * 1.9) -2.8 L\(-1.4 + Double(j) * 1.75) -8", 0x5A3E1E, 0.3, 0.8) }
        let h = SVG.path("M-19 -5.4 C-10 -1.8 10 -1.8 20 -5.8 C18 -0.6 13 2 7 2 L-7 2 C-13 2 -17.6 -0.4 -19 -5.4 Z"); i.v(h, [0x7A5234, 0x33211A]); i.s("M-19 -5.4 C-10 -1.8 10 -1.8 20 -5.8", 0xC99B63, 0.6); i.clip(h) { i.s("M-18 -2.6 C-8 0.6 8 0.6 18 -2.8", 0x1E120D, 0.35) }
        if lantern { i.glow(14, -7, 6, 0xFFB44A, 0.85); i.f(oval(14, -6.6, 0.9, 1.1), 0xFFE9B5) }
    }
    /// Cụm núi đá vôi. `d` là độ tối 0 (ban ngày) đến 1 (đêm).
    static let karstFrame = CGRect(x: -120, y: -54, width: 240, height: 58)
    static func karst(_ i: Ink, _ s: Int, far: [UInt32], near: [UInt32], leaf: [UInt32], lit: Bool) {
        func rock(_ x: Double, _ W: Double, _ H: Double, _ q: Int, _ cs: [UInt32], _ detail: Bool) {
            var l: [P] = [pt(x - W, 3)], r: [P] = []; for j in 1...6 { let u = Double(j) / 7, w = W * pow(1 - pow(u, 2.6), 0.6); l.append(pt(x - w * (0.92 + 0.16 * hash(j, q)), -H * u)); r.append(pt(x + w * (0.9 + 0.18 * hash(j, q + 1)), -H * u)) }
            let p = smooth(l + [pt(x + W * 0.1 * (hash(0, q) - 0.5), -H)] + r.reversed() + [pt(x + W, 3)]); i.v(p, cs)
            guard detail else { return }
            i.clip(p) {
                i.v(i.r(x + W * 0.1, -H, W * 1.2, H + 4), [0x000000, 0x000000], [0.2, 0.05])
                for j in 0..<Int(W * 1.6) { let a = x - W + 2 * W * hash(j, q + 2), y = -H * (0.15 + 0.8 * hash(j, q + 3)), L = 3 + 7 * hash(j, q + 4); i.s(Path { $0.move(to: pt(a, y)); $0.addQuadCurve(to: pt(a + 1.4 * (hash(j, q + 5) - 0.5), y + L), control: pt(a + 1, y + L * 0.5)) }, j % 3 == 0 ? 0xFFFFFF : 0x14222A, 0.45, j % 3 == 0 ? 0.3 : 0.28) }
                for j in 0..<Int(W * 3) { let a = x - W + 2 * W * hash(j, q + 6), y = -H * pow(hash(j, q + 7), 0.6) * 0.98; i.f(oval(a, y, 1.7, 1.2), leaf[j % 3], 0.9) }
                i.f(i.r(x - W, -1.4, W * 2, 5), 0x0E1A20, 0.35) }
        }
        rock(-62, 26, 30, s, far, false); rock(-30, 20, 40, s + 11, far, false); rock(48, 24, 36, s + 22, far, false); rock(84, 22, 22, s + 33, far, false)
        rock(-44, 21, 27, s + 44, near, true); rock(-12, 17, 48, s + 55, near, true); rock(14, 14, 33, s + 66, near, true); rock(62, 19, 28, s + 77, near, true)
        // Làng chài dưới chân núi
        for (x, c) in [(30.0, UInt32(0x9C5A3A)), (40, 0x4E7E8E), (-88, 0x9C5A3A), (-79, 0x7A6A4A)] { i.f(i.r(x - 4, -5, 8, 5), 0xC9B08A); i.f("M\(x - 5.4) -4.6 L\(x) -9 L\(x + 5.4) -4.6 Z", c); i.f(i.r(x - 1.2, -3.8, 2.4, 2.4), lit ? 0xFFD98A : 0x3B2A1E); if lit { i.glow(x, -2.6, 6, 0xFFC25A, 0.5) }; i.f(i.r(x - 5, -0.4, 10, 0.9), 0x5A4330); for d in [-3.4, 3.4] { i.l(x + d, 0, x + d, 3, 0x5A4330, 0.6) } }
    }

    // MARK: Sài Gòn mưa

    static let shopFrame = CGRect(x: -2, y: -60, width: 34, height: 62)
    static func shop(_ i: Ink, _ n: Int) {
        let H = [46.0, 38, 54, 42, 50, 36][n], wall: UInt32 = [0x5B6C8C, 0x7A5A6E, 0x4B6470, 0x7C6A54, 0x565A86, 0x5E7468][n], neon: UInt32 = [0xFF5FA2, 0x4FE3F0, 0xFFC24B, 0x9D8CFF, 0x6BF0A8, 0xFF7A59][n], W = 28.0
        i.v(i.r(0, -H, W, H + 1), [wall, 0x232A3C]); i.f(i.r(W - 3, -H, 3, H), 0x0C101C, 0.35)
        // Mái: bồn nước, chuồng cọp, ăng ten
        i.f(i.r(-0.6, -H - 1, W + 1.2, 1.8), 0x8893A8); if n % 2 == 0 { i.v(i.r(5, -H - 6.4, 8, 4, 1.6), [0xD5DCE6, 0x7D8799]); for x in [6.0, 11.6] { i.l(x, -H - 2.4, x, -H - 1, 0x3B4458, 0.6) } } else { i.v(i.r(12, -H - 6, 12, 5), [0x3C465E, 0x2A3246]); i.f(i.r(14, -H - 4.8, 3, 3.8), 0xFFDf9A); i.f(i.r(11, -H - 7, 14, 1.2), 0x8A4A3C) }
        i.l(22, -H - 1, 22, -H - 9, 0x9AA4B6, 0.4); for j in 0..<3 { i.l(20 + Double(j) * 0.4, -H - 8.6 + Double(j) * 1.5, 24 - Double(j) * 0.4, -H - 8.6 + Double(j) * 1.5, 0x9AA4B6, 0.35) }
        var y = -H + 4, f = 0; while y < -20 { // mỗi tầng: ban công, cửa sổ, cục nóng
            for j in 0..<2 { let x = 3 + Double(j) * 12.4, on = hash(f * 2 + j, n) < 0.62; i.v(i.r(x, y, 9.4, 7.6, 0.4), on ? [0xFFE9A8, 0xF2A94C] : [0x2B3854, 0x18203A]); if on { i.glow(x + 4.7, y + 4, 8, 0xFFC66A, 0.25); if hash(f, n + j) < 0.6 { i.f(i.r(x, y, 2.4, 7.6), 0xC9574C, 0.85) } else { i.f(oval(x + 6, y + 4, 1.1, 1.3), 0x3A2230); i.f(i.r(x + 4.6, y + 5.2, 3, 2.4, 0.8), 0x3A2230) } }; i.l(x + 4.7, y, x + 4.7, y + 7.6, 0x131A2B, 0.6); i.s(i.r(x, y, 9.4, 7.6, 0.4), 0x9AA6BC, 0.5) }
            i.f(i.r(1, y + 8, W - 2, 0.9), 0xA8B2C6); for q in 0..<14 { i.l(1.6 + Double(q) * 1.9, y + 5, 1.6 + Double(q) * 1.9, y + 8, 0xC9D2E2, 0.3, 0.8) }; i.l(1, y + 5, W - 1, y + 5, 0xC9D2E2, 0.45)
            if (f + n) % 2 == 0 { i.v(i.r(21, y + 9.4, 5, 3, 0.4), [0xD8DEE8, 0x8A94A6]); i.s(oval(23.4, y + 10.9, 1, 1), 0x4A5468, 0.35) } else { for q in 0..<4 { bush(i, 3 + Double(q) * 2.4, y + 8, 1.5, q + f, [0x23573A, 0x34794A, 0x5BA765]) } }
            y += 13.4; f += 1 }
        // Tầng trệt: mái hiên, biển hiệu
        i.f(i.r(1.6, -10.6, W - 3.2, 11), 0x141A2A); i.v(i.r(2.4, -9.8, W - 4.8, 9.6), [0xFFE2A0, 0xD98A3E]); i.glow(W / 2, -4, 18, 0xFFC25A, 0.45)
        switch n % 3 { case 0: for q in 0..<3 { i.f(i.r(4 + Double(q) * 7, -3.6, 5, 0.7), 0xB7352C); i.l(5 + Double(q) * 7, -3, 5 + Double(q) * 7, 0, 0x7A1E1A, 0.5); i.l(8 + Double(q) * 7, -3, 8 + Double(q) * 7, 0, 0x7A1E1A, 0.5) }; i.at(11, 0, 0.42) { person(i, 0x3E7FB0, 0x26222B) }
        case 1: for r in 0..<3 { for q in 0..<9 { i.f(i.r(3.6 + Double(q) * 2.4, -8.6 + Double(r) * 2.7, 1.8, 2, 0.3), [0xD8474A, 0x2F8F83, 0xF2C230, 0x7E5BB8, 0xFFFFFF][(q * 3 + r * 2) % 5]) } }
        default: i.at(8, 0, 0.42) { person(i, 0xF7F3EE, 0x26222B, dress: true) }; i.at(19, 0, 0.42) { person(i, 0xC9574C, 0x2C3146) } }
        let aw = SVG.path("M0 -12.6 L28 -12.6 L30.6 -9 L-2 -9 Z"); i.f(aw, 0xE8ECF2); i.clip(aw) { for q in 0..<7 { i.f("M\(Double(q) * 4) -12.6 L\(Double(q) * 4 + 2) -12.6 L\(Double(q) * 4.66 + 0.4) -9 L\(Double(q) * 4.66 - 2) -9 Z", neon, 0.95) } }
        let t = ["PHỞ", "CÀ PHÊ", "HỦ TIẾU", "TIỆM VẢI", "BÁNH MÌ", "NHÀ SÁCH"][n], bw = t.count > 5 ? 25.0 : 20
        i.f(i.r(W / 2 - bw / 2, -17.6, bw, 5.4, 1.2), 0x10131F); i.glow(W / 2, -15, 15, neon, 0.55); i.s(i.r(W / 2 - bw / 2, -17.6, bw, 5.4, 1.2), neon, 0.7); i.text(t, W / 2, -14.95, 4.4, neon == 0x9D8CFF ? 0xE2DBFF : 0xFFFFFF)
        i.f(i.r(27, -34, 4, 13, 0.8), 0x10131F); i.s(i.r(27, -34, 4, 13, 0.8), neon, 0.6); i.glow(29, -27.5, 9, neon, 0.5); for q in 0..<4 { i.f(oval(29, -32 + Double(q) * 3, 0.9, 0.9), neon) }
    }
    static func pole(_ i: Ink) { // cột điện chằng chịt dây
        i.v(i.r(-1, -52, 2, 53), [0x8A8F98, 0x4A4F5A]); for y in [-48.0, -43] { i.f(i.r(-7, y, 14, 1.2), 0x5A5F6A); for x in [-6.0, -3, 3, 6] { i.f(i.r(x - 0.5, y - 1.8, 1, 1.8), 0xD5DAE2) } }; i.s(oval(2.6, -38, 3, 2.4), 0x14161C, 0.8); i.s(oval(2.2, -37.4, 2.2, 2.9), 0x14161C, 0.7); i.f(i.r(-4, -34, 4, 5, 0.4), 0x9AA0AC)
        i.s("M0 -50 C6 -53 10 -51 12 -47", 0x8A8F98, 0.9); i.f("M10 -47.6 L14.4 -47.6 L13.4 -46 L11 -46 Z", 0xD5DAE2) }
    static let lampFrame = CGRect(x: -10, y: -58, width: 32, height: 60)
    static func lamp(_ i: Ink) { i.v(i.r(-0.7, -46, 1.4, 47), [0x3F4A60, 0x1E2536]); i.f(i.r(-2, -3, 4, 4, 0.6), 0x2A3246); i.s("M0 -45 C0 -51 6 -52 9 -48", 0x3F4A60, 1.1); i.f("M6.6 -48.4 L11.4 -48.4 L10.4 -46.6 L7.6 -46.6 Z", 0x5A6680); i.glow(9, -46, 10, 0xFFE0A0, 0.75); i.f(oval(9, -46.4, 1.6, 0.9), 0xFFF6DC) }

    /// Xe số có người lái mặc áo mưa. Bánh xe quay vẽ riêng ở (7.5, -5.4) và (33.5, -5.4).
    static let bikeFrame = CGRect(x: -6, y: -40, width: 50, height: 42)
    static func bike(_ i: Ink, _ n: Int, dry: Bool = false) {
        let body: UInt32 = [0xC9302C, 0x1F7A5A, 0x2A5DA8][n], coat: [UInt32] = [[0xFFD94F, 0xE3A71C], [0x57C3E6, 0x2F86B8], [0xF08AB0, 0xC4527F]][n]
        for x in [7.5, 33.5] { i.f(oval(x, -5.4, 5.4, 5.4), 0x14161B); i.f(oval(x, -5.4, 4.2, 4.2), 0x3A414E); i.s(oval(x, -5.4, 4.2, 4.2), 0xC2CAD6, 0.55) }
        i.s("M31 -20 L33.5 -5.4", 0xB9C2CE, 1.3); i.s("M29.6 -8.6 C30 -12 37 -12 38.4 -8.4", body, 1.6); i.s("M8 -5.4 L17 -7.6", 0xAAB3C0, 1.6)
        i.v("M2 -4.6 L16 -5.4 L16 -3.6 L2 -2.6 C1 -2.8 1 -4.4 2 -4.6 Z", [0xE5EBF2, 0x7C8594]); i.v(i.r(15, -9.4, 7, 5.6, 1.4), [0x9BA5B2, 0x4E5663]); for q in 0..<4 { i.l(15.6, -8.4 + Double(q) * 1.2, 21, -8.4 + Double(q) * 1.2, 0x343B47, 0.35) }
        i.v("M27.4 -21.4 C31 -21 32 -17 30.8 -13 C29.6 -9 27 -7.4 23 -7.4 L20 -7.4 C24 -10 26 -15 27.4 -21.4 Z", [body, 0x4A1414]); i.s("M28.4 -20 C29.6 -16 28.4 -11.4 24.4 -8.6", 0xFFFFFF, 0.6, 0.6)
        i.v("M3 -13.6 C8 -15.4 16 -14.6 21 -10.6 L19 -8.4 L8 -8.6 C5 -9.4 3.4 -11.4 3 -13.6 Z", [body, 0x4A1414]); i.f("M2 -15.6 C7 -17.4 14 -16.8 19 -14 L18.4 -12.2 L4 -13.4 Z", 0x1D2027); i.f(i.r(1.2, -12.4, 2.4, 1.8, 0.6), 0xFF4A3A)
        i.s("M31 -20 L28.4 -23.4 L25.4 -22.8", 0x2A2E37, 1); i.v(oval(31.8, -20.6, 1.9, 1.8), [0xFFFFFF, 0xFFE9A0]); i.s(oval(31.8, -20.6, 1.9, 1.8), 0x7C8594, 0.4); i.s("M28.6 -23.4 L27.6 -27", 0x7C8594, 0.5); i.f(oval(27.4, -27.6, 1.3, 0.9), 0xAAB3C0)
        if n == 1 { i.v(i.r(-3, -28, 11.4, 12.4, 1), [0x2FA36A, 0x1B6B45]); i.s(i.r(-3, -28, 11.4, 12.4, 1), 0x0F4029, 0.5); i.f(oval(2.7, -21.8, 3, 3), 0xFFFFFF); i.f("M1 -23.4 L4.6 -21.8 L1 -20.2 L2 -21.8 Z", 0x1B6B45) }
        // Người lái
        i.f(ribbon([(pt(13, -15.6), 2.4), (pt(20.4, -14.8), 2), (pt(21.6, -9.6), 1.4)]), 0x2C3550); i.f("M20.4 -9.6 L25.4 -9.2 L25.4 -7.8 L20.2 -7.8 Z", 0x1A1C22)
        i.f(ribbon([(pt(16, -25), 1.8), (pt(21.6, -22.4), 1.5), (pt(25.8, -22.8), 1)]), coat[1]); i.f(oval(26, -22.8, 1, 1), 0xD9A07A)
        if dry { let q: [UInt32] = [[0xF7F3EE, 0xC4CCD8], [0x34B070, 0x1B6B45], [0xF2B8C8, 0xC8768E]][n]; i.v(ribbon([(pt(12.6, -15.6), 3), (pt(13.6, -21), 3.3), (pt(15.6, -27), 3)]), q); i.f(ribbon([(pt(16, -26), 1.7), (pt(21.4, -22.6), 1.4), (pt(25.4, -22.9), 0.9)]), q[1]); if n == 2 { i.f("M12.6 -31 C10.4 -28 10.6 -23.6 11.8 -20.8 L14.4 -23 L15.4 -29 Z", 0x241610) } } else {
        i.v("M13.4 -29.4 C18 -30.4 20 -26 21.4 -20.4 L24.4 -13.6 L15 -11 C11 -9.6 3 -9.8 -1 -12.4 C3 -14.6 5 -17 7 -21 C8.4 -25 10 -28.6 13.4 -29.4 Z", coat); i.s("M13 -28 C11 -22 8 -15.4 3 -11.6 M16.6 -27 C16.6 -21 15 -15 12.4 -10.6 M18.6 -24 C20 -19 20.4 -15.4 19.8 -12.6", 0x000000, 0.5, 0.18); i.s("M12 -28.4 C9.6 -26 8 -21.6 6 -18.4", 0xFFFFFF, 0.6, 0.55) }
        i.f(oval(17, -31.4, 2.6, 2.9), 0xD9A07A); i.f(oval(18.8, -31.4, 0.35, 0.45), 0x231711); i.f(i.r(16.6, -30.6, 3.4, 2, 0.7), 0xE9F1F7)
        i.v("M12.8 -31.4 C12.4 -36.8 20.4 -37.6 20.8 -32.4 L22 -32 L20.4 -31.6 C17.6 -32.2 15.4 -31.8 14.6 -29.8 Z", [[0x3C8CE0, 0x1F559C], [0xF2F4F7, 0xAAB3C0], [0xF2554A, 0xA8241F]][n]); i.s("M14.4 -34.8 C15.6 -36 17.4 -36 18.6 -35.2", 0xFFFFFF, 0.5, 0.7)
    }
    /// Xích lô trùm bạt.
    static let cycloFrame = CGRect(x: -4, y: -36, width: 50, height: 38)
    static func cyclo(_ i: Ink) {
        for x in [7.0, 32, 37] { i.s(oval(x, -6, 6, 6), 0x15181F, 1.2); i.s(oval(x, -6, 5.2, 5.2), 0xAEB8C6, 0.4); for q in 0..<10 { let a = Double(q) / 10 * .pi; i.l(x - cos(a) * 5, -6 - sin(a) * 5, x + cos(a) * 5, -6 + sin(a) * 5, 0xAEB8C6, 0.2, 0.8) } }
        i.s("M7 -6 L15 -7 L20 -13 L8 -17 L7 -6 M15 -7 L9 -17 M20 -12 L34 -7", 0x3D6FB4, 1.1); i.s("M6 -18 L10 -18", 0x1D2027, 1.6); i.s(oval(15, -7, 2, 2), 0xAEB8C6, 0.6)
        i.v("M21 -8 L40 -8 C42 -8 42 -11 40 -11.4 L27 -13 L24 -24 L21 -24 Z", [0xC63B34, 0x7E1D1C]); i.at(31, -8.6, 0.62) { i.f("M-3 -4 C-3 -11 3 -11 3 -4 L8 -3 L8 0 L-3 0 Z", 0xF7F3EE); i.f(oval(0, -13, 2.2, 2.5), 0xD9A07A); i.f("M-2.4 -12 C-3 -16 2 -16.6 2.4 -14 L-1 -13 L-1 -9 Z", 0x231711) }
        i.v("M20 -25 C22 -33 36 -33 41 -22 L38 -21.4 C34 -27 27 -27 24 -23 Z", [0x2F8F83, 0x1C5B54]); i.f("M38 -21.6 L41 -22 L41 -9 L39 -9 Z", 0xCDE9F2, 0.35); i.s("M24 -23 L22 -9", 0x9AA4B6, 0.6)
        i.f(ribbon([(pt(9, -18), 2), (pt(13.6, -13.6), 1.5), (pt(15.6, -7.6), 1)]), 0x3A4058); i.v("M6 -18 C5 -25 7.6 -28 10.4 -28 C13.6 -27.6 13.4 -21 12 -17.6 Z", [0x6FA8D6, 0x3E72A4]); i.f(ribbon([(pt(10.6, -25.6), 1.4), (pt(16, -22.6), 1), (pt(20.6, -22), 0.8)]), 0x6FA8D6); i.f(oval(11.4, -30.4, 2.1, 2.4), 0xC98F68); nonla(i, 11.4, -31.8, 1)
    }
    /// Xe bánh mì có dù và đèn.
    static let cartFrame = CGRect(x: -20, y: -38, width: 42, height: 40)
    static func cart(_ i: Ink) {
        i.at(-12.6, 0, 0.9) { person(i, 0xE28A3A, 0x2C3146, hat: true) }; i.glow(3, -17, 20, 0xFFC25A, 0.4); i.l(3, -10, 3, -34, 0x9AA4B6, 0.8)
        i.v("M-15 -27 C-11 -36 17 -36 21 -27 Z", [0xE8483E, 0xB0261F]); for (a, b) in [(-9.0, -3.0), (3, 9)] { i.v("M3 -34 L\(a) -27 L\(b) -27 Z", [0xFFFFFF, 0xE6E0D6]) }; for q in 0..<9 { i.f(oval(-13 + Double(q) * 4, -27, 2, 1.2), q % 2 == 0 ? 0xE8483E : 0xFFFFFF) }
        i.f(i.r(-6, -19, 20, 7, 0.6), 0xD8F0F6, 0.5); i.s(i.r(-6, -19, 20, 7, 0.6), 0x9AA4B6, 0.5); for q in 0..<8 { i.v(ribbon([(pt(-4 + Double(q) * 2.3, -14), 1.3), (pt(-2 + Double(q) * 2.3, -15.4), 1.3)]), [0xF2BE6C, 0xB8742C]) }
        i.v(i.r(-7, -12, 22, 9, 1), [0xF2C230, 0xCC8F1C]); i.text("BÁNH MÌ", 4, -7.6, 4, 0xB3261E); for x in [-2.0, 10] { i.f(oval(x, -2.2, 2.4, 2.4), 0x1A1D24); i.s(oval(x, -2.2, 1.5, 1.5), 0xAEB8C6, 0.5) }; i.f(oval(3, -21, 1.2, 1.3), 0xFFF6DC); i.glow(3, -21, 6, 0xFFE9A8, 0.9)
    }

    // MARK: Cà phê

    static let phinFrame = CGRect(x: -34, y: -40, width: 74, height: 44)
    static func phin(_ i: Ink) {
        i.f(oval(1, 0.4, 24, 1.8), 0x1A0C05, 0.35); i.v(oval(0, -0.6, 17, 2.2), [0xFDF8EE, 0xC9BCA4]); i.s(oval(0, -0.8, 13, 1.5), 0x3E6FA0, 0.5)
        let g = SVG.path("M-10 -21 L10 -21 L8.2 -2.4 C8 -1.4 7 -1 6 -1 L-6 -1 C-7 -1 -8 -1.4 -8.2 -2.4 Z"); i.f(g, 0xEAF4F2, 0.45)
        i.clip(g) { i.v(i.r(-11, -14.6, 22, 7), [0x5A2D14, 0x2A1208]); i.v(i.r(-11, -8.4, 22, 3), [0x7A4420, 0xEBD2A2]); i.v(i.r(-11, -6, 22, 6), [0xFBF0D2, 0xE5D0A0]); i.f(oval(0, -14.6, 10, 1), 0x8A5530); for q in 0..<7 { i.f(oval(-7 + Double(q) * 2.2, -14.4, 0.7, 0.35), 0xD9AE78, 0.9) }; i.f(i.r(-8, -20, 1.6, 18, 0.8), 0xFFFFFF, 0.75); i.f(i.r(5.8, -20, 0.8, 17, 0.4), 0xFFFFFF, 0.45) }
        i.s(g, 0xFFFFFF, 0.6, 0.85); i.s(oval(0, -21, 10, 1), 0xFFFFFF, 0.5, 0.8)
        i.v(i.r(-13, -23.6, 26, 1.8, 0.9), [0xF4F7F9, 0x8C959C]); for q in 0..<9 { i.f(oval(-9 + Double(q) * 2.25, -22.8, 0.3, 0.3), 0x4A5258) }
        i.v("M-8.4 -34 L8.4 -34 L7.6 -23.6 L-7.6 -23.6 Z", [0xE9EEF1, 0xFFFFFF, 0x7E888F], across: true); for q in 0..<4 { i.l(-8 + Double(q) * 0.1, -32 + Double(q) * 2.2, 8 - Double(q) * 0.1, -32 + Double(q) * 2.2, 0x59636A, 0.3, 0.7) }
        i.s("M8.2 -32 C13 -32 13 -26 7.9 -26", 0xAEB7BD, 1.1); i.v(i.r(-9.6, -35.6, 19.2, 1.9, 0.9), [0xFFFFFF, 0x8C959C]); i.f(oval(0, -36.6, 1.7, 1.4), 0x5E686F); i.f(oval(-0.5, -37, 0.5, 0.4), 0xFFFFFF)
        i.v("M13 -1.4 L30 -3.4 L30 -2.4 L13 -0.4 Z", [0xF4F7F9, 0x8C959C]); i.v(oval(32.4, -3.2, 3.4, 1.4), [0xFFFFFF, 0x9AA3AA]); i.v(i.r(-31, -4, 7, 4, 0.6), [0xFFFFFF, 0xDAD2C4]); i.v(i.r(-29, -7.4, 6, 3.8, 0.6), [0xFFFFFF, 0xDAD2C4])
    }
    static let paperFrame = CGRect(x: -30, y: -20, width: 62, height: 22)
    static func paper(_ i: Ink) { // báo gấp, kính, lọ hoa cúc
        i.v("M-28 0 L-26 -3.4 L14 -3.4 L16 0 Z", [0xF4EFE2, 0xD6CDB8]); i.s("M-26.6 -2.2 L15 -2.2 M-27.2 -1.1 L15.6 -1.1", 0x9A8F7A, 0.35); i.f("M-26 -3.4 L14 -3.4 L12.6 -4.6 L-24 -4.6 Z", 0xFBF8EF); i.text("TIN SÁNG", -6, -2.6, 2.6, 0x4A3A2A)
        i.s(oval(-12, -6.6, 3, 2.2), 0x2A1E18, 0.7); i.s(oval(-4.6, -6.6, 3, 2.2), 0x2A1E18, 0.7); i.f(oval(-12, -6.6, 3, 2.2), 0xCFE6EE, 0.45); i.f(oval(-4.6, -6.6, 3, 2.2), 0xCFE6EE, 0.45); i.s("M-9 -7 Q-8.3 -7.8 -7.6 -7 M-1.6 -7 L5 -5.4", 0x2A1E18, 0.6)
        i.v("M21 0 L20 -6 C20 -7 21.6 -7.4 21.6 -8.6 L26.4 -8.6 C26.4 -7.4 28 -7 28 -6 L27 0 Z", [0x7FB6C9, 0x3E7389]); for (x, y) in [(20.0, -13.0), (24, -15.6), (28, -12.6)] { i.s("M24 -8 Q\((x + 24) / 2) \(y + 5) \(x) \(y)", 0x4C8A44, 0.6); for q in 0..<10 { let a = Double(q) / 10 * 2 * .pi; i.f(oval(x + cos(a) * 1.9, y + sin(a) * 1.7, 0.9, 0.7), q % 2 == 0 ? 0xFFFFFF : 0xF2EDE0) }; i.f(oval(x, y, 1, 0.95), 0xF2B632) } }

    // MARK: Bể cá

    /// Thân cá, vây lưng; đuôi vẽ sống. Dài khoảng 26, mặt sang phải.
    static let fishFrame = CGRect(x: -14, y: -13, width: 30, height: 26)
    static func fish(_ i: Ink, _ n: Int) {
        let P: [(UInt32, UInt32, UInt32)] = [(0xFFA63D, 0xF0641E, 0xFFE0A8), (0xFFFBF2, 0xEDE2D2, 0xFFFFFF), (0xFFD25E, 0xF09A24, 0xFFF2C4), (0x3F57A8, 0x232B5C, 0x7FA0F0), (0xF2664A, 0xB8322A, 0xFFC2A8), (0xF2F2E2, 0xC9CDC4, 0xFFFFFF)][n...n].first.map { [$0] } ?? [], (a, b, hi) = P[0]
        let tall = n == 5
        i.v(tall ? "M5 -5 C1 -14 -6 -13 -8 -11 C-6 -8 -6 -5 -5 -2 Z" : "M5 -5 C2 -10.4 -4 -11 -8 -8.4 C-7 -6 -6.4 -4 -6 -2.6 Z", [hi, b]); for q in 0..<6 { i.l(3.4 - Double(q) * 1.7, -4.6, 1.6 - Double(q) * 1.6, -8.4 - (tall ? 1.6 : 0), 0xFFFFFF, 0.25, 0.6) }
        i.v(tall ? "M2 5 C0 13 -6 12.6 -7.6 10.6 C-6 8 -5.6 4 -5 2 Z" : "M0 5 C-1 8.4 -4 9 -6.4 7.8 C-6 6 -5.6 4.4 -5.4 3 Z", [b, hi])
        let h = tall ? 1.35 : n == 3 ? 0.88 : 1.0, body = SVG.path("M12.4 0.4 C10.6 -4.4 5 -6.2 -0.4 -5.6 C-5.4 -5 -8.4 -2.4 -10.4 0 C-8.4 2.6 -5.4 5.4 0 5.8 C5.4 6 10.8 4.6 12.4 0.4 Z").applying(.init(scaleX: 1, y: h)); i.v(body, [a, a, hi])
        i.clip(body) {
            switch n { case 1: for (x, y, r) in [(4.0, -4.0, 4.4), (-4, -3, 3.4), (9, 1, 2)] { i.f(oval(x, y, r, r * 0.8), 0xF0562A) }; i.f(oval(-1, -5, 2, 1.4), 0x2A2222); case 5: for (x, w) in [(6.8, 1.3), (1.4, 1.6), (-4.6, 1.4)] { i.s("M\(x) -9 Q\(x + 1) 0 \(x - 0.6) 9", 0x2B2F38, w) }; case 4: i.f(i.r(-12, 0.4, 20, 9), 0xFFE6D6, 0.65); default: break }
            for r in -4...4 { for q in 0..<9 { let x = -9 + Double(q) * 1.8 + (r % 2 == 0 ? 0 : 0.9), y = Double(r) * 1.35; if x < 5.6 { i.s(Path { $0.addArc(center: pt(x, y), radius: 0.95, startAngle: .degrees(-70), endAngle: .degrees(70), clockwise: false) }, b, 0.28, 0.75) } } }
            i.v(i.r(-12, -9, 26, 6), [0xFFFFFF, 0xFFFFFF], [0.4, 0]); i.v(i.r(-12, 2, 26, 7), [0x000000, 0x000000], [0, 0.22]); i.s("M6.6 -4.6 C5 -1.6 5 2 6.8 4.8", b, 0.6, 0.9) }
        i.s(body, b, 0.35, 0.8); i.f(oval(9, -1.2, 1.55, 1.55), 0xFFFFFF); i.f(oval(9.2, -1.2, 1, 1), 0x15110F); i.f(oval(9.6, -1.6, 0.35, 0.35), 0xFFFFFF); i.s("M12.2 1 C11.4 1.8 10.8 1.9 10.2 1.7", b, 0.5)
    }
    static let reefFrame = CGRect(x: -60, y: -44, width: 120, height: 48)
    static func reef(_ i: Ink, _ s: Int) {
        for (x, w, h) in [(-20.0, 17.0, 17.0), (2, 14, 25), (18, 13, 13)] { let p = smooth([pt(x - w, 3), pt(x - w * 0.9, -h * 0.5), pt(x - w * 0.3, -h * 0.96), pt(x + w * 0.3, -h), pt(x + w * 0.85, -h * 0.5), pt(x + w, 3)]); i.v(p, [0x8C9AA0, 0x46565E]); i.clip(p) { for j in 0..<26 { let a = x - w + 2 * w * hash(j, s), y = -h * hash(j, s + 1); i.f(oval(a, y, 2.2, 1), j % 2 == 0 ? 0xB4C2C4 : 0x34444C, 0.4) }; for j in 0..<30 { i.f(oval(x - w + 2 * w * hash(j, s + 3), -h * (0.8 + 0.2 * hash(j, s + 4)), 1.7, 1), 0x5C9A5E, 0.9) } } }
        // San hô cành và san hô quạt
        func branch(_ a: P, _ d: Double, _ L: Double, _ w: Double, _ c: UInt32, _ n: Int, _ q: Int) { let e = a + dir(d) * L; i.l(a.x, a.y, e.x, e.y, c, w); i.f(oval(e.x, e.y, w * 0.6, w * 0.6), c); if n > 0 { branch(e, d + 0.35 + 0.3 * hash(n, q), L * 0.74, w * 0.78, c, n - 1, q + 1); branch(e, d - 0.35 - 0.3 * hash(n, q + 1), L * 0.74, w * 0.78, c, n - 1, q + 2) } }
        branch(pt(-34, 2), 1.7, 8.4, 2.2, 0xF07A8A, 3, s); branch(pt(36, 2), 1.45, 7.4, 2, 0xF2A24C, 3, s + 5); branch(pt(6, -23), 1.6, 4, 1.2, 0xC47FE0, 2, s + 9)
        for j in 0..<7 { let x = -8 + Double(j) * 1.5; i.v(i.r(x, -7 - 4 * hash(j, s), 1.2, 8, 0.6), [0xFFE08A, 0xD98A3A]) }
        i.v("M46 2 C44 -3 48 -7 52 -6 C56 -5.6 57 -1 55 2 Z", [0xF6D3B4, 0xC98A66]); for j in 0..<5 { i.s("M\(47 + Double(j) * 1.9) 1.6 Q\(49 + Double(j) * 0.8) -3 51.6 -5.6", 0x9A5E40, 0.35) }
        i.f(smooth((0..<10).map { let a = Double($0) / 10 * 2 * .pi - 1.57, r = $0 % 2 == 0 ? 4.0 : 1.7; return pt(-50 + cos(a) * r, -0.6 + sin(a) * r * 0.62) }), 0xF2704A)
    }

    // MARK: Giáng sinh

    static let pineFrame = CGRect(x: -20, y: -54, width: 40, height: 56)
    static func pine(_ i: Ink, _ s: Int) {
        i.v(i.r(-1.8, -6, 3.6, 7), [0x7A5136, 0x4A2E1C])
        for r in stride(from: 5, through: 0, by: -1) { let u = Double(r) / 6, y = -4 - 40 * (1 - u) * 0.86 + 0, W = 4.4 + 13.6 * u; _ = y
            let yb = -5 - (5 - Double(r)) * 7.2, yt = yb - 12; var p = Path(); p.move(to: pt(0, yt)); p.addQuadCurve(to: pt(W, yb), control: pt(W * 0.28, yb - 5)); let n = 6; for j in 0..<n { let x1 = W - 2 * W * Double(j + 1) / Double(n), m = (W - 2 * W * Double(j) / Double(n) + x1) / 2; p.addQuadCurve(to: pt(x1, yb), control: pt(m, yb + 2.6)) }; p.addQuadCurve(to: pt(0, yt), control: pt(-W * 0.28, yb - 5)); p.closeSubpath()
            i.v(p, [0x3E9560, 0x1B5638]); i.clip(p) { for j in 0..<44 { let x = W * (hash(j, s + r) * 2 - 1), yy = yt + 12 * hash(j, s + r + 9); i.l(x, yy, x + x * 0.09, yy + 2, j % 2 == 0 ? 0x6CC088 : 0x123F28, 0.35, 0.7) } }
            for d in [-1.0, 1] { i.f(ribbon([(pt(d * W * 0.98, yb - 0.4), 0.5), (pt(d * W * 0.62, yb - 3), 1.2), (pt(d * W * 0.24, yb - 6.6), 0.4)]), 0xFFFFFF, 0.92) } }
        for r in 0..<5 { let y = -7 - Double(r) * 7.2, W = 13.4 - Double(r) * 2.5; i.s("M\(-W) \(y - 1) Q0 \(y + 3) \(W) \(y - 3)", 0xF2C94C, 0.55); for j in 0..<3 { let x = W * (-0.7 + 0.7 * Double(j)) + (r % 2 == 0 ? 0 : 1.6), c: UInt32 = [0xE5383B, 0xF2C94C, 0x4FA3E0, 0xF078A8][(j + r + s) % 4]; i.f(oval(x, y + 1, 1.3, 1.3), c); i.f(oval(x - 0.4, y + 0.6, 0.4, 0.4), 0xFFFFFF, 0.9) } }
        i.glow(0, -50, 8, 0xFFD15C, 0.75); i.f(poly((0..<10).map { let a = Double($0) / 10 * 2 * .pi - 1.5708, r = $0 % 2 == 0 ? 3.1 : 1.3; return (cos(a) * r, -50 + sin(a) * r) }), 0xFFD84A)
    }
    static let cabinFrame = CGRect(x: -34, y: -46, width: 68, height: 48)
    static func cabin(_ i: Ink) {
        i.v(i.r(12, -40, 6, 16), [0xA0523C, 0x6E3426]); i.f(i.r(11, -41.4, 8, 2.4, 1), 0xFFFFFF)
        for j in 0..<7 { i.v(i.r(-22, -18.4 + Double(j) * 2.7, 44, 2.7, 1.2), [0xB27A4A, 0x7A4A28]) }; for j in 0..<7 { for x in [-22.0, 22] { i.f(oval(x, -17 + Double(j) * 2.7, 1.5, 1.3), 0xD9A873); i.s(oval(x, -17 + Double(j) * 2.7, 0.7, 0.6), 0x7A4A28, 0.3) } }
        i.v("M-22 -18 L0 -36 L22 -18 Z", [0xA66C3E, 0x7A4A28]); i.f(oval(0, -24, 3, 3), 0xFFE08A); i.s(oval(0, -24, 3, 3), 0x5A3218, 0.8); i.l(-3, -24, 3, -24, 0x5A3218, 0.5); i.l(0, -27, 0, -21, 0x5A3218, 0.5)
        for x in [-15.0, 11] { i.glow(x + 3, -10, 12, 0xFFCF6E, 0.6); i.v(i.r(x - 2, -14, 8, 7.4, 0.5), [0xFFF0B0, 0xF7B84A]); i.s(i.r(x - 2, -14, 8, 7.4, 0.5), 0x5A3218, 0.8); i.l(x + 2, -14, x + 2, -6.6, 0x5A3218, 0.6); i.l(x - 2, -10.4, x + 6, -10.4, 0x5A3218, 0.6); i.f(i.r(x - 2.6, -6.6, 9.2, 1.4, 0.6), 0xFFFFFF) }
        i.v(i.r(-4, -13.4, 8, 14, 0.8), [0xC2362F, 0x861F1D]); i.f(oval(2.4, -6, 0.5, 0.5), 0xF2C94C); i.s(oval(0, -9, 2.1, 2.1), 0x2F845B, 1.3); i.f(oval(0, -6.9, 0.8, 0.6), 0xF2C94C)
        i.v("M-29 -14.6 C-28 -18 -4 -38 0 -39.4 C4 -38 28 -18 29 -14.6 C27 -13 25.6 -14.6 24 -16.6 C20 -14.4 18.6 -19 15 -21 C12 -22 11 -26 7 -27 L0 -33 L-7 -27 C-10 -25 -12 -22 -15 -20.6 C-18 -19.6 -20 -15 -24 -16.6 C-25.6 -14.6 -27 -13 -29 -14.6 Z", [0xFFFFFF, 0xD3E2EE]); for (x, y) in [(-24.0, -15.0), (-16, -20), (16, -20), (24, -15)] { i.v("M\(x - 0.7) \(y) L\(x + 0.7) \(y) L\(x) \(y + 4) Z", [0xE8F4FC, 0xB4D2E6]) }
    }
    static let snowmanFrame = CGRect(x: -14, y: -34, width: 28, height: 36)
    static func snowman(_ i: Ink) {
        for (y, r) in [(-6.0, 7.6), (-16.4, 5.6), (-24.6, 4.3)] { let p = oval(0, y, r, r * 0.95); i.v(p, [0xFFFFFF, 0xC9DAE8]); i.clip(p) { i.s(p, 0x8FAEC6, 1, 0.5) } }
        i.s("M-5 -17 L-11 -21.6 M-9 -20 L-11.4 -19 M5 -17 L11 -20 M9.4 -19.2 L11 -17.4", 0x6B4A30, 0.8); for y in [-18.4, -15.4, -7.6] { i.f(oval(0.8, y, 0.65, 0.65), 0x24262B) }
        i.v("M-4.6 -21.6 C-2 -19.8 2 -19.8 4.6 -21.6 L4.4 -19.6 C2 -18.2 -2 -18.2 -4.4 -19.6 Z", [0xE5383B, 0xA81F24]); i.v("M2 -19.4 L4.6 -19.8 L5.6 -12.4 L3 -12 Z", [0xE5383B, 0xA81F24]); i.l(3.2, -14.6, 5.2, -14.8, 0xFFFFFF, 0.6)
        for x in [-1.0, 1.9] { i.f(oval(x, -25.8, 0.6, 0.7), 0x24262B) }; i.v("M0.6 -24.6 L6.6 -23.8 L0.6 -23.2 Z", [0xFFA64A, 0xE2701E]); i.s("M-1.4 -22.4 C-0.4 -21.8 1.4 -21.8 2.4 -22.6", 0x24262B, 0.45); nonla(i, 0, -27.6, 1.25)
    }
    static let giftFrame = CGRect(x: -14, y: -16, width: 28, height: 18)
    static func gifts(_ i: Ink) { for (x, w, h, a, b) in [(-11.0, 10.0, 8.0, UInt32(0x2F845B), UInt32(0xF2C94C)), (-2, 12, 11, 0xE5383B, 0xFFFFFF), (5, 7, 5.4, 0x4FA3E0, 0xF2C94C)] { i.v(i.r(x, -h, w, h + 0.6, 0.5), [a, a]); i.f(i.r(x + w * 0.6, -h, w * 0.4, h + 0.6), 0x000000, 0.12); i.f(i.r(x + w / 2 - 0.8, -h, 1.6, h + 0.6), b); i.f(i.r(x, -h * 0.55, w, 1.4), b); i.s(oval(x + w / 2 - 1.7, -h - 1.2, 1.7, 1.1), b, 0.8); i.s(oval(x + w / 2 + 1.7, -h - 1.2, 1.7, 1.1), b, 0.8) } }

    // MARK: Sa Pa

    static let stiltFrame = CGRect(x: -26, y: -32, width: 52, height: 36)
    static func stilt(_ i: Ink) {
        for x in [-15.0, -7, 1, 9, 15] { i.v(i.r(x - 0.7, -8, 1.4, 11), [0x7A5434, 0x3F2A1A]) }; i.l(-15, -4, 15, -4, 0x5A3E26, 0.6); for (x, c) in [(-11.0, UInt32(0x3A2E26)), (4, 0x6B4A30)] { i.f(oval(x, 0, 3, 2), c); i.f(oval(x + 2.8, -1, 1.2, 1.1), c) }
        i.v(i.r(-17, -17, 34, 9), [0xA87848, 0x7A5230]); for j in 0..<17 { i.l(-16.4 + Double(j) * 2.05, -17, -16.4 + Double(j) * 2.05, -8, 0x4E331C, 0.35) }; i.f(i.r(-19, -8.6, 38, 1.4), 0x8A6238); for j in 0..<13 { i.l(-18.4 + Double(j) * 3.05, -12, -18.4 + Double(j) * 3.05, -8.4, 0xC79A62, 0.4) }; i.l(-19, -12, 19, -12, 0xC79A62, 0.6)
        i.f(i.r(-3, -16, 5, 7.6), 0x2A1A10); for x in [-13.0, 7] { i.v(i.r(x, -15.6, 5, 3), [0xFFE3A0, 0xF0A848]) }
        let r = SVG.path("M-24 -14 C-19 -17 -13 -24 -10 -30 L10 -30 C13 -24 19 -17 24 -14 Z"); i.v(r, [0xB59B6A, 0x75603C]); i.clip(r) { for j in 0..<150 { let x = -24 + 48 * hash(j, 1), y = -31 + 16 * hash(j, 2); i.l(x, y, x + x * 0.05, y + 2.6, j % 2 == 0 ? 0xDCC592 : 0x4E3E25, 0.35, 0.65) } }; i.v(i.r(-11, -31.2, 22, 2, 1), [0xD9C08A, 0x8A7248])
        i.l(18, -8, 23, 3, 0x6B4A2E, 0.8); i.l(20.4, -8, 25.4, 3, 0x6B4A2E, 0.8); for j in 0..<5 { i.l(18.6 + Double(j), -6 + Double(j) * 2, 21 + Double(j), -6 + Double(j) * 2, 0x6B4A2E, 0.6) }
    }
    static let hmongFrame = CGRect(x: -9, y: -28, width: 18, height: 30)
    static func hmong(_ i: Ink, _ n: Int) { // áo chàm thêu, váy xếp, gùi
        i.v("M-6.6 -18.6 L-1.4 -18.6 L-2 -10.4 L-5.6 -10.4 Z", [0xC49A5C, 0x7D5A30]); for j in 0..<3 { i.l(-6.4, -17 + Double(j) * 2.4, -1.6, -17 + Double(j) * 2.4, 0x5A3E1E, 0.35) }; for j in 0..<5 { i.f(oval(-5.8 + Double(j) * 0.95, -19 - 0.8 * hash(j, n), 1, 0.9), [0x5CA04A, 0x7DBB55][j % 2]) }
        i.f(i.r(-1.9, -4, 1.6, 4), 0x1E2440); i.f(i.r(0.6, -4, 1.6, 4), 0x1E2440); i.f(oval(-0.8, -0.3, 1.5, 0.6), 0x3A2A20); i.f(oval(2, -0.3, 1.5, 0.6), 0x3A2A20)
        let sk = SVG.path("M-2.6 -11.6 L2.8 -11.6 L5 -3 L-4.6 -3 Z"); i.f(sk, 0x23305E); i.clip(sk) { for j in 0..<9 { i.l(-2.4 + Double(j) * 0.6, -12, -4.4 + Double(j) * 1.15, -3, 0x101836, 0.3) }; i.f(i.r(-6, -5.6, 12, 1), 0xE5383B); i.f(i.r(-6, -4.4, 12, 0.6), 0xF2C94C); i.f(i.r(-6, -7.2, 12, 0.6), 0x4FC0C8) }
        i.f("M-2.6 -18.6 C-2 -19.8 2 -19.8 2.6 -18.6 L2.8 -11 L-2.6 -11 Z", 0x2B3A70); i.f(i.r(-2.6, -12.4, 5.4, 1.2), 0xE5383B); i.s("M0 -19 L1.2 -12.4", 0xF2C94C, 0.6); i.f(ribbon([(pt(1.4, -18), 1), (pt(3.4, -15), 0.9), (pt(4.6, -13), 0.7)]), 0x2B3A70); i.f(oval(3.6, -14.8, 1, 0.5), 0xE5383B); i.s(oval(0.7, -18.6, 1.3, 0.9), 0xE3E9EE, 0.4)
        i.f(oval(0.5, -22, 2, 2.4), 0xD9A07A); i.f(oval(1.7, -22, 0.28, 0.35), 0x231711); i.f("M-2.2 -22.6 C-2.2 -27.4 3 -27.4 3 -23 C1.4 -24 -0.6 -23.8 -2.2 -22.6 Z", n % 2 == 0 ? 0xC2274E : 0x1E2440); i.s("M-2 -23.6 C-0.6 -24.8 1.6 -24.8 2.9 -23.8", 0xF2C94C, 0.5)
    }
}
