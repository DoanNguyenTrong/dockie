import Foundation

/// Icon targets in the themed body's top-left coordinates, before the skyline and panel padding.
struct SwitcherLayout {
    let size: CGSize
    private let count: Int
    private let first: CGRect
    private let stride: CGFloat

    init(count: Int, appearance: SwitcherAppearance, maxWidth: CGFloat) {
        guard count > 0, maxWidth > 0 else {
            self.count = 0
            size = .zero
            first = .zero
            stride = 0
            return
        }
        self.count = count
        // The largest row has 24 pt side margins, 128 pt targets and 6 pt gaps.
        // Shrink all three together on crowded screens. Magnification only shrinks
        // inactive icons, so changing selection never moves the hit targets.
        let nativeWidth = 48 + 128 * CGFloat(count) + 6 * CGFloat(count - 1)
        let requested = min(128, max(56, CGFloat(appearance.iconSize))) / 128
        let width = min(maxWidth, nativeWidth * requested)
        let scale = width / nativeWidth
        let side = 128 * scale
        let top = max(8, 14 * scale)
        stride = 134 * scale
        first = CGRect(x: 24 * scale, y: top, width: side, height: side)
        // Keep the label at its normal font size even when the row has to shrink.
        size = CGSize(width: width, height: top + side + (appearance.showLabels ? 34 : top))
    }

    func frame(at index: Int) -> CGRect {
        guard index >= 0, index < count else { return .zero }
        return first.offsetBy(dx: CGFloat(index) * stride, dy: 0)
    }

    func index(at point: CGPoint) -> Int? {
        guard count > 0, stride > 0,
              point.y >= first.minY, point.y < first.maxY,
              point.x >= first.minX, point.x < frame(at: count - 1).maxX else { return nil }
        // Bisect the gap so the pointer can move between neighbors without losing focus.
        let halfGap = (stride - first.width) / 2
        return Int((point.x - first.minX + halfGap) / stride)
    }
}
