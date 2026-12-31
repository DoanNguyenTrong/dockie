import AppKit
import SwiftUI

/// Độ lệch tạm của một ô so với chỗ thật. Khi đổi thứ tự, ô nhảy ngay về chỗ mới trong tính toán, còn hình thì trượt theo lò xo.
struct Slip: Equatable {
    var x = 0.0, v = 0.0            // lệch ngang và vận tốc
    var grow = 1.0, gv = 0.0        // hiện ra từ 0 tới 1
    var press = 0.0, pv = 0.0       // lún xuống lúc vừa đáp
    var resting: Bool { abs(x) < 0.15 && abs(v) < 4 && abs(grow - 1) < 0.004 && abs(gv) < 0.05 && abs(press) < 0.004 && abs(pv) < 0.05 }
    /// Đang trượt thì nhấc nhẹ và nghiêng theo hướng đi.
    var lift: Double { 5 * (1 - exp(-abs(v) / 240)) }
    var tilt: Double { (v / 75).clamped(-7, 7) }
    var sx: Double { max(0.01, grow) * (1 + 0.55 * press) }
    var sy: Double { max(0.01, grow) * (1 - press) }
    mutating func step(_ dt: Double) {
        v += (-430 * x - 28 * v) * dt; x += v * dt
        gv += (420 * (1 - grow) - 26 * gv) * dt; grow += gv * dt
        pv += (-520 * press - 22 * pv) * dt; press += pv * dt
    }
}

/// Biểu tượng đang cầm trên tay, hoặc đang bay về chỗ sau khi thả.
struct Lifted: Equatable {
    enum Mode { case held, landing, leaving }
    var path: String, x: Double, y: Double, size: Double
    var vx = 0.0, vy = 0.0, vs = 0.0, alpha = 1.0, mode = Mode.held
    var tilt: Double { (vx / 90).clamped(-14, 14) }
    mutating func step(_ dt: Double, to p: CGPoint, size s: Double) {
        let (a, b) = mode == .held ? (1500.0, 68.0) : (420, 34)
        vx += ((p.x - x) * a - vx * b) * dt; x += vx * dt
        vy += ((p.y - y) * a - vy * b) * dt; y += vy * dt
        vs += ((s - size) * 420 - vs * 28) * dt; size += vs * dt
    }
}

struct Gone: Identifiable, Equatable { var slot: Slot; var u = 1.0; var id: String { slot.id } }
