import Foundation

/// Tests/run.sh Tests/SwitcherLayoutTests.swift. Pure geometry, no windows or preferences.
@main enum SwitcherLayoutTests {
    static func main() {
        let native = SwitcherLayout(count: 5, appearance: .init(), maxWidth: 1440)
        precondition(native.size == CGSize(width: 712, height: 176))
        for i in 0..<5 {
            precondition(native.frame(at: i) == CGRect(x: 24 + 134 * i, y: 14, width: 128, height: 128))
        }

        var previous = CGSize.zero
        for points in 56...128 {
            var options = SwitcherAppearance(iconSize: Double(points), magnify: 2)
            let layout = SwitcherLayout(count: 5, appearance: options, maxWidth: 1440)
            precondition(layout.size.width > previous.width && layout.size.height > previous.height)
            previous = layout.size
            let target = layout.frame(at: 2)
            precondition(target.width == CGFloat(points) && target.midX == layout.size.width / 2)
            precondition(layout.size.height - target.maxY == 34, "Missing room for the app name")
            options.magnifyOn = false
            let uniform = SwitcherLayout(count: 5, appearance: options, maxWidth: 1440)
            precondition(uniform.size == layout.size && uniform.frame(at: 2) == target)
            options.showLabels = false
            let compact = SwitcherLayout(count: 5, appearance: options, maxWidth: 1440)
            precondition(compact.size.height < layout.size.height && compact.size.width == layout.size.width)
            precondition(compact.frame(at: 2).midY == compact.size.height / 2)
        }
        print("Passed native switcher dimensions, every slider size, magnification and label spacing.")

        for count in [1, 2, 5, 14, 42] {
            for width: CGFloat in [320, 743.5, 1440] {
                for labels in [true, false] {
                    let options = SwitcherAppearance(iconSize: 113, magnify: 2, showLabels: labels)
                    let layout = SwitcherLayout(count: count, appearance: options, maxWidth: width)
                    precondition(layout.size.width > 0 && layout.size.width <= width)
                    checkTargets(layout, count: count)
                }
            }
        }
        for (count, width) in [(0, 640), (2, 0)] {
            let empty = SwitcherLayout(count: count, appearance: .init(), maxWidth: CGFloat(width))
            precondition(empty.size == .zero && empty.index(at: .zero) == nil)
        }
        print("Passed single and crowded rows, continuous hit targets, margins and empty layouts.")
    }

    private static func checkTargets(_ layout: SwitcherLayout, count: Int) {
        let first = layout.frame(at: 0), last = layout.frame(at: count - 1)
        precondition(first.minX > 0 && last.maxX < layout.size.width)
        precondition(abs(first.minX - (layout.size.width - last.maxX)) < 0.001)
        for i in 0..<count {
            let frame = layout.frame(at: i)
            precondition(frame.width > 0 && frame.width == frame.height && frame.minY == first.minY)
            precondition(frame.minY > 0 && frame.maxY < layout.size.height)
            precondition(layout.index(at: CGPoint(x: frame.midX, y: frame.midY)) == i)
            if i > 0 {
                let left = layout.frame(at: i - 1)
                let gap = frame.minX - left.maxX
                precondition(gap > 0 && gap <= 6)
                for fraction: CGFloat in [0, 0.25, 0.5, 0.75, 1] {
                    let point = CGPoint(x: left.maxX + gap * fraction, y: frame.midY)
                    let hit = layout.index(at: point)
                    if fraction == 0.5 { precondition(hit == i - 1 || hit == i) }
                    else { precondition(hit == (fraction < 0.5 ? i - 1 : i)) }
                }
            }
        }
        for x in [-1, first.minX - 0.1, last.maxX, layout.size.width + 1] {
            precondition(layout.index(at: CGPoint(x: x, y: first.midY)) == nil)
        }
        for y in [-1, first.minY - 0.1, first.maxY, layout.size.height + 1] {
            precondition(layout.index(at: CGPoint(x: first.midX, y: y)) == nil)
        }
    }
}
