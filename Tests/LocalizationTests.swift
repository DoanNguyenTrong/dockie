import Foundation
import Observation
import os

@main enum LocalizationTests {
    @MainActor static func main() throws {
        precondition(ProcessInfo.processInfo.environment["BEN_HOME"] != nil, "Use Tests/run.sh")
        let disk = Store.dir.appendingPathComponent("config.json")
        precondition(!FileManager.default.fileExists(atPath: disk.path))
        let starter = Workspace(name: "Hằng ngày", defaultNameEN: "Everyday", symbol: "sun.max",
                                apps: [], folders: [], widgets: [.clock])
        var config = Config()
        config.workspaces = [starter]
        config.current = starter.id
        try JSONEncoder().encode(config).write(to: disk)

        let store = Store.shared
        precondition(store.config.language == .vi)
        // Hold the same values across switches to catch stale text in cached models.
        let theme = Theme.all[.ben]!
        let themes = Theme.list
        let notes = themes.map(\.note)
        let weather = Weather.Day(id: 0, weekday: 2, lo: 1, hi: 3, code: 4, rain: 0)
        let event = Agenda.Item(id: "example", eventTitle: nil, start: Date(),
                                end: Date().addingTimeInterval(500), allDay: true, color: .black)
        let game = Pets.Mood.playing(.hide)
        func labels() -> [String] {
            [theme.name, ThemeGroup.lichsu.title, weather.label, event.title, VN.when(event), game.title,
             store.ws.displayName, VN.weekday(2), VN.month(12), ClockPanel.offsetLabel(-1.5),
             SystemStats.bytes(1_500_000), ClockPanel.name("Asia/Shanghai"), WidgetKind.clipboard.title]
        }
        let vietnamese = labels()
        precondition(vietnamese == [
            "Bến sông", "Lịch sử Việt Nam", "Hôm nay", "Không tên", "Cả ngày", "Trốn tìm",
            "Hằng ngày", "T2", "Tháng 12", "Chậm hơn 1,5 giờ", "1,5 MB", "Thượng Hải", "Bảng nhớ tạm"
        ], "\(vietnamese)")

        let observed = OSAllocatedUnfairLock(initialState: false)
        _ = withObservationTracking { theme.name } onChange: { observed.withLock { $0 = true } }
        store.config.language = .en
        precondition(observed.withLock { $0 })
        let english = labels()
        precondition(english == [
            "Riverbank", "Vietnamese History", "Today", "Untitled", "All day", "Hide and Seek",
            "Everyday", "Mon", "December", "1.5 hours behind", "1.5 MB", "Shanghai", "Clipboard"
        ], "\(english)")
        precondition(ClockPanel.offsetLabel(1) == "1 hour ahead")
        precondition(themes.count == ThemeID.allCases.count)
        precondition(zip(notes, themes.map(\.note)).allSatisfy { $0 != $1 && !$1.isEmpty })

        store.saveNow()
        precondition(Store().config.language == .en)
        store.config.language = .vi
        precondition(labels() == vietnamese)
        precondition(themes.map(\.note) == notes)
        store.ws.displayName = "My Studio"
        store.config.language = .en
        precondition(store.ws.displayName == "My Studio")
        print("Passed live language switching, persistence, workspace names and \(themes.count) cached themes.")
    }
}
