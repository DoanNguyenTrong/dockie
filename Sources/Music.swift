import AppKit
import Observation

/// Ignore brief alerts. Keep the current source while it is audible, unless
/// the user chooses a specific app or a new sustained output starts.
struct MediaSelection {
    private var previous = Set<String>()
    private(set) var active = Set<String>()
    var pinned: String?

    mutating func update(_ outputs: Set<String>, current: String?, immediate: Bool = false) -> String? {
        var stable = immediate ? outputs : outputs.intersection(previous.union(active))
        // A known paused source can resume on the first sample.
        if let current, outputs.contains(current) { stable.insert(current) }
        let started = stable.subtracting(active)
        previous = outputs
        active = stable
        if let pinned { return pinned }
        if let current, started.contains(current) { return current }
        return started.sorted().first ?? current.flatMap { stable.contains($0) ? $0 : nil } ?? stable.sorted().first
    }

    mutating func remove(_ id: String) {
        previous.remove(id)
        active.remove(id)
        if pinned == id { pinned = nil }
    }
}

@Observable final class Music {
    // Keep the stored "music" widget ID and existing workspace sizes on upgrade.
    static let shared = Music(monitoring: ProcessInfo.processInfo.environment["BEN_MOUSE"] == nil ||
                            ProcessInfo.processInfo.environment["BEN_MEDIA"] == "nghe")
    struct Source: Equatable {
        var id: String
        var site = ""
        static let spotify = Source(id: "com.spotify.client"), apple = Source(id: "com.apple.Music")
        var kind: Player.Kind? { Player.kind(id) }
        var app: String {
            if self == .apple { return "Apple Music" }
            if self == .spotify { return "Spotify" }
            return NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.localizedName
                ?? Player.url(id)?.deletingPathExtension().lastPathComponent ?? id
        }
        var name: String { site.isEmpty ? app : tr("\(site) trong \(app)", "\(site) in \(app)") }
        var direct: Bool { kind == .script || kind == .vlc || kind == .quicktime }
        var browser: Bool { kind == .safari || kind == .chromium }
    }
    struct Line: Identifiable { var id: Int; var t: Double; var text: String }

    var title = ""
    var artist = ""
    var album = ""
    var duration = 0.0
    var position = 0.0
    var stamp = Date()
    var playing = false
    // Only observed playback drives the clock. Both buttons reflect the latest click.
    private struct ToggleRequest {
        let id = UUID()
        let target: Bool
    }
    private var toggle: ToggleRequest?
    var buttonPlaying: Bool { toggle?.target ?? playing }
    @ObservationIgnored private var pausedByUser = false
    @ObservationIgnored private var scanVersion = 0
    var source: Source?
    var art: NSImage?
    var allowed = false
    var lyrics: [Line] = []
    private enum LyricsStatus { case idle, loading, failed, unavailable }
    private var lyricsStatus = LyricsStatus.idle
    var lyricState: String {
        switch lyricsStatus {
        case .idle: ""
        case .loading: tr("Đang tìm lời…", "Looking up lyrics…")
        case .failed: tr("Không kết nối được tới kho lời bài hát.", "Couldn’t connect to the lyrics service.")
        case .unavailable: tr("Chưa có lời đồng bộ cho bài này.", "Synced lyrics are unavailable for this track.")
        }
    }
    private(set) var selection = MediaSelection()
    private(set) var tabs: [(url: String, page: Player.Page)] = []
    private(set) var chosenTab: String?
    private(set) var refreshing = false
    private(set) var commandFailed = false
    private(set) var sentKey = false
    @ObservationIgnored private var keyReset: DispatchWorkItem?
    @ObservationIgnored private var quietSamples = 0
    @ObservationIgnored private var artKey = ""
    @ObservationIgnored private var tab = ""
    @ObservationIgnored private var raw = ""
    @ObservationIgnored private var revision = 0
    @ObservationIgnored private var reading: Int?
    @ObservationIgnored private var listening = false
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private let monitoring: Bool
    private static let ear = DispatchQueue(label: "dockie.media", qos: .userInitiated)
    private static let windowReader = DispatchQueue(label: "dockie.media.windows", qos: .utility)

    var now: Double {
        let elapsed = position + (playing ? Date().timeIntervalSince(stamp) : 0)
        return min(duration > 0 ? duration : .infinity, max(0, elapsed))
    }
    var hasTrack: Bool { !title.isEmpty }
    var hasLyrics: Bool { source?.kind == .script && !generic }
    var usesMediaKeys: Bool { source?.direct == false }
    var canSeek: Bool { hasTrack && source?.direct == true && duration.isFinite && duration > 0 }
    private(set) var generic = false
    var trackID: String { [source?.id ?? "", title, artist, album].joined(separator: "\u{0}") }

    init(monitoring: Bool = true) {
        self.monitoring = monitoring
        guard monitoring else { return }
        let c = DistributedNotificationCenter.default()
        c.addObserver(forName: .init("com.spotify.client.PlaybackStateChanged"), object: nil, queue: .main) { [weak self] n in self?.note(n.userInfo, .spotify) }
        c.addObserver(forName: .init("com.apple.Music.playerInfo"), object: nil, queue: .main) { [weak self] n in self?.note(n.userInfo, .apple) }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] n in
            guard let self, let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let id = app.bundleIdentifier else { return }
            self.terminated(id)
        }
    }

    func terminated(_ id: String) {
        selection.remove(id)
        if source?.id == id { clear(); listen(immediate: true) }
    }

    private func isRunning(_ s: Source) -> Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: s.id).isEmpty
    }

    private func invalidateRead() {
        revision += 1
        reading = nil
    }

    private func clear() {
        invalidateRead()
        toggle = nil; pausedByUser = false; scanVersion += 1
        source = nil
        title = ""; artist = ""; album = ""; duration = 0; position = 0; playing = false
        art = nil; artKey = ""; lyrics = []; lyricsStatus = .idle
        tabs = []; tab = ""; chosenTab = nil; raw = ""
        generic = false; allowed = false; commandFailed = false
        keyReset?.cancel(); sentKey = false; quietSamples = 0
    }

    private func setPlaying(_ value: Bool) {
        if value { pausedByUser = false }
        guard playing != value else { return }
        position = now
        stamp = Date()
        playing = value
    }

    /// A late read or failed command must never undo a newer click.
    @discardableResult func beginToggle() -> UUID {
        let request = ToggleRequest(target: !buttonPlaying)
        toggle = request
        scanVersion += 1
        invalidateRead()
        guard monitoring, let source else { return request.id }
        if !source.direct {
            // Probe just this source. Extra polls must not count towards the
            // debounce for app changes or trigger repeated browser tab reads.
            for delay in [0.09, 0.22, 0.45, 0.9, 1.6, 3.0] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self, self.toggle?.id == request.id else { return }
                    Self.ear.async {
                        let active = MediaSources.active().contains(source.id)
                        DispatchQueue.main.async { self.checkToggle(request.id, active: active) }
                    }
                }
            }
        }
        // Browsers can keep an output stream open briefly after pausing.
        // macOS can also route a global key to a different player.
        let timeout = source.browser && !request.target ? 5.0 : 2.0
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in
            self?.cancelToggle(request.id)
        }
        return request.id
    }

    func cancelToggle(_ id: UUID) {
        if toggle?.id == id { toggle = nil }
    }

    func checkToggle(_ id: UUID, active: Bool) {
        guard let toggle, toggle.id == id, toggle.target == active else { return }
        self.toggle = nil
        scanVersion += 1
        pausedByUser = !active
        setPlaying(active)
    }

    private func observePlayback(_ active: Bool) {
        if let toggle, toggle.target == active { checkToggle(toggle.id, active: active) }
        else { setPlaying(active) }
    }

    private func setTrack(_ t: String, _ a: String, _ al: String, force: Bool = false) {
        guard force || t != title || a != artist || al != album else { return }
        title = t; artist = a; album = al
        lyrics = []; lyricsStatus = .idle; position = 0; stamp = Date(); duration = 0
        art = nil; artKey = ""; commandFailed = false
    }

    func note(_ info: [AnyHashable: Any]?, _ s: Source) {
        guard let info, let state = info["Player State"] as? String,
              selection.pinned == nil || selection.pinned == s.id else { return }
        if state == "Stopped" {
            guard source == s else { return }
            toggle = nil; pausedByUser = false
            if selection.pinned == s.id {
                invalidateRead()
                let hadAccess = allowed
                showGeneric(s, audible: false)
                allowed = hadAccess
            } else { clear() }
            return
        }
        let play = state == "Playing"
        guard play || source == s || source == nil else { return }
        if source != s { clear(); source = s }
        invalidateRead()
        if let name = info["Name"] as? String, !name.isEmpty {
            generic = false
            setTrack(name, info["Artist"] as? String ?? "", info["Album"] as? String ?? "")
        }
        observePlayback(play)
        if let d = (info["Duration"] ?? info["Total Time"]) as? NSNumber { duration = max(0, d.doubleValue / 1000) }
        if let p = info["Playback Position"] as? NSNumber { position = max(0, p.doubleValue); stamp = Date() }
        read(s, audible: play)
    }

    func listen(immediate: Bool = false) {
        guard monitoring else { return }
        if immediate { refreshing = true; commandFailed = false }
        guard !listening else { return }
        listening = true
        let version = scanVersion
        Self.ear.async {
            let outputs = MediaSources.active()
            DispatchQueue.main.async {
                self.listening = false
                guard version == self.scanVersion else {
                    if self.refreshing { self.listen(immediate: true) }
                    return
                }
                self.heard(outputs, immediate: self.refreshing)
                if self.refreshing {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { self.refreshing = false }
                }
            }
        }
    }

    func choose(_ id: String?) {
        selection.pinned = id
        chosenTab = nil
        if let id { follow(Source(id: id), audible: selection.active.contains(id), force: true) }
        listen(immediate: true)
    }

    func heard(_ on: Set<String>, immediate: Bool = false) {
        turn += 1
        if let s = source, !s.direct, let toggle {
            checkToggle(toggle.id, active: on.contains(s.id))
        }
        if let id = selection.update(on, current: source?.id, immediate: immediate) {
            quietSamples = 0
            follow(Source(id: id), audible: on.contains(id), force: immediate)
        } else if let s = source {
            if !on.contains(s.id) {
                quietSamples += 1
                // Expire incidental audio but keep a deliberate pause resumable.
                if generic && !s.direct && !pausedByUser && toggle == nil && quietSamples >= 5 { clear(); return }
                let wasPlaying = playing
                if !s.direct || generic || !allowed { setPlaying(false) }
                if (wasPlaying && quietSamples == 1) || immediate || turn % 8 == 0 { read(s, audible: false) }
            }
        } else if monitoring, immediate || turn == 1 || turn % 10 == 0 {
            // A paused desktop player may still have a resumable track.
            if let native = [Source.spotify, .apple].first(where: isRunning) { read(native, audible: false) }
        }
    }

    private func follow(_ s: Source, audible: Bool, force: Bool) {
        let changed = source?.id != s.id
        if changed { clear(); showGeneric(s, audible: audible) }
        if !s.direct || generic || !allowed { setPlaying(audible) }
        if changed || force || turn % (s.direct ? 4 : 2) == 0 { read(s, audible: audible) }
    }

    private func showGeneric(_ s: Source, audible: Bool) {
        if source?.id != s.id { clear() }
        source = s
        if !generic || title.isEmpty { setTrack(s.app, "", "", force: true) }
        generic = true
        tab = ""; raw = ""; chosenTab = nil
        allowed = !s.direct && !s.browser
        setPlaying(audible)
    }

    private func read(_ s: Source, audible: Bool) {
        guard monitoring, reading == nil, let kind = s.kind,
              let app = NSRunningApplication.runningApplications(withBundleIdentifier: s.id).first else { return }
        let token = revision
        reading = token
        if kind == .window {
            let pid = app.processIdentifier
            Self.windowReader.async {
                let window = Player.windowTitle(pid)
                DispatchQueue.main.async {
                    guard token == self.revision else { return }
                    self.reading = nil
                    if Player.gecko.contains(s.id) {
                        if let page = window.flatMap(Player.gecko) { self.show(page, s, self.playing, "") }
                        else { self.showGeneric(s, audible: self.playing) }
                    } else if let window, !window.isEmpty, window != s.app {
                        self.show(.init(site: "", title: window), s, self.playing, "")
                    }
                }
            }
            return
        }
        Script.permission(s.id, ask: false) { status in
            guard self.revision == token else { return }
            guard status == noErr else {
                self.reading = nil
                if self.source?.id == s.id { self.allowed = false }
                return
            }
            guard self.isRunning(s) else { self.reading = nil; return }
            Script.run(Self.query(s, kind: kind)) { descriptor in
                guard self.revision == token else { return }
                self.reading = nil
                guard let data = descriptor?.stringValue else { return }
                self.apply(data, from: s, audible: self.source?.id == s.id ? self.playing : audible)
            }
        }
    }

    private static func query(_ s: Source, kind: Player.Kind) -> String {
        switch kind {
        case .script:
            let extra = s == .spotify ? "(artwork url of t) & linefeed & ((duration of t) / 1000)" : "\"\" & linefeed & (duration of t)"
            return """
            tell application id "\(s.id)"
              if player state is stopped then return ""
              set t to current track
              return (player state as text) & linefeed & (name of t) & linefeed & (artist of t) & linefeed & (album of t) & linefeed & player position & linefeed & \(extra)
            end tell
            """
        case .vlc:
            return """
            tell application id "\(s.id)" to return (playing as text) & linefeed & (name of current item) & linefeed & (current time) & linefeed & (duration of current item)
            """
        case .quicktime:
            return """
            tell application id "\(s.id)" to tell document 1 to return (playing as text) & linefeed & name & linefeed & (current time) & linefeed & duration
            """
        default: return Player.tabScript(s.id, safari: kind == .safari)
        }
    }

    func apply(_ data: String, from s: Source, audible: Bool) {
        guard source == nil || source?.id == s.id else { return }
        if s.browser {
            let candidates = Player.candidates(data)
            if candidates.map(\.url) != tabs.map(\.url) || candidates.map(\.page) != tabs.map(\.page) { tabs = candidates }
            let manual = candidates.first { $0.url == chosenTab }
            if manual == nil { chosenTab = nil }
            if let t = manual ?? Player.pick(data, last: tab) {
                show(t.page, Source(id: s.id, site: t.page.site), audible, t.url)
            } else if audible || selection.pinned == s.id || pausedByUser || toggle != nil {
                showGeneric(Source(id: s.id), audible: audible)
            } else { clear() }
        } else if s.direct {
            let p = data.components(separatedBy: "\n")
            let native = s.kind == .script
            guard p.count >= (native ? 7 : 4), !p[1].isEmpty else {
                if data.isEmpty && source?.id == s.id {
                    if selection.pinned == s.id {
                        showGeneric(s, audible: false)
                        allowed = true
                    } else { clear() }
                }
                return
            }
            func num(_ x: String) -> Double {
                guard let n = Double(x.replacingOccurrences(of: ",", with: ".")), n.isFinite else { return 0 }
                return max(0, n)
            }
            source = s; generic = false
            setTrack(p[1], native ? p[2] : s.app, native ? p[3] : "")
            duration = num(p[native ? 6 : 3])
            observePlayback(p[0].lowercased() == (native ? "playing" : "true"))
            position = num(p[native ? 4 : 2]); stamp = Date()
            if native && monitoring { loadArt(s, p[5]) }
        }
        if source?.id == s.id { allowed = true }
    }

    func chooseTab(_ url: String?) {
        guard let s = source, s.browser, let t = tabs.first(where: { $0.url == url }) ?? tabs.first else { return }
        chosenTab = url
        show(t.page, Source(id: s.id, site: t.page.site), playing, t.url)
    }

    private func show(_ p: Player.Page, _ s: Source, _ on: Bool, _ url: String) {
        if s != source || p.title != raw || url != tab || generic {
            source = s; tab = url; raw = p.title; generic = false
            setTrack(p.title, p.artist.isEmpty ? s.site.isEmpty ? s.app : s.site : p.artist, "", force: true)
            artKey = trackID + url
            if monitoring, let l = p.lookup { lookup(l, artKey, fill: p.artist.isEmpty) }
        }
        allowed = true
        setPlaying(on)
    }

    func demo(_ rows: String) { apply(rows, from: Source(id: "com.google.Chrome"), audible: true) }
    /// Hỏi đúng trang đang phát về tên bài, tên kênh và ảnh bìa.
    private func lookup(_ l: String, _ key: String, fill: Bool) {
        guard let u = URL(string: l) else { return }
        URLSession.shared.dataTask(with: u) { d, _, _ in
            guard let d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return }
            let t = j["title"] as? String ?? "", by = (j["author_name"] as? String ?? "").replacingOccurrences(of: " - Topic", with: "")
            DispatchQueue.main.async {
                // SoundCloud phát tiếp bài khác khi vẫn ở trang cũ: tên không khớp thì bỏ.
                guard self.artKey == key, fill || t.hasPrefix(self.title) else { return }
                if fill, !by.isEmpty { self.artist = by; if !t.isEmpty { self.title = t } }
                guard let a = (j["thumbnail_url"] as? String).flatMap(URL.init(string:)), a.scheme == "https", let h = a.host, ["ytimg.com", "sndcdn.com"].contains(where: { h.hasSuffix("." + $0) }) else { return }
                URLSession.shared.dataTask(with: a) { d, _, _ in let i = d.flatMap(NSImage.init(data:)); DispatchQueue.main.async { if self.artKey == key { self.art = i } } }.resume()
            }
        }.resume()
    }

    private func loadArt(_ s: Source, _ url: String) {
        let key = trackID + url
        guard key != artKey else { return }
        artKey = key; art = nil
        if s == .spotify, let u = URL(string: url), u.scheme == "https" {
            URLSession.shared.dataTask(with: u) { d, _, _ in
                let img = d.flatMap(NSImage.init(data:))
                DispatchQueue.main.async { if self.artKey == key { self.art = img } }
            }.resume()
        } else if s == .apple {
            Script.run("tell application id \"com.apple.Music\" to return raw data of artwork 1 of current track") { d in
                if self.artKey == key, let d { self.art = NSImage(data: d.data) }
            }
        }
    }
    var subtitle: String {
        if !artist.isEmpty && artist != title { return artist }
        if let source, !generic && source.name != title { return source.name }
        return buttonPlaying ? tr("Đang phát âm thanh", "Playing audio") : tr("Đã tạm dừng", "Paused")
    }

    var sources: [Source] {
        var ids = selection.active
        if let id = source?.id { ids.insert(id) }
        if let id = selection.pinned { ids.insert(id) }
        return ids.map { Source(id: $0) }.sorted { $0.app.localizedCaseInsensitiveCompare($1.app) == .orderedAscending }
    }

    func openSource() {
        guard let s = source, let app = NSRunningApplication.runningApplications(withBundleIdentifier: s.id).first else { return }
        Popup.shared.close()
        guard allowed, let script = Player.focusTabScript(s.id, exactURL: tab) else { app.bring(); return }
        Script.permission(s.id, ask: false) { status in
            guard status == noErr, !app.isTerminated else { app.bring(); return }
            Script.run(script) { _ in app.bring() }
        }
    }

    func requestAccess() {
        guard let s = source, isRunning(s) else { return }
        Script.permission(s.id, ask: true) { status in
            guard self.source?.id == s.id else { return }
            self.allowed = status == noErr
            if self.allowed { self.invalidateRead(); self.read(s, audible: self.playing) }
            else { openPrivacy("Automation") }
        }
    }

    /// Only a known scriptable application can receive a targeted command.
    /// Other sources use the system's media keys, which cannot target one app.
    static func script(_ action: String, for s: Source, seconds: Int? = nil) -> String? {
        guard s.direct else { return nil }
        let command: String
        if let seconds {
            guard seconds >= 0 else { return nil }
            switch s.kind {
            case .script: command = "set player position to \(seconds)"
            case .vlc: command = "set current time to \(seconds)"
            case .quicktime: command = "set current time of document 1 to \(seconds)"
            default: return nil
            }
        } else {
            guard MusicTileControl(rawValue: action) != nil else { return nil }
            switch s.kind {
            case .script: command = action
            case .vlc: command = action == "playpause" ? "play" : action == "next track" ? "next" : "previous"
            case .quicktime:
                if action == "playpause" {
                    command = "tell document 1\nif playing then\npause\nelse\nplay\nend if\nend tell"
                } else {
                    command = "tell document 1 to set current time to " + (action == "next track" ? "duration" : "0")
                }
            default: return nil
            }
        }
        return "if not (application id \"\(s.id)\" is running) then return false\ntell application id \"\(s.id)\"\n\(command)\nend tell\nreturn true"
    }

    func command(_ action: String) {
        guard let source, hasTrack, let control = MusicTileControl(rawValue: action), monitoring else { return }
        guard isRunning(source) else { terminated(source.id); return }
        if let script = Self.script(action, for: source) {
            send(script, to: source, request: control == .toggle ? beginToggle() : nil)
        } else {
            guard AXIsProcessTrusted() else { openPrivacy("Accessibility"); return }
            if control == .toggle { beginToggle() }
            Player.key(action)
            keyReset?.cancel()
            sentKey = true
            let reset = DispatchWorkItem { [weak self] in self?.sentKey = false }
            keyReset = reset
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: reset)
            if control != .toggle {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { self.listen(immediate: true) }
            }
        }
    }

    func seek(_ t: Double) {
        guard canSeek, let source, t.isFinite else { return }
        let value = min(duration, max(0, t))
        guard let seconds = Int(exactly: value.rounded(.down)),
              let script = Self.script("seek", for: source, seconds: seconds) else { return }
        position = value; stamp = Date()
        if monitoring { send(script, to: source) }
    }

    private func send(_ script: String, to s: Source, request: UUID? = nil) {
        invalidateRead()
        commandFailed = false
        Script.permission(s.id, ask: true) { status in
            guard s == self.source else { return }
            self.allowed = status == noErr
            guard self.allowed else {
                if let request { self.cancelToggle(request) }
                return
            }
            Script.run(script) { response in
                guard s == self.source else { return }
                if let request, self.toggle?.id != request { return }
                self.commandFailed = response?.booleanValue != true
                if self.commandFailed, let request { self.cancelToggle(request) }
                // A successful Apple event can precede the player's state change.
                for delay in request == nil ? [0.08] : [0.08, 0.55, 1.3] {
                    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                        guard s == self.source else { return }
                        if let request, self.toggle?.id != request { return }
                        self.invalidateRead()
                        self.read(s, audible: self.playing)
                    }
                }
            }
        }
    }

    func loadLyrics() {
        guard monitoring, hasLyrics, hasTrack, lyrics.isEmpty, lyricsStatus != .loading else { return }
        lyricsStatus = .loading
        let key = trackID
        var c = URLComponents(string: "https://lrclib.net/api/get")!
        c.queryItems = [.init(name: "track_name", value: title), .init(name: "artist_name", value: artist), .init(name: "album_name", value: album)]
        if duration > 0 { c.queryItems?.append(.init(name: "duration", value: "\(Int(duration.rounded()))")) }
        c.percentEncodedQuery = c.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        URLSession.shared.dataTask(with: c.url!) { d, _, err in
            var out: [Line] = []
            if let d, let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let s = j["syncedLyrics"] as? String {
                for l in s.split(separator: "\n") {
                    guard l.hasPrefix("["), let e = l.firstIndex(of: "]") else { continue }
                    let t = l[l.index(after: l.startIndex)..<e].split(separator: ":")
                    guard t.count == 2, let m = Double(t[0]), let sec = Double(t[1]) else { continue }
                    let text = l[l.index(after: e)...].trimmingCharacters(in: .whitespaces)
                    out.append(Line(id: out.count, t: m * 60 + sec, text: text.isEmpty ? "♪" : text))
                }
            }
            DispatchQueue.main.async {
                guard self.trackID == key else { return }
                self.lyrics = out
                self.lyricsStatus = err != nil ? .failed : out.isEmpty ? .unavailable : .idle
            }
        }.resume()
    }
}
