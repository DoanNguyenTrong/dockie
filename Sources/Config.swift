import SwiftUI
import Observation

enum WidgetKind: String, Codable, CaseIterable, Identifiable {
    case music, calendar, clock, weather, system, focus, clipboard, voice, capture, pet, quota
    var id: String { rawValue }
    var title: String {
        switch self {
        case .music: tr("Nhạc", "Music"); case .calendar: tr("Lịch", "Calendar"); case .clock: tr("Đồng hồ", "Clock"); case .weather: tr("Thời tiết", "Weather")
        case .system: tr("Hệ thống", "System"); case .focus: tr("Tập trung", "Focus"); case .clipboard: tr("Bảng nhớ tạm", "Clipboard")
        case .voice: tr("Ghi âm", "Recordings"); case .capture: tr("Chụp và quay màn hình", "Screen Capture"); case .pet: tr("Thú nuôi", "Pets")
        case .quota: tr("Hạn mức AI", "AI Usage")
        }
    }
    var detail: String {
        switch self {
        case .music: tr("Spotify, Apple Music, YouTube, SoundCloud, VLC… Có lời bài hát với Spotify và Apple Music", "Spotify, Apple Music, YouTube, SoundCloud, VLC… Lyrics for Spotify and Apple Music")
        case .calendar: tr("Sự kiện kế tiếp, lịch tháng kèm âm lịch", "Next event, monthly calendar and lunar dates")
        case .clock: tr("Giờ hiện tại và giờ các thành phố khác", "Local time and world clocks")
        case .weather: tr("Nhiệt độ, 12 giờ tới và 5 ngày tới", "Temperature, 12-hour and 5-day forecasts")
        case .system: tr("CPU, bộ nhớ, pin, ổ đĩa, mạng", "CPU, memory, battery, disk and network")
        case .focus: tr("Hẹn giờ tập trung, thuyền trôi theo phiên", "Focus timer with a boat that tracks your session")
        case .clipboard: tr("20 đoạn chữ đã chép gần nhất", "The last 20 text snippets you copied")
        case .voice: tr("Ghi micro hoặc tiếng của máy, nghe lại ngay trên dock", "Record your microphone or Mac audio and play it back on the dock")
        case .pet: tr("Cho ăn, chơi bóng, vuốt ve bạn nhỏ trên dock", "Feed, pet and play ball with your dock companions")
        case .capture: tr("Ảnh và video theo vùng, cửa sổ hoặc cả màn hình", "Capture a region, a window or the entire screen")
        case .quota: tr("Claude và Codex đã dùng bao nhiêu, bao giờ làm mới", "Claude and Codex usage limits and reset times")
        }
    }
    var symbol: String {
        switch self {
        case .music: "music.note"; case .calendar: "calendar"; case .clock: "clock"; case .weather: "cloud.sun"
        case .system: "cpu"; case .focus: "timer"; case .clipboard: "doc.on.clipboard"
        case .voice: "mic"; case .capture: "camera.viewfinder"; case .pet: "pawprint"
        case .quota: sign("gauge.medium", "gauge")
        }
    }
}

enum HideMode: String, Codable, CaseIterable { case always, dodge, auto
    var title: String { switch self { case .always: tr("Luôn hiện", "Always visible"); case .dodge: tr("Né cửa sổ", "Dodge windows"); case .auto: tr("Tự ẩn", "Auto-hide") } }
    var detail: String { switch self {
        case .always: tr("Dock ở yên trên màn hình, cửa sổ phóng to dừng lại phía trên dock.", "The dock stays visible. Maximized windows stop above it.")
        case .dodge: tr("Dock lặn xuống khi có cửa sổ che chỗ của nó. Chạm mép dưới màn hình để gọi lên.", "The dock hides when a window overlaps it. Move the pointer to the bottom edge to bring it back.")
        case .auto: tr("Dock chỉ nổi lên khi bạn chạm mép dưới màn hình.", "Move the pointer to the bottom of the screen to show the dock.") } }
}

struct City: Codable, Equatable { var name: String; var lat: Double; var lon: Double }

struct Workspace: Codable, Identifiable, Equatable {
    var id = UUID().uuidString
    var name: String
    var defaultNameEN: String? = nil
    var displayName: String {
        get { tr(name, defaultNameEN ?? name) }
        set { defaultNameEN = nil; name = newValue }
    }
    var symbol: String
    var apps: [String]
    var folders: [String]
    var widgets: [WidgetKind]
    var spans: [String: Int]? = nil      // cỡ thẻ theo ô; để trống thì dùng cỡ mặc định
}

/// At full size Command-Tab follows the system row. Smaller sizes use Dockie’s own layout.
struct SwitcherAppearance: Codable, Equatable {
    var theme = ThemeID.ben
    var iconSize = 128.0
    var magnifyOn = true
    var magnify = 1.25
    var showLabels = true
    var badges = true
    var showBoat = true
}

struct Config: Codable {
    var language = AppLanguage.vi
    var theme = ThemeID.ben
    var iconSize = 46.0
    var magnifyOn = true
    var magnify = 1.55
    var hideMode = HideMode.dodge
    var room = RoomMode.full    // chừa chỗ cho dock khi luôn hiện
    var allScreens = true
    var showLabels = true
    var showBoat = true
    var smooth = Smooth.auto    // số hình mỗi giây của cảnh
    var showOtherRunning = true
    var badges = false
    var ring = true            // nhảy khi có thông báo mới
    var dockEnabled = true
    var quickAccessEnabled = false
    var switcher = SwitcherAppearance()
    var replaceDock = false
    var shouldHideSystemDock: Bool { dockEnabled && replaceDock }
    var autoUpdate = true      // có tìm bản mới không
    var askUpdate = true       // hỏi trước khi cài
    var laterVersion = ""      // bản người dùng bấm Để sau, và hỏi lại khi nào
    var laterUntil = 0.0
    var updates: UpdateMode {
        get { !autoUpdate ? .off : askUpdate ? .ask : .auto }
        set { autoUpdate = newValue != .off; if newValue != .off { askUpdate = newValue == .ask } }
    }
    var welcomed = false
    var workspaces: [Workspace] = []
    var current = ""
    var city = City(name: "Hà Nội", lat: 21.028, lon: 105.834)
    var worldClocks = ["Asia/Tokyo", "Europe/London", "America/New_York"]
    var focusMinutes = 25
    var shotCopy = true
    var shotDelay = 0
    var recSystemAudio = true
    var recMic = false
    var micID = ""             // để trống là micro mặc định của macOS
    var voiceMic = true
    var voiceSystem = false
    var voiceMemos = true      // đưa bản ghi vào app Ghi âm của macOS
    var autoTranscribe = false
    var saveRecordingAudio = true
    var speechEngine = SpeechEngine.tinyASR
    var tinyASRModel = TinyASRModel.vi
    var appleSpeechLanguage = "en-US"
    var autoDetectEngines: Set<SpeechEngine> = []
    var speechModel: SpeechModel {
        get {
            if autoDetectEngines.contains(speechEngine) { return .automatic(speechEngine) }
            return speechEngine == .tinyASR ? .tinyASR(tinyASRModel) : .apple(appleSpeechLanguage)
        }
        set {
            speechEngine = newValue.engine
            switch newValue {
            case .automatic: autoDetectEngines.insert(speechEngine)
            case .tinyASR(let model):
                autoDetectEngines.remove(.tinyASR)
                tinyASRModel = model
            case .apple(let id):
                autoDetectEngines.remove(.apple)
                appleSpeechLanguage = id
            }
        }
    }
    var textOnly: Bool { autoTranscribe && !saveRecordingAudio }
    var useVoiceMemos: Bool { voiceMemos && voiceMic && !voiceSystem && !autoTranscribe }
    var recCursor = true
    var addedCapture = false
    var pets: [PetData] = []
    var petSize = 1.0
    var petsHidden = false
    var addedPet = false
}

@Observable final class Store {
    static let shared = Store()
    static let dir: URL = {
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let custom = ProcessInfo.processInfo.environment["BEN_HOME"]
        let base = custom.map { URL(fileURLWithPath: $0) } ?? support.appendingPathComponent("Dockie")
        try? fm.createDirectory(at: base, withIntermediateDirectories: true)
        // Import preferences once. Never take over another app's live Dock lock or backup.
        let destination = base.appendingPathComponent("config.json")
        if custom == nil, !fm.fileExists(atPath: destination.path) {
            try? fm.copyItem(at: support.appendingPathComponent("Ben/config.json"), to: destination)
        }
        return base
    }()
    private static var file: URL { dir.appendingPathComponent("config.json") }

    var config: Config { didSet {
        if oldValue.language != config.language { AppLanguage.current = config.language }
        scheduleSave()
        onChange?()
    } }
    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private var pending: DispatchWorkItem?

    init() {
        config = Self.load()
        AppLanguage.current = config.language
        if config.workspaces.isEmpty { config.workspaces = Self.seed() }
        if !config.addedCapture { // bản đầu có hai tiện ích này: đặt sẵn vào không gian đang dùng
            let i = config.workspaces.firstIndex { $0.id == config.current } ?? 0
            for k in [WidgetKind.capture, .voice] where !config.workspaces[i].widgets.contains(k) { config.workspaces[i].widgets.append(k) }
            config.addedCapture = true
        }
        if !config.addedPet { // tặng sẵn một chú mèo mướp
            let i = config.workspaces.firstIndex { $0.id == config.current } ?? 0
            if !config.workspaces[i].widgets.contains(.pet) { config.workspaces[i].widgets.append(.pet) }
            if config.pets.isEmpty { config.pets = [PetData(kind: .tabby, name: PetKind.tabby.defaultName)] }
            config.addedPet = true
        }
        if !config.workspaces.contains(where: { $0.id == config.current }) { config.current = config.workspaces[0].id }
    }

    /// Khóa mới thêm ở bản sau lấy giá trị mặc định, không làm mất cấu hình cũ.
    private static func load() -> Config {
        guard let data = try? Data(contentsOf: file) else { return Config() }
        if let saved = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let defData = try? JSONEncoder().encode(Config()),
           let def = try? JSONSerialization.jsonObject(with: defData) as? [String: Any],
           var appearance = def["switcher"] as? [String: Any] {
            var values = def.merging(saved) { $1 }
            if let existing = saved["switcher"] as? [String: Any] {
                appearance.merge(existing) { $1 }
            } else {
                // Preserve the old switcher's actual look once. It always used native
                // sizes, captions and badges, even if those differed on the dock.
                for key in ["theme", "magnifyOn", "showBoat"] { appearance[key] = values[key] }
                if let scale = values["magnify"] as? Double {
                    appearance["magnify"] = min(1.25, max(1.1, scale))
                }
            }
            values["switcher"] = appearance
            if let merged = try? JSONSerialization.data(withJSONObject: values),
               let config = try? JSONDecoder().decode(Config.self, from: merged) { return config }
        }
        // Không đọc được thì giữ lại bản cũ để còn cứu.
        try? data.write(to: dir.appendingPathComponent("config-hong.json"))
        return Config()
    }

    private func scheduleSave() {
        pending?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.saveNow() }
        pending = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
    }
    func saveNow() {
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        if let d = try? e.encode(config) { try? d.write(to: Self.file, options: .atomic) }
    }

    var wsIndex: Int { config.workspaces.firstIndex { $0.id == config.current } ?? 0 }
    var ws: Workspace {
        get { config.workspaces[wsIndex] }
        set { config.workspaces[wsIndex] = newValue }
    }
    var theme: Theme { Theme.all[config.theme]! }

    func nextWorkspace(_ step: Int = 1) {
        let n = config.workspaces.count
        config.current = config.workspaces[(wsIndex + step + n) % n].id
    }

    static func systemDock() -> (apps: [String], folders: [String]) {
        func paths(_ key: String) -> [String] {
            let arr = CFPreferencesCopyAppValue(key as CFString, "com.apple.dock" as CFString) as? [[String: Any]] ?? []
            return arr.compactMap { t in
                guard let td = t["tile-data"] as? [String: Any], let fd = td["file-data"] as? [String: Any],
                      let s = fd["_CFURLString"] as? String, let u = URL(string: s) else { return nil }
                return u.isFileURL ? u.path : s
            }.filter { FileManager.default.fileExists(atPath: $0) }
        }
        return (paths("persistent-apps"), paths("persistent-others"))
    }

    static let finder = "/System/Library/CoreServices/Finder.app"

    private static func seed() -> [Workspace] {
        let d = systemDock()
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask)[0].path
        func have(_ names: [String]) -> [String] {
            [finder] + names.flatMap { ["/Applications/\($0).app", "/System/Applications/\($0).app", "/System/Applications/Utilities/\($0).app", "/System/Volumes/Preboot/Cryptexes/App/System/Applications/\($0).app"] }
                .filter { FileManager.default.fileExists(atPath: $0) }
        }
        var list = [Workspace(name: "Hằng ngày", defaultNameEN: "Everyday", symbol: "sun.max", apps: [finder] + d.apps.filter { $0 != finder },
                              folders: d.folders.isEmpty ? [downloads] : d.folders, widgets: [.music, .calendar, .clock, .weather])]
        let design = have(["Figma Beta", "Figma", "Spline", "Blender", "SF Symbols beta", "Google Chrome", "Preview"])
        if design.count > 3 { list.append(Workspace(name: "Thiết kế", defaultNameEN: "Design", symbol: "paintbrush.pointed", apps: design, folders: [downloads], widgets: [.music, .focus, .clipboard, .clock])) }
        let code = have(["Claude", "Xcode", "Visual Studio Code", "Terminal", "Google Chrome", "Notion"])
        if code.count > 3 { list.append(Workspace(name: "Lập trình", defaultNameEN: "Development", symbol: "chevron.left.forwardslash.chevron.right", apps: code, folders: [downloads], widgets: [.music, .system, .focus, .clock])) }
        return list
    }
}
