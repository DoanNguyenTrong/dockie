import AppKit
import CoreAudio
import os

/// Nguồn phát ngoài Spotify và Apple Music: trang nhạc, video trong trình duyệt và các trình phát khác.
/// Cách làm: hỏi CoreAudio app nào đang phát ra tiếng, rồi mới đọc tên tab hoặc tên cửa sổ của đúng app đó.
enum Player {
    enum Kind { case script, chromium, safari, vlc, quicktime, window }
    static let chromium = ["com.google.Chrome", "com.microsoft.edgemac", "com.brave.Browser", "company.thebrowser.Browser", "com.vivaldi.Vivaldi", "com.operasoftware.Opera"]
    static let gecko = ["org.mozilla.firefox", "app.zen-browser.zen"]
    static func kind(_ id: String) -> Kind? {
        switch id {
        case Music.Source.spotify.id, Music.Source.apple.id: .script
        case "com.apple.Safari": .safari
        case "org.videolan.vlc": .vlc
        case "com.apple.QuickTimePlayerX": .quicktime
        default: chromium.contains(id) ? .chromium : gecko.contains(id) || isPlayer(id) ? .window : nil }
    }
    /// App tự khai với macOS là app nhạc hoặc video: IINA, TIDAL, Deezer…
    private static let known = OSAllocatedUnfairLock(initialState: [String: Bool]())
    private static func isPlayer(_ id: String) -> Bool {
        if let k = known.withLock({ $0[id] }) { return k }
        let u = url(id), c = u.flatMap(Bundle.init(url:))?.infoDictionary?["LSApplicationCategoryType"] as? String
        let r = c == "public.app-category.music" || c == "public.app-category.video"
        known.withLock { $0[id] = r }
        return r
    }

    /// Hỏi app đang chạy trước, vì app để ngoài thư mục Applications có thể chưa có trong danh mục của macOS.
    static func url(_ id: String) -> URL? { NSRunningApplication.runningApplications(withBundleIdentifier: id).first?.bundleURL ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) }

    // MARK: Ai đang phát ra tiếng

    static func audible() -> Set<String> {
        var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain), n: UInt32 = 0
        let sys = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectGetPropertyDataSize(sys, &a, 0, nil, &n) == 0, n > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(n) / 4)
        guard AudioObjectGetPropertyData(sys, &a, 0, nil, &n, &ids) == 0 else { return [] }
        var out = Set<String>()
        for i in ids.prefix(Int(n) / 4) {
            var on: UInt32 = 0, m: UInt32 = 4; a.mSelector = kAudioProcessPropertyIsRunningOutput
            guard AudioObjectGetPropertyData(i, &a, 0, nil, &m, &on) == 0, on != 0 else { continue }
            var s: Unmanaged<CFString>?; m = UInt32(MemoryLayout<Unmanaged<CFString>?>.size); a.mSelector = kAudioProcessPropertyBundleID
            if AudioObjectGetPropertyData(i, &a, 0, nil, &m, &s) == 0, let b = s?.takeRetainedValue() as String?, !b.isEmpty { out.insert(b) }
        }
        return out
    }
    /// Tiến trình phụ của trình duyệt phát tiếng thay cho app chính.
    static func owner(_ b: String, running: Set<String>) -> String? {
        if b == "com.apple.WebKit.GPU" { return running.contains("com.apple.Safari") ? "com.apple.Safari" : nil }
        // macOS liệt kê cả tiến trình phụ (com.google.Chrome.helper) như một app, nên chỉ nhận app mà mình biết cách đọc.
        return running.filter { (b == $0 || b.hasPrefix($0 + ".")) && kind($0) != nil }.max { $0.count < $1.count }
    }

    // MARK: Đọc trang

    struct Page: Equatable { var site: String; var title: String; var artist = ""; var lookup: String? = nil }
    static let sites: [(host: String, name: String)] = [("music.youtube.com", "YouTube Music"), ("youtube.com", "YouTube"), ("soundcloud.com", "SoundCloud"), ("open.spotify.com", "Spotify"), ("music.apple.com", "Apple Music"),
        ("zingmp3.vn", "Zing MP3"), ("nhaccuatui.com", "NhacCuaTui"), ("tidal.com", "TIDAL"), ("deezer.com", "Deezer"), ("bandcamp.com", "Bandcamp"), ("mixcloud.com", "Mixcloud"),
        ("vimeo.com", "Vimeo"), ("twitch.tv", "Twitch"), ("netflix.com", "Netflix"), ("dailymotion.com", "Dailymotion"), ("bilibili.com", "Bilibili"), ("tiktok.com", "TikTok")]
    static func site(_ url: String) -> String? {
        guard url.rangeOfCharacter(from: .controlCharacters) == nil, !url.contains(where: { $0.isWhitespace || $0 == "\\" }),
              let c = URLComponents(string: url), let scheme = c.scheme?.lowercased(),
              scheme == "https" || scheme == "http", c.user == nil, c.password == nil,
              let h = c.host?.lowercased() else { return nil }
        return sites.first { h == $0.host || h.hasSuffix("." + $0.host) }?.name
    }
    /// Đọc ra bài từ địa chỉ và tên tab. Trả về nil khi không phải trang nhạc, video.
    static func page(_ url: String, _ raw: String) -> Page? {
        guard let s = site(url), let c = URLComponents(string: url) else { return nil }
        guard var p = titledPage(raw, site: s) else { return nil }
        let parts = c.path.split(separator: "/").map(String.init)
        let route = parts.first?.lowercased() ?? ""
        switch s {
        case "YouTube", "YouTube Music":
            // YouTube Music keeps its player running on the home page.
            if s == "YouTube Music", parts.isEmpty { return p }
            let id = c.path == "/watch" ? c.queryItems?.first { $0.name == "v" }?.value : ["shorts", "live", "embed"].contains(route) && parts.count > 1 ? parts[1] : nil
            guard let id, id.count == 11, id.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }) else { return nil }
            p.lookup = "https://www.youtube.com/oembed?format=json&url=https://www.youtube.com/watch?v=\(id)"
        case "SoundCloud":
            guard c.queryItems?.contains(where: { $0.name.lowercased() == "secret_token" }) != true,
                  parts.count < 3 || !parts[2].hasPrefix("s-") else { return nil }
            if parts.count == 2, !["you", "discover", "search", "charts", "settings"].contains(route),
               parts.allSatisfy({ slug in slug.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "-_.".contains($0)) } }),
               !["likes", "tracks", "sets", "reposts", "followers", "following"].contains(parts[1]) {
                var u = URLComponents(string: "https://soundcloud.com/oembed")!
                u.queryItems = [.init(name: "format", value: "json"), .init(name: "url", value: "https://soundcloud.com/\(parts[0])/\(parts[1])")]
                p.lookup = u.string
            } else if p.artist.isEmpty { return nil }
        default:
            if p.artist.isEmpty && !playingTitle(withoutCount(raw)) && ["", "search", "login", "signup", "account", "settings", "browse", "discover"].contains(route) { return nil }
        }
        return p
    }
    private static func titledPage(_ raw: String, site: String) -> Page? {
        var p = Page(site: site, title: clean(raw, site))
        guard !p.title.isEmpty, p.title.caseInsensitiveCompare(site) != .orderedSame else { return nil }
        if site == "YouTube Music", ["youtube", "home", "trang chủ", "library", "thư viện", "explore", "khám phá"].contains(p.title.lowercased()) { return nil }
        if site == "SoundCloud", let r = p.title.range(of: " by ", options: .backwards) {
            p.artist = String(p.title[r.upperBound...]); p.title = String(p.title[..<r.lowerBound])
        }
        if site == "Spotify", let r = p.title.range(of: " • ") {
            p.artist = String(p.title[r.upperBound...]); p.title = String(p.title[..<r.lowerBound])
        }
        return p
    }
    private static func playingTitle(_ title: String) -> Bool {
        guard let first = title.unicodeScalars.first else { return false }
        return "▶►⏵♫♪".unicodeScalars.contains(first)
    }
    private static func withoutCount(_ raw: String) -> String {
        var t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("("), let e = t.firstIndex(of: ")"), Int(t[t.index(after: t.startIndex)..<e].replacingOccurrences(of: "+", with: "")) != nil { t = String(t[t.index(after: e)...]).trimmingCharacters(in: .whitespaces) }
        return t
    }
    static func clean(_ raw: String, _ site: String) -> String {
        var t = withoutCount(raw)
        while playingTitle(t) { t = String(t.dropFirst()).trimmingCharacters(in: .whitespaces) }
        if site == "SoundCloud" {
            if let r = t.range(of: " | Listen online") { t = String(t[..<r.lowerBound]) }
            if t.hasPrefix("Stream ") { t = String(t.dropFirst(7)) }
        }
        for x in [" - ", " | ", " – ", " — ", " on "] where t.hasSuffix(x + site) { t = String(t.dropLast((x + site).count)) }
        return t.trimmingCharacters(in: .whitespaces)
    }
    /// Firefox và Zen không cho đọc tab, chỉ biết tên cửa sổ đang mở.
    static func gecko(_ window: String) -> Page? {
        if window.localizedCaseInsensitiveContains("private") || window.localizedCaseInsensitiveContains("riêng tư") { return nil }
        let t = window.components(separatedBy: " — ").first ?? window
        guard let s = sites.first(where: { t.hasSuffix(" - " + $0.name) || t.hasSuffix(" | " + $0.name) || $0.name == "SoundCloud" && t.contains("SoundCloud") }) else { return nil }
        return titledPage(t, site: s.name)
    }

    private static func windowFilter(safari: Bool) -> String {
        // Safari's dictionary has no private-mode flag. Skip explicitly labeled private windows.
        safari ? "(name of w does not contain \"Private Browsing\" and name of w does not contain \"riêng tư\")"
               : "((mode of w) as text) is \"normal\""
    }

    static func tabScript(_ id: String, safari: Bool) -> String {
        guard id == "com.apple.Safari" || chromium.contains(id) else { return "return \"\"" }
        let name = safari ? "name" : "title"
        let active = safari ? "index of current tab of w" : "active tab index of w"
        // Only request titles for recognized hosts. Use a tab's index, since titles can repeat.
        return """
        on mediaLink(u)
          if u does not start with "https://" and u does not start with "http://" then return false
          set oldDelimiters to AppleScript's text item delimiters
          set AppleScript's text item delimiters to "/"
          set hostPart to text item 3 of u
          set AppleScript's text item delimiters to oldDelimiters
          repeat with h in {\(sites.map { "\"\($0.host)\"" }.joined(separator: ", "))}
            if hostPart is (contents of h) or hostPart ends with ("." & h) then return true
          end repeat
          return false
        end mediaLink
        if not (application id "\(id)" is running) then return ""
        set sep to character id 9
        tell application id "\(id)"
          set out to ""
          repeat with w in windows
            try
              if \(windowFilter(safari: safari)) then
                set a to \(active)
                set us to URL of tabs of w
                repeat with i from 1 to count us
                  try
                    set u to item i of us
                    if u is not missing value and my mediaLink(u) then
                      set t to \(name) of tab i of w
                      if t is not missing value and t does not contain sep and t does not contain return and t does not contain linefeed then
                        if u does not contain sep and u does not contain return and u does not contain linefeed and URL of tab i of w is u then
                          set out to out & ((i as integer) is a) & sep & u & sep & t & linefeed
                        end if
                      end if
                    end if
                  end try
                end repeat
              end if
            end try
          end repeat
          return out
        end tell
        """
    }

    /// Select only an existing exact match. Never send an open or navigate command.
    static func focusTabScript(_ id: String, exactURL: String) -> String? {
        let safari = id == "com.apple.Safari"
        guard safari || chromium.contains(id), site(exactURL) != nil,
              exactURL.utf8.allSatisfy({ (33...126).contains($0) && $0 != 34 && $0 != 92 }) else { return nil }
        let select = safari ? "set current tab of w to tab i of w" : "set active tab index of w to i"
        return """
        if not (application id "\(id)" is running) then return false
        set wantedURL to "\(exactURL)"
        tell application id "\(id)"
          repeat with w in windows
            try
              if \(windowFilter(safari: safari)) then
                set us to URL of tabs of w
                repeat with i from 1 to count us
                  considering case
                    if item i of us is wantedURL and URL of tab i of w is wantedURL then
                      \(select)
                      set index of w to 1
                      return true
                    end if
                  end considering
                end repeat
              end if
            end try
          end repeat
        end tell
        return false
        """
    }

    /// The browser exposes which tab is selected but not its audio stream.
    /// Prefer a play marker, then the selected media tab. History breaks ties.
    private static func ranked(_ out: String, last: String) -> [(url: String, page: Page)] {
        var rows: [(score: Int, url: String, page: Page)] = []
        for line in out.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }) {
            let c = line.split(separator: "\t", maxSplits: 3, omittingEmptySubsequences: false)
            guard c.count == 3, c[0] == "true" || c[0] == "false" else { continue }
            let url = String(c[1]), title = String(c[2])
            guard !title.contains(where: \.isNewline), let p = page(url, title) else { continue }
            var score = playingTitle(withoutCount(title)) ? 8 : 0
            if c[0] == "true" { score += 4 }
            if url == last { score += 2 }
            if p.lookup != nil || !p.artist.isEmpty { score += 1 }
            rows.append((score, url, p))
        }
        var seen = Set<String>()
        return rows.sorted { $0.score > $1.score }.compactMap {
            seen.insert($0.url).inserted ? ($0.url, $0.page) : nil
        }
    }
    static func candidates(_ out: String) -> [(url: String, page: Page)] { ranked(out, last: "") }
    static func pick(_ out: String, last: String) -> (url: String, page: Page)? { ranked(out, last: last).first }

    // MARK: Phím phát nhạc của bàn phím

    static func key(_ c: String) {
        let k = c == "next track" ? 17 : c == "previous track" ? 18 : 16
        for down in [true, false] {
            NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: .init(rawValue: down ? 0xA00 : 0xB00), timestamp: 0, windowNumber: 0, context: nil, subtype: 8, data1: k << 16 | (down ? 0xA : 0xB) << 8, data2: -1)?.cgEvent?.post(tap: .cghidEventTap)
        }
    }
    static func windowTitle(_ pid: pid_t) -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let el = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(el, 0.25); var v: CFTypeRef?
        for k in [kAXMainWindowAttribute, kAXFocusedWindowAttribute] where AXUIElementCopyAttributeValue(el, k as CFString, &v) == .success {
            var t: CFTypeRef?; if let v, AXUIElementCopyAttributeValue(v as! AXUIElement, kAXTitleAttribute as CFString, &t) == .success, let s = t as? String, !s.isEmpty { return s }
        }
        return nil
    }
}
