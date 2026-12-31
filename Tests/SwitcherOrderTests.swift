import Foundation

/// Tests/run.sh Tests/SwitcherOrderTests.swift. Synthetic process identifiers only.
@main enum SwitcherOrderTests {
    static func main() {
        let running: [pid_t] = [1, 2, 3, 4, 5, 6]
        let windows: [pid_t] = [99, 4, 2, 4, 5, 1]

        let initial = SwitcherOrder.rankedPIDs(running: running, front: 1, recent: [], windows: windows)
        precondition(initial == [1, 4, 2, 5, 3, 6], "Front app, window order and windowless apps")

        let active = SwitcherOrder.rankedPIDs(running: running, front: 5, recent: [6, 3, 5, 3, 99], windows: windows)
        precondition(active == [5, 6, 3, 4, 2, 1], "Activation order must outrank window order")

        let changed = SwitcherOrder.rankedPIDs(running: [1, 2, 5, 6, 7], front: 99, recent: active, windows: windows)
        precondition(changed == [5, 6, 2, 1, 7], "Keep seeded order, discard exited apps and include launches")
        precondition(SwitcherOrder.rankedPIDs(running: [3, 2], front: nil, recent: [], windows: []) == [3, 2])
        precondition(SwitcherOrder.rankedPIDs(running: [], front: 1, recent: active, windows: windows).isEmpty)
        print("Passed switcher ordering, duplicate windows, launches and removals.")
    }
}
