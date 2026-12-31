import AppKit
import Security
import ServiceManagement
import SwiftUI

/// Tìm bản mới trên GitHub, tải về, đối chiếu chữ ký rồi thay app.
/// Chỉ nhận bản ký bằng đúng khoá của bản đang chạy, nên tệp bị tráo trên đường tải hay trên GitHub đều bị từ chối.
@Observable final class Updater {
    static let shared = Updater()
    struct Release { var version: String; var zip: URL; var page: URL }
    enum Step: Equatable { case idle, checking, latest, found, loading, ready, failed(String) }
    private(set) var step = Step.idle
    private(set) var release: Release?
    @ObservationIgnored private var fresh: URL?
    @ObservationIgnored private var checked = Date.distantPast

    private static let env = ProcessInfo.processInfo.environment
    private static let feed = URL(string: env["BEN_FEED"] ?? "https://api.github.com/repos/DoanNguyenTrong/dockie/releases/latest")!
    static let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    static func newer(_ a: String, than b: String) -> Bool { a.compare(b, options: .numeric) == .orderedDescending }

    /// Điều kiện chữ ký của bản đang chạy. Ký tạm (ad hoc) thì điều kiện gắn với đúng một bản dựng, không dùng để nhận bản mới được.
    private static let rule: SecRequirement? = {
        var me: SecCode?, code: SecStaticCode?, r: SecRequirement?, t: CFString?
        guard SecCodeCopySelf([], &me) == errSecSuccess, let me, SecCodeCopyStaticCode(me, [], &code) == errSecSuccess, let code,
              SecCodeCopyDesignatedRequirement(code, [], &r) == errSecSuccess, let r, SecRequirementCopyString(r, [], &t) == errSecSuccess,
              let s = t as String?, s.contains("certificate"), !s.contains("cdhash") else { return nil }
        return r
    }()
    /// Bản dựng riêng ký khác bản công khai thì chỉ báo có bản mới, không tự thay.
    let canInstall = Bundle.main.bundleIdentifier == "app.dockie.mac" && rule != nil && FileManager.default.isWritableFile(atPath: Bundle.main.bundlePath) && !Bundle.main.bundlePath.contains("/AppTranslocation/")

    // MARK: Tìm và tải

    /// Gọi mỗi phút: sáu giờ hỏi GitHub một lần, có bản mới thì tải, máy rảnh thì cài.
    func tick() {
        guard Store.shared.config.autoUpdate else { return }
        if Date().timeIntervalSince(checked) > 6 * 3600, step != .loading, step != .ready { Task { @MainActor in await check(); if step == .found, canInstall { await load() } } }
        else if step == .ready, quiet { install() }
    }
    /// Không cài lúc đang quay, ghi âm, hẹn giờ, mở cửa sổ của app, hay vừa chạm chuột và bàn phím.
    private var quiet: Bool {
        !Capture.shared.on && !Voice.shared.on && !Voice.shared.starting && !Transcripts.shared.isBusy && !Focus.shared.active && !Popup.shared.isOpen && !NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
            && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) > (Double(Self.env["BEN_IDLE"] ?? "") ?? 120)
    }

    @MainActor func check() async {
        guard step != .checking, step != .loading, step != .ready else { return }
        step = .checking; checked = Date()
        var q = URLRequest(url: Self.feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20); q.setValue("Dockie", forHTTPHeaderField: "User-Agent")
        guard let (d, _) = try? await URLSession.shared.data(for: q), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let tag = o["tag_name"] as? String,
              let page = (o["html_url"] as? String).flatMap(URL.init), let zip = (o["assets"] as? [[String: Any]] ?? []).compactMap({ ($0["browser_download_url"] as? String).flatMap(URL.init) }).first(where: { $0.pathExtension == "zip" })
        else { step = .failed(tr("Chưa hỏi được GitHub. Dockie sẽ thử lại sau.", "Couldn’t reach GitHub. Dockie will try again later.")); return }
        let v = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard Self.newer(v, than: Self.current) else { step = .latest; return }
        release = Release(version: v, zip: zip, page: page); step = .found
    }

    @MainActor func load() async {
        guard canInstall, step == .found, let r = release else { return }
        step = .loading
        let here = Bundle.main.bundleURL
        do {
            let (tmp, _) = try await URLSession.shared.download(from: r.zip)
            // Cùng ổ đĩa với app để lúc thay chỉ là đổi tên.
            let box = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: here, create: true)
            let app = try await Task.detached { try Self.open(tmp, in: box, version: r.version) }.value
            fresh = app; step = .ready
        } catch { step = .failed((error as? Refused)?.why ?? tr("Tải bản \(r.version) chưa xong. Dockie sẽ thử lại sau.", "Download of version \(r.version) failed. Dockie will try again later.")) }
    }
    private struct Refused: Error { var why: String }
    private static func open(_ zip: URL, in box: URL, version: String) throws -> URL {
        defer { try? FileManager.default.removeItem(at: zip) }
        do {
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/ditto"); p.arguments = ["-x", "-k", zip.path, box.path]
            try p.run(); p.waitUntilExit()
            let app = box.appendingPathComponent("Dockie.app")
            guard p.terminationStatus == 0, let b = Bundle(url: app) else { throw Refused(why: tr("Tệp tải về bị hỏng. Dockie sẽ thử lại sau.", "The download was damaged. Dockie will try again later.")) }
            var code: SecStaticCode?
            guard let rule, SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
                  SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode), rule) == errSecSuccess
            else { throw Refused(why: tr("Bản tải về không đúng chữ ký của Dockie nên đã bị bỏ.", "The signature didn’t match Dockie. The download was discarded.")) }
            // Số bản nằm trong phần đã ký, nên không thể đưa bản cũ ra giả làm bản mới.
            guard b.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == version, newer(version, than: current) else { throw Refused(why: tr("Số bản trong tệp tải về không khớp nên đã bị bỏ.", "The version didn’t match. The download was discarded.")) }
            return app
        } catch { try? FileManager.default.removeItem(at: box); throw error }
    }

    // MARK: Cài

    func install() {
        guard step == .ready, let fresh else { return }
        do {
            _ = try FileManager.default.replaceItemAt(Bundle.main.bundleURL, withItemAt: fresh)
            try? FileManager.default.removeItem(at: fresh.deletingLastPathComponent())
            AppDelegate.shared.relaunch()
        } catch { step = .failed(tr("macOS không cho thay app. Bạn tải bản mới từ trang GitHub rồi chép đè giúp.", "macOS blocked the update. Download the new version from GitHub and replace the app manually.")) }
    }
}

struct UpdateSection: View {
    @Bindable var s = Store.shared
    var u = Updater.shared
    var body: some View {
        Section(tr("Cập nhật", "Updates")) {
            Toggle(isOn: $s.config.autoUpdate) { Text(tr("Tự động cập nhật", "Automatic updates")); Text(u.canInstall ? tr("Tải bản mới từ GitHub và cài khi bạn rời máy vài phút. Dock tắt rồi mở lại trong giây lát.", "Download updates from GitHub and install when your Mac is idle. Dockie will restart briefly.") : tr("Báo khi có bản mới. Bản đang dùng không tự cài được, bạn tải về rồi chép đè.", "Notify me when updates are available. This build requires manual installation.")) }
            LabeledContent {
                switch u.step {
                case .checking, .loading: ProgressView().controlSize(.small)
                case .found where u.canInstall: Button(tr("Tải và cài", "Download and Install")) { Task { await u.load(); u.install() } }
                case .found: Button(tr("Mở trang tải", "Open Downloads")) { u.release.map { _ = NSWorkspace.shared.open($0.page) } }
                case .ready: Button(tr("Cài ngay", "Install Now")) { u.install() }
                default: Button(tr("Kiểm tra ngay", "Check Now")) { Task { await u.check() } }
                }
            } label: { Text(tr("Phiên bản \(Updater.current)", "Version \(Updater.current)")); if let t = note { Text(t) } }
        }
    }
    private var note: String? {
        switch u.step {
        case .idle: nil
        case .checking: tr("Đang hỏi GitHub", "Checking GitHub…")
        case .latest: tr("Bạn đang dùng bản mới nhất", "You’re up to date")
        case .found: tr("Đã có bản \(u.release?.version ?? "")", "Version \(u.release?.version ?? "") is available")
        case .loading: tr("Đang tải bản \(u.release?.version ?? "")", "Downloading version \(u.release?.version ?? "")")
        case .ready: tr("Bản \(u.release?.version ?? "") đã tải xong", "Version \(u.release?.version ?? "") is ready")
        case .failed(let t): t
        }
    }
}

/// Mở cùng máy. macOS có thể bắt duyệt trong System Settings, lúc đó chỉ đường cho người dùng.
struct LoginToggle: View {
    @State private var st = SystemDock.loginStatus
    @State private var failed = false
    var body: some View {
        Toggle(isOn: Binding(get: { st == .enabled || st == .requiresApproval }, set: { failed = !SystemDock.setLogin($0); st = SystemDock.loginStatus })) {
            Text(tr("Mở Dockie cùng máy", "Open Dockie at login")); Text(tr("Dockie tự mở mỗi khi bạn đăng nhập vào máy.", "Start Dockie whenever you sign in to your Mac."))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in st = SystemDock.loginStatus }
        if st == .requiresApproval || failed {
            HStack { Text(failed ? tr("macOS chưa nhận. Bạn thêm Dockie trong mục Login Items giúp.", "Add Dockie manually in Login Items.") : tr("macOS đang chờ bạn cho phép trong mục Login Items.", "Allow Dockie to open in Login Items.")).font(.callout).foregroundStyle(.secondary); Spacer(); Button(tr("Mở Login Items", "Open Login Items")) { SystemDock.openLoginItems() } }
        }
    }
}
