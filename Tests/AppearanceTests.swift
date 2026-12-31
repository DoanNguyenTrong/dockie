import Foundation

/// Tests/run.sh Tests/AppearanceTests.swift. Exercise Store migration in a disposable profile.
@main @MainActor enum AppearanceTests {
    static func main() throws {
        guard ProcessInfo.processInfo.environment["BEN_HOME"] != nil else { fatalError("Use Tests/run.sh") }
        let disk = Store.dir.appendingPathComponent("config.json")
        precondition(!FileManager.default.fileExists(atPath: disk.path))

        // Include a synthetic workspace so migration never reads the user's macOS Dock.
        var old: [String: Any] = [
            "current": "demo", "workspaces": [
                ["id": "demo", "name": "Demo", "symbol": "star", "apps": [], "folders": [], "widgets": ["clock"]]
            ],
            "theme": "hanoi", "iconSize": 44, "magnifyOn": false, "showBoat": false,
            "showLabels": false, "badges": false, "dockEnabled": false, "quickAccessEnabled": true
        ]
        for (scale, expected) in [(1.0, 1.1), (1.18, 1.18), (1.55, 1.25)] {
            old["magnify"] = scale
            try JSONSerialization.data(withJSONObject: old).write(to: disk)
            let config = Store().config
            precondition(config.theme == .hanoi && config.iconSize == 44 && config.magnify == scale)
            precondition(!config.magnifyOn && !config.showBoat && !config.showLabels && !config.badges)
            precondition(!config.dockEnabled && config.quickAccessEnabled)
            let migrated = SwitcherAppearance(theme: .hanoi, iconSize: 128, magnifyOn: false, magnify: expected,
                                              showLabels: true, badges: true, showBoat: false)
            precondition(config.switcher == migrated, "Incorrect upgrade at legacy scale \(scale)")
        }

        // A pre-existing switcher section owns its preferences, even when some fields are absent.
        old["switcher"] = ["theme": "hue", "iconSize": 96] as [String: Any]
        try JSONSerialization.data(withJSONObject: old).write(to: disk)
        let store = Store.shared
        precondition(store.config.switcher == SwitcherAppearance(theme: .hue, iconSize: 96))
        precondition(store.ws.name == "Demo")
        print("Passed migration of shared appearance and defaults for partial settings.")

        let custom = SwitcherAppearance(theme: .cyberpunk, iconSize: 88, magnifyOn: true, magnify: 1.16,
                                        showLabels: false, badges: false, showBoat: true)
        store.config.switcher = custom
        store.saveNow()
        let first = Store().config
        precondition(first.switcher == custom)
        precondition(first.theme == .hanoi && first.iconSize == 44 && first.magnify == 1.55)
        precondition(!first.magnifyOn && !first.showBoat && !first.showLabels && !first.badges)

        store.config.theme = .tau
        store.config.iconSize = 60
        store.config.magnify = 1.8
        store.config.magnifyOn = true
        store.config.showLabels = true
        store.config.badges = true
        store.config.showBoat = true
        for (dock, switcher) in [(true, false), (false, true), (true, true), (false, false)] {
            store.config.dockEnabled = dock
            store.config.quickAccessEnabled = switcher
            store.saveNow()
            let saved = Store().config
            precondition(saved.dockEnabled == dock && saved.quickAccessEnabled == switcher)
            precondition(saved.theme == .tau && saved.iconSize == 60 && saved.magnify == 1.8)
            precondition(saved.magnifyOn && saved.showLabels && saved.badges && saved.showBoat)
            precondition(saved.switcher == custom, "Changing the Dock reset App Switcher appearance")
        }
        print("Passed independent Dock and App Switcher preferences and all four enable combinations.")

        precondition(SettingsNav().tab == .general)
        let tabs = Tab.allCases
        precondition(tabs == [.general, .look, .switcher, .widgets, .workspaces, .recordings])
        precondition(Tab(rawValue: "dock") == nil)
        store.config.language = .en
        precondition(tabs.map(\.title) == ["General", "Dock", "App Switcher", "Widgets", "Workspaces", "Recordings"])
        store.config.language = .vi
        precondition(tabs.map(\.title) == ["Chung", "Dock", "Trình chuyển ứng dụng", "Tiện ích", "Không gian", "Ghi âm"])
        print("Passed sidebar destinations and live English and Vietnamese labels.")
    }
}
