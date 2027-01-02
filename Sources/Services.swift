import AppKit
import SwiftUI
import EventKit
import IOKit.ps
import Carbon.HIToolbox
import ApplicationServices
import Observation

// MARK: - Ứng dụng

@Observable final class Apps {
    static let shared = Apps()
    struct Info: Equatable { var path: String; var name: String; var bundleID: String?; var pid: pid_t; var hidden: Bool }
    var running: [Info] = []
    var frontPID: pid_t = 0
    var badges: [String: String] = [:]
    @ObservationIgnored private var icons: [String: NSImage] = [:]
    @ObservationIgnored private var names: [String: String] = [:]
    @ObservationIgnored private var badgeTimer: Timer?
    /// Gọi khi một app có thêm thông báo, và khi một app được đưa lên trước.
    @ObservationIgnored var onRing: ((String) -> Void)?
    @ObservationIgnored var onFront: ((String) -> Void)?
    @ObservationIgnored private var known: [String: String] = [:]
    @ObservationIgnored private var calmUntil = Date.distantPast
    @ObservationIgnored private var dockPID: pid_t = 0
    private static let log = ProcessInfo.processInfo.environment["BEN_LOG"] != nil

    init() {
        let c = NSWorkspace.shared.notificationCenter
        for n in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didActivateApplicationNotification,
                  NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification] {
            c.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        }
        refresh()
    }
    func refresh() {
        let snapshot = NSWorkspace.shared.runningApplications.compactMap { app -> Info? in
            guard app.activationPolicy == .regular, !app.isTerminated, app.processIdentifier > 0,
                  let path = app.bundleURL?.path else { return nil }
            return Info(path: path, name: app.localizedName ?? "", bundleID: app.bundleIdentifier,
                        pid: app.processIdentifier, hidden: app.isHidden)
        }
        let list = Self.ordered(snapshot, previous: running)
        if list != running { running = list }
        let f = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0
        if f != frontPID { frontPID = f; if let p = list.first(where: { $0.pid == f })?.path { onFront?(p) } }
    }
    /// Keep the same process on a pin when NSWorkspace changes enumeration order.
    static func ordered(_ snapshot: [Info], previous: [Info]) -> [Info] {
        var byPID = Dictionary(snapshot.map { ($0.pid, $0) }, uniquingKeysWith: { first, _ in first })
        return (previous + snapshot).compactMap { byPID.removeValue(forKey: $0.pid) }
    }
    func info(_ path: String) -> Info? { running.first { $0.path == path } }

    @ObservationIgnored private var pixels: [ObjectIdentifier: NSImage] = [:]
    /// Thu biểu tượng về lưới 30 ô để hợp với theme pixel.
    func pixelated(_ src: NSImage) -> NSImage {
        if let p = pixels[ObjectIdentifier(src)] { return p }
        let n = 30
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return src }
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSGraphicsContext.current?.imageInterpolation = .high
        src.draw(in: NSRect(x: 0, y: 0, width: n, height: n)); NSGraphicsContext.restoreGraphicsState()
        // Bỏ viền mờ cho mép ô vuông rõ.
        if let d = rep.bitmapData { for y in 0..<n { for x in 0..<n { let p = d + y * rep.bytesPerRow + x * 4, a = Int(p[3])
            if a > 127 { for i in 0..<3 { p[i] = UInt8(min(255, Int(p[i]) * 255 / a)) }; p[3] = 255 } else { p[0] = 0; p[1] = 0; p[2] = 0; p[3] = 0 } } } }
        let out = NSImage(size: NSSize(width: n, height: n)); out.addRepresentation(rep); pixels[ObjectIdentifier(src)] = out; return out
    }
    func icon(_ path: String) -> NSImage {
        if let i = icons[path] { return i }
        let img = Self.bitmap(NSWorkspace.shared.icon(forFile: path)); icons[path] = img
        return img
    }
    /// Vẽ sẵn một bitmap 256 px để phóng to thu nhỏ không phải giải mã lại.
    static func bitmap(_ src: NSImage) -> NSImage {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return src }
        rep.size = NSSize(width: 128, height: 128)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSGraphicsContext.current?.imageInterpolation = .high
        src.draw(in: NSRect(x: 0, y: 0, width: 128, height: 128))
        NSGraphicsContext.restoreGraphicsState()
        let out = NSImage(size: rep.size); out.addRepresentation(rep); return out
    }
    func name(_ path: String) -> String {
        if let n = names[path] { return n }
        var n = FileManager.default.displayName(atPath: path)
        if n.hasSuffix(".app") { n.removeLast(4) }
        names[path] = n; return n
    }
    func open(_ path: String, files: [URL] = [], newInstance: Bool = false) {
        let cfg = NSWorkspace.OpenConfiguration(); cfg.activates = true; cfg.createsNewApplicationInstance = newInstance
        let u = URL(fileURLWithPath: path)
        let done: (NSRunningApplication?, Error?) -> Void = { _, e in if e != nil { DispatchQueue.main.async { NSSound.beep() } } }
        if files.isEmpty { NSWorkspace.shared.openApplication(at: u, configuration: cfg, completionHandler: done) }
        else { NSWorkspace.shared.open(files, withApplicationAt: u, configuration: cfg, completionHandler: done) }
    }
    func app(_ path: String) -> NSRunningApplication? { info(path).flatMap { NSRunningApplication(processIdentifier: $0.pid) } }

    // Trợ năng: số thông báo và danh sách cửa sổ.
    static func ax<T>(_ e: AXUIElement, _ k: String) -> T? {
        var v: CFTypeRef?; guard AXUIElementCopyAttributeValue(e, k as CFString, &v) == .success else { return nil }
        return v as? T
    }
    func setBadges(_ on: Bool) {
        badgeTimer?.invalidate(); badgeTimer = nil
        guard on else { badges = [:]; known = [:]; dockPID = 0; return }
        badgeTimer = .scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.readBadges() }
        badgeTimer?.tolerance = 0.3; readBadges()
    }
    /// Chẩn đoán: quyền Trợ năng và các số mà Dock macOS đang báo.
    static func badgeReport() -> String {
        var o = "trusted \(AXIsProcessTrusted())\n"
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return o + "no dock" }
        let el = AXUIElementCreateApplication(dock.processIdentifier); var v: CFTypeRef?
        o += "children err \(AXUIElementCopyAttributeValue(el, kAXChildrenAttribute as CFString, &v).rawValue)\n"
        for l in (v as? [AXUIElement]) ?? [] { for i in (ax(l, kAXChildrenAttribute) as [AXUIElement]?) ?? [] {
            var s: CFTypeRef?; let e = AXUIElementCopyAttributeValue(i, "AXStatusLabel" as CFString, &s).rawValue
            o += "\((ax(i, kAXTitleAttribute) as String?) ?? "-") | \(e) \(s.map { "\($0)" } ?? "nil") | \((ax(i, kAXURLAttribute) as URL?)?.path ?? "nil")\n" } }
        return o
    }
    @ObservationIgnored private var reading = false
    /// Hỏi Dock macOS ở luồng khác: nếu nó trả lời chậm thì hoạt cảnh vẫn mượt.
    private func readBadges() {
        guard !reading else { return }; reading = true
        DispatchQueue.global(qos: .utility).async { let r = Self.fetchBadges(); DispatchQueue.main.async { self.reading = false; if self.badgeTimer != nil, let r { self.took(r.0, r.1) } } }
    }
    /// Nhận số mới. Lần đọc đầu, lúc Dock macOS vừa khởi động lại hoặc app vừa mở thì chỉ ghi nhớ, không cho nhảy.
    func took(_ now: [String: String], _ pid: pid_t, at t: Date = Date()) {
        if pid != dockPID { dockPID = pid; calmUntil = t.addingTimeInterval(10) }
        if now != badges { badges = now }
        if t < calmUntil { known.merge(now) { $1 }; return }
        let new = Bell.fresh(known, now) { p in
            self.running.contains { app in
                guard app.path == p else { return false }
                return app.pid == self.frontPID || (NSRunningApplication(processIdentifier: app.pid)?.launchDate).map { t.timeIntervalSince($0) < 15 } ?? false
            }
        }
        if Self.log, now != known { for (p, v) in now where known[p] != v { print("SO", p, known[p] ?? "-", "->", v, "| đang mở:", info(p) != nil, "| phía trước:", info(p)?.pid == frontPID, "| nhảy:", new.contains(p)); fflush(stdout) } }
        known = now
        if Store.shared.config.ring { new.forEach { onRing?($0) } }
    }
    static func fetchBadges() -> ([String: String], pid_t)? {
        guard AXIsProcessTrusted(), let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return nil }
        let el = AXUIElementCreateApplication(dock.processIdentifier); AXUIElementSetMessagingTimeout(el, 0.3)
        var out: [String: String] = [:], seen = 0
        for list in (Self.ax(el, kAXChildrenAttribute) as [AXUIElement]?) ?? [] {
            for item in (Self.ax(list, kAXChildrenAttribute) as [AXUIElement]?) ?? [] {
                seen += 1; if let s: String = Self.ax(item, "AXStatusLabel"), !s.isEmpty, let u: URL = Self.ax(item, kAXURLAttribute) { out[u.path] = s }
            }
        }
        return seen == 0 ? nil : (out, dock.processIdentifier)      // Dock đang khởi động thì chưa có mục nào
    }
    func windows(_ pid: pid_t) -> [(String, AXUIElement)] {
        guard AXIsProcessTrusted() else { return [] }
        let el = AXUIElementCreateApplication(pid); AXUIElementSetMessagingTimeout(el, 0.25)
        return ((Self.ax(el, kAXWindowsAttribute) as [AXUIElement]?) ?? []).compactMap { w in
            guard let t: String = Self.ax(w, kAXTitleAttribute), !t.isEmpty else { return nil }; return (t, w)
        }
    }
}

// MARK: - AppleScript

enum Script {
    static let queue = DispatchQueue(label: "ben.script")
    static let log = ProcessInfo.processInfo.environment["BEN_LOG"] != nil
    static func run(_ src: String, _ done: ((NSAppleEventDescriptor?) -> Void)? = nil) {
        queue.async {
            var err: NSDictionary?
            let r = NSAppleScript(source: src)?.executeAndReturnError(&err)
            if log, let err { print("LOI SCRIPT", err[NSAppleScript.errorNumber] ?? "", err[NSAppleScript.errorMessage] ?? ""); fflush(stdout) }
            DispatchQueue.main.async { done?(err == nil ? r : nil) }
        }
    }
    /// 0 là đã cho phép, -1744 là chưa hỏi, -1743 là bị từ chối.
    static func permission(_ bundleID: String, ask: Bool, _ done: @escaping (OSStatus) -> Void) {
        queue.async {
            let t = NSAppleEventDescriptor(bundleIdentifier: bundleID)
            let s = AEDeterminePermissionToAutomateTarget(t.aeDesc, typeWildCard, typeWildCard, ask)
            DispatchQueue.main.async { done(s) }
        }
    }
}

// MARK: - Lịch

@Observable final class Agenda {
    static let shared = Agenda()
    struct Item: Identifiable {
        var id: String; var eventTitle: String?; var start: Date; var end: Date; var allDay: Bool; var color: Color
        var title: String { eventTitle ?? tr("Không tên", "Untitled") }
    }
    var items: [Item] = []
    var status = EKEventStore.authorizationStatus(for: .event)
    /// Từ macOS 14 gọi là fullAccess, trước đó là authorized; cùng một số.
    var granted: Bool { status.rawValue == 3 }
    @ObservationIgnored private let store = EKEventStore()

    init() {
        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in self?.reload() }
        reload()
    }
    func ask() {
        if status == .notDetermined {
            let done: (Bool, Error?) -> Void = { _, _ in DispatchQueue.main.async { self.status = EKEventStore.authorizationStatus(for: .event); self.reload() } }
            if #available(macOS 14, *) { store.requestFullAccessToEvents(completion: done) } else { store.requestAccess(to: .event, completion: done) }
        } else { openPrivacy("Calendars") }
    }
    func reload() {
        guard granted else { return }
        let now = Date(), end = Calendar.current.date(byAdding: .day, value: 14, to: now)!
        items = store.events(matching: store.predicateForEvents(withStart: now, end: end, calendars: nil))
            .filter { $0.endDate > now }.sorted { $0.startDate < $1.startDate }.prefix(30)
            .map { Item(id: ($0.eventIdentifier ?? "") + "\($0.startDate.timeIntervalSince1970)", eventTitle: $0.title, start: $0.startDate, end: $0.endDate, allDay: $0.isAllDay, color: Color(nsColor: $0.calendar.color)) }
    }
    var next: Item? { let n = Date(); return items.first { !$0.allDay && $0.end > n } ?? items.first { $0.end > n } }

    private static let solar: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!; return c }()
    static func lunarDay(_ d: Date) -> (day: Int, month: Int, leap: Bool) {
        let c = solar.dateComponents([.day, .month, .year], from: d)
        return Lunar.of(day: c.day!, month: c.month!, year: c.year!)
    }
}

func openPrivacy(_ pane: String) {
    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)")!)
}

// MARK: - Thời tiết

@Observable final class Weather {
    static let shared = Weather()
    struct Hour: Identifiable { var id: Int; var label: String; var temp: Double; var code: Int; var night: Bool }
    struct Day: Identifiable {
        var id: Int; var weekday: Int; var lo: Double; var hi: Double; var code: Int; var rain: Int
        var label: String { id == 0 ? tr("Hôm nay", "Today") : VN.weekday(weekday) }
    }
    var temp: Double?
    var feels = 0.0
    var humidity = 0
    var wind = 0.0
    var code = 0
    var night = false
    var hours: [Hour] = []
    var days: [Day] = []
    var failed = false
    @ObservationIgnored private var city: City?
    @ObservationIgnored private var last = Date.distantPast

    func tick() {
        let c = Store.shared.config.city
        guard c != city || Date().timeIntervalSince(last) > (failed ? 120 : 1200) else { return }
        if c != city { temp = nil }
        city = c; last = Date()
        let u = "https://api.open-meteo.com/v1/forecast?latitude=\(c.lat)&longitude=\(c.lon)&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max&forecast_days=6&timezone=auto"
        URLSession.shared.dataTask(with: URL(string: u)!) { d, _, _ in
            let j = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            DispatchQueue.main.async { if self.city == c { self.parse(j) } }
        }.resume()
    }
    private func parse(_ j: [String: Any]?) {
        guard let cur = j?["current"] as? [String: Any], let hr = j?["hourly"] as? [String: Any], let dy = j?["daily"] as? [String: Any],
              let t = cur["temperature_2m"] as? Double, let nowS = cur["time"] as? String else { failed = true; return }
        func dbl(_ a: Any?) -> [Double] { (a as? [Any])?.map { ($0 as? NSNumber)?.doubleValue ?? 0 } ?? [] }
        failed = false; temp = t
        feels = (cur["apparent_temperature"] as? NSNumber)?.doubleValue ?? t
        humidity = (cur["relative_humidity_2m"] as? NSNumber)?.intValue ?? 0
        wind = (cur["wind_speed_10m"] as? NSNumber)?.doubleValue ?? 0
        code = (cur["weather_code"] as? NSNumber)?.intValue ?? 0
        night = (cur["is_day"] as? NSNumber)?.intValue == 0
        let times = hr["time"] as? [String] ?? [], ht = dbl(hr["temperature_2m"]), hc = dbl(hr["weather_code"]), hd = dbl(hr["is_day"])
        let from = times.firstIndex { $0 > nowS } ?? 0
        hours = (from..<min(from + 12, times.count, ht.count, hc.count, hd.count)).map { Hour(id: $0, label: String(times[$0].suffix(5).prefix(2)) + "h", temp: ht[$0], code: Int(hc[$0]), night: hd[$0] == 0) }
        let dt = dy["time"] as? [String] ?? [], hi = dbl(dy["temperature_2m_max"]), lo = dbl(dy["temperature_2m_min"]), dc = dbl(dy["weather_code"]), r = dbl(dy["precipitation_probability_max"])
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        days = (0..<min(dt.count, hi.count, lo.count, dc.count, r.count)).map { i in
            let wd = f.date(from: dt[i]).map { Calendar.current.component(.weekday, from: $0) } ?? 1
            return Day(id: i, weekday: wd, lo: lo[i], hi: hi[i], code: Int(dc[i]), rain: Int(r[i]))
        }
    }
    static func symbol(_ c: Int, _ night: Bool) -> String {
        switch c {
        case 0: night ? "moon.stars.fill" : "sun.max.fill"
        case 1, 2: night ? "cloud.moon.fill" : "cloud.sun.fill"
        case 3: "cloud.fill"; case 45, 48: "cloud.fog.fill"; case 51...57: "cloud.drizzle.fill"
        case 61...67, 80...82: "cloud.rain.fill"; case 71...77, 85, 86: "cloud.snow.fill"; case 95...99: "cloud.bolt.rain.fill"
        default: "cloud.fill" }
    }
    static func text(_ c: Int) -> String {
        switch c {
        case 0: tr("Trời quang", "Clear"); case 1, 2: tr("Ít mây", "Partly cloudy"); case 3: tr("Nhiều mây", "Overcast"); case 45, 48: tr("Sương mù", "Fog"); case 51...57: tr("Mưa phùn", "Drizzle")
        case 61...67, 80...82: tr("Có mưa", "Rain"); case 71...77, 85, 86: tr("Có tuyết", "Snow"); case 95...99: tr("Mưa dông", "Thunderstorms"); default: tr("Có mây", "Cloudy") }
    }
    static func search(_ q: String, _ done: @escaping ([City]) -> Void) {
        var c = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        c.queryItems = [.init(name: "name", value: q), .init(name: "count", value: "6"), .init(name: "language", value: AppLanguage.current.rawValue)]
        URLSession.shared.dataTask(with: c.url!) { d, _, _ in
            let j = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            let r = (j?["results"] as? [[String: Any]] ?? []).compactMap { x -> City? in
                guard let n = x["name"] as? String, let la = x["latitude"] as? Double, let lo = x["longitude"] as? Double else { return nil }
                return City(name: [n, x["country"] as? String].compactMap { $0 }.joined(separator: ", "), lat: la, lon: lo)
            }
            DispatchQueue.main.async { done(r) }
        }.resume()
    }
}

enum VN {
    private static let english: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = AppLanguage.en.locale
        return calendar
    }()
    private static let shortWeekdays = english.shortWeekdaySymbols
    private static let weekdays = english.weekdaySymbols
    private static let shortMonths = english.shortMonthSymbols
    private static let months = english.monthSymbols
    static func weekday(_ w: Int) -> String { tr(w == 1 ? "CN" : "T\(w)", shortWeekdays[w - 1]) }
    static func weekdayLong(_ w: Int) -> String { tr(["Chủ nhật", "Thứ hai", "Thứ ba", "Thứ tư", "Thứ năm", "Thứ sáu", "Thứ bảy"][w - 1], weekdays[w - 1]) }
    static func shortMonth(_ m: Int) -> String { tr("Th \(m)", shortMonths.indices.contains(m - 1) ? shortMonths[m - 1] : String(m)) }
    static func month(_ m: Int) -> String { tr("Tháng \(m)", months[m - 1]) }
    static func time(_ d: Date) -> String { let c = Calendar.current.dateComponents([.hour, .minute], from: d); return String(format: "%d:%02d", c.hour!, c.minute!) }
    static func when(_ i: Agenda.Item) -> String {
        let cal = Calendar.current, now = Date()
        let day: String
        if i.start <= now || cal.isDateInToday(i.start) { day = "" }
        else if cal.isDateInTomorrow(i.start) { day = tr("Mai", "Tomorrow") }
        else {
            let date = cal.dateComponents([.weekday, .month, .day], from: i.start)
            day = weekday(date.weekday!) + tr(" \(date.day!)/\(date.month!)", ", \(shortMonth(date.month!)) \(date.day!)")
        }
        if i.allDay { return day.isEmpty ? tr("Cả ngày", "All day") : day + tr(", cả ngày", ", all day") }
        if i.start <= now { return tr("Đang diễn ra, tới \(time(i.end))", "In progress until \(time(i.end))") }
        let m = Int(i.start.timeIntervalSince(now) / 60)
        if m < 60 { return tr("\(time(i.start)), còn \(max(1, m)) phút", "\(time(i.start)), in \(max(1, m)) min") }
        return day.isEmpty ? time(i.start) : "\(day), \(time(i.start))"
    }
    static func clock(_ s: Double) -> String { let t = max(0, Int(s)); return String(format: "%d:%02d", t / 60, t % 60) }
}

// MARK: - Hệ thống

@Observable final class SystemStats {
    static let shared = SystemStats()
    var cpu = 0.0
    var history = [Double](repeating: 0, count: 40)
    var memUsed = 0.0
    var memTotal = Double(ProcessInfo.processInfo.physicalMemory)
    var battery: Int?
    var charging = false
    var diskFree = 0.0
    var diskTotal = 1.0
    var down = 0.0
    var up = 0.0
    @ObservationIgnored private var prev: (busy: Double, total: Double)?
    @ObservationIgnored private var diskAt = Date.distantPast
    @ObservationIgnored private var net: (Double, Double, Date)?

    func tick() {
        var n: mach_msg_type_number_t = 0, cnt: natural_t = 0, arr: processor_info_array_t?
        if host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cnt, &arr, &n) == KERN_SUCCESS, let arr {
            var busy = 0.0, total = 0.0
            for i in 0..<Int(cnt) { let b = i * Int(CPU_STATE_MAX)
                func v(_ s: Int32) -> Double { Double(UInt32(bitPattern: arr[b + Int(s)])) }
                let u = v(CPU_STATE_USER) + v(CPU_STATE_SYSTEM) + v(CPU_STATE_NICE); busy += u; total += u + v(CPU_STATE_IDLE) }
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: arr), vm_size_t(n) * vm_size_t(MemoryLayout<integer_t>.stride))
            if let p = prev, total > p.total { cpu = ((busy - p.busy) / (total - p.total)).clamped(0, 1); history = history.dropFirst() + [cpu] }
            prev = (busy, total)
        }
        var vm = vm_statistics64(), c = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let r = withUnsafeMutablePointer(to: &vm) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(c)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &c) } }
        if r == KERN_SUCCESS {
            let pages = Double(vm.internal_page_count) - Double(vm.purgeable_count) + Double(vm.wire_count) + Double(vm.compressor_page_count)
            memUsed = max(0, pages) * Double(getpagesize())
        }
        if let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let l = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] {
            battery = nil
            for s in l { if let d = IOPSGetPowerSourceDescription(blob, s)?.takeUnretainedValue() as? [String: Any], d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType {
                battery = d[kIOPSCurrentCapacityKey] as? Int; charging = d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue } }
        }
        // Hỏi dung lượng ổ đĩa mất vài chục mili giây, nên làm ở luồng khác và mỗi phút một lần.
        if Date().timeIntervalSince(diskAt) > 60 {
            diskAt = Date()
            DispatchQueue.global(qos: .utility).async {
                guard let v = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) else { return }
                DispatchQueue.main.async { self.diskFree = Double(v.volumeAvailableCapacityForImportantUsage ?? 0); self.diskTotal = Double(v.volumeTotalCapacity ?? 1) }
            }
        }
        var ifa: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&ifa) == 0 {
            var i = 0.0, o = 0.0, p = ifa
            while let x = p { if x.pointee.ifa_addr?.pointee.sa_family == UInt8(AF_LINK), String(cString: x.pointee.ifa_name).hasPrefix("en"), let d = x.pointee.ifa_data?.assumingMemoryBound(to: if_data.self) {
                i += Double(d.pointee.ifi_ibytes); o += Double(d.pointee.ifi_obytes) }; p = x.pointee.ifa_next }
            freeifaddrs(ifa)
            if let q = net { let dt = Date().timeIntervalSince(q.2); if dt > 0.2 { down = max(0, i - q.0) / dt; up = max(0, o - q.1) / dt } }
            net = (i, o, Date())
        }
    }
    static func bytes(_ b: Double) -> String {
        let u = ["B", "KB", "MB", "GB", "TB"]; var x = b, i = 0
        while x >= 1000 && i < 4 { x /= 1000; i += 1 }
        return (x < 10 && i > 1 ? String(format: "%.1f", locale: AppLanguage.current.locale, x) : "\(Int(x.rounded()))") + " " + u[i]
    }
}

// MARK: - Bảng nhớ tạm

@Observable final class Clipboard {
    static let shared = Clipboard()
    struct Clip: Identifiable, Equatable { var id = UUID(); var text: String; var date = Date() }
    var clips: [Clip] = []
    /// Từ macOS 15.4 người dùng chặn được app đọc bảng nhớ tạm.
    static var denied: Bool { if #available(macOS 15.4, *) { NSPasteboard.general.accessBehavior == .alwaysDeny } else { false } }
    @ObservationIgnored private var count = NSPasteboard.general.changeCount
    func tick() {
        let p = NSPasteboard.general
        guard p.changeCount != count else { return }
        count = p.changeCount
        // Bỏ qua mật khẩu và nội dung tạm mà ứng dụng khác đã đánh dấu.
        let skip = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "org.nspasteboard.AutoGeneratedType", "com.agilebits.onepassword"]
        if let t = p.types, t.contains(where: { skip.contains($0.rawValue) }) { return }
        guard let s = p.string(forType: .string), !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, s.count < 200_000 else { return }
        clips.removeAll { $0.text == s }
        clips.insert(Clip(text: s), at: 0)
        if clips.count > 20 { clips.removeLast(clips.count - 20) }
    }
    func copy(_ c: Clip) {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(c.text, forType: .string)
        count = NSPasteboard.general.changeCount
        clips.removeAll { $0.id == c.id }; clips.insert(c, at: 0)
    }
}

// MARK: - Tập trung

@Observable final class Focus {
    static let shared = Focus()
    var end: Date?
    var paused: Double?
    var total = 1500.0
    var done = false
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored var onFinish: (() -> Void)?
    var active: Bool { end != nil || paused != nil }
    var left: Double { paused ?? end.map { max(0, $0.timeIntervalSinceNow) } ?? Double(Store.shared.config.focusMinutes * 60) }
    var progress: Double { active ? 1 - left / total : 0 }
    func start() { total = Double(Store.shared.config.focusMinutes * 60); run(total) }
    private func run(_ s: Double) {
        end = Date().addingTimeInterval(s); paused = nil; done = false; timer?.invalidate()
        timer = .scheduledTimer(withTimeInterval: s, repeats: false) { [weak self] _ in
            self?.end = nil; self?.done = true; NSSound(named: "Glass")?.play(); self?.onFinish?()
        }
    }
    func toggle() { if let p = paused { run(p) } else if end != nil { paused = left; end = nil; timer?.invalidate() } else { start() } }
    func stop() { end = nil; paused = nil; done = false; timer?.invalidate() }
}

// MARK: - Thùng rác

@Observable final class Trash {
    static let shared = Trash()
    var full = false
    @ObservationIgnored let empty = Apps.bitmap(NSImage(named: NSImage.trashEmptyName) ?? NSImage())
    @ObservationIgnored let filled = Apps.bitmap(NSImage(named: NSImage.trashFullName) ?? NSImage())
    static let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
    func tick() {
        Script.permission("com.apple.finder", ask: false) { s in
            guard s == 0 else { return }
            Script.run("tell application id \"com.apple.finder\" to return (count of items of trash)") { d in if let d { self.full = d.int32Value > 0 } }
        }
    }
    func put(_ urls: [URL]) { NSWorkspace.shared.recycle(urls) { done, err in DispatchQueue.main.async { if !done.isEmpty { self.full = true }; if err != nil { NSSound.beep() } } } }
    func emptyAll() {
        let a = NSAlert(); a.messageText = tr("Xoá vĩnh viễn mọi thứ trong Thùng rác?", "Permanently delete everything in the Trash?"); a.informativeText = tr("Việc này không hoàn tác được.", "You can’t undo this action."); a.alertStyle = .warning
        a.addButton(withTitle: tr("Dọn Thùng rác", "Empty Trash")).hasDestructiveAction = true; a.addButton(withTitle: tr("Huỷ", "Cancel"))
        front()
        guard a.runModal() == .alertFirstButtonReturn else { return }
        Script.permission("com.apple.finder", ask: true) { s in
            guard s == 0 else { openPrivacy("Automation"); return }
            Script.run("tell application id \"com.apple.finder\" to empty trash") { _ in self.tick() }
        }
    }
}

// MARK: - Phím tắt

enum HotKeys {
    static var onNumber: ((Int) -> Void)?
    static var onNext: (() -> Void)?
    static var onAction: ((Int) -> Void)?
    private static var refs: [EventHotKeyRef?] = []
    static func install() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, e, _ in
            var id = EventHotKeyID()
            GetEventParameter(e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            let n = Int(id.id)
            DispatchQueue.main.async { if n == 0 { HotKeys.onNext?() } else if n > 9 { HotKeys.onAction?(n - 10) } else { HotKeys.onNumber?(n - 1) } }
            return noErr
        }, 1, &spec, nil, nil)
        let keys = [kVK_ANSI_W, kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9, kVK_ANSI_S, kVK_ANSI_R, kVK_ANSI_M]
        for (i, k) in keys.enumerated() {
            var r: EventHotKeyRef?
            RegisterEventHotKey(UInt32(k), UInt32(controlKey | optionKey), EventHotKeyID(signature: 0x42454E44, id: UInt32(i)), GetApplicationEventTarget(), 0, &r)
            refs.append(r)
        }
    }
}

/// Nhớ sẵn tuỳ chọn Giảm chuyển động, vì vòng vẽ cần đọc ở mọi khung hình.
enum Motion {
    static private(set) var reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    static let watch: Void = { NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main) { _ in reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion } }()
}
