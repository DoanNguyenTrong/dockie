import AppKit
import Security
import ServiceManagement
import SwiftUI

/// Tìm bản mới trên GitHub, tải về, đối chiếu chữ ký rồi thay app.
/// Chỉ nhận bản ký bằng đúng khoá của bản đang chạy, nên tệp bị tráo trên đường tải hay trên GitHub đều bị từ chối.
@Observable final class Updater {
    static let shared = Updater()
    struct Release: Equatable { let version: String; let zip: URL; let page: URL }
    enum Step: Equatable { case idle, checking, empty, latest, found, loading, ready, failed(String) }
    private(set) var step = Step.idle
    private(set) var release: Release?
    @ObservationIgnored private var fresh: URL?
    @ObservationIgnored private var checked = Date.distantPast

    static let repository = "DoanNguyenTrong/dockie"
    static let releases = URL(string: "https://github.com/\(repository)/releases")!
    static let feed = URL(string: "https://api.github.com/repos/\(repository)/releases?per_page=100")!
    static let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0"
    private static let identifier = "app.dockie.mac"

    /// Chỉ nhận X.Y hoặc X.Y.Z. Hai dạng 1.2 và 1.2.0 là cùng một bản.
    private static func components(_ version: String) -> [UInt32]? {
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        guard (2...3).contains(parts.count) else { return nil }
        var result: [UInt32] = []
        for part in parts {
            guard let number = UInt32(part), String(number) == part else { return nil }
            result.append(number)
        }
        if result.count == 2 { result.append(0) }
        return result
    }

    static func newer(_ a: String, than b: String) -> Bool {
        guard let lhs = components(a), let rhs = components(b) else { return false }
        return rhs.lexicographicallyPrecedes(lhs)
    }

    private struct GitHubRelease: Decodable {
        struct Asset: Decodable { let name, browser_download_url: String }
        let tag_name: String
        let draft, prerelease: Bool
        let assets: [Asset]

        var dockie: Release? {
            let version = tag_name.hasPrefix("v") ? String(tag_name.dropFirst()) : tag_name
            guard !draft, !prerelease, components(version) != nil else { return nil }
            // Không mở html_url từ phản hồi. Cả hai đường dẫn phải thuộc kho Dockie.
            let page = releases.appendingPathComponent("tag").appendingPathComponent(tag_name)
            let downloads = releases.appendingPathComponent("download").appendingPathComponent(tag_name)
            for name in ["Dockie.zip", "Dockie-\(version).zip", "Dockie-v\(version).zip"] {
                let zip = downloads.appendingPathComponent(name)
                if assets.contains(where: { $0.name == name && $0.browser_download_url == zip.absoluteString }) {
                    return Release(version: version, zip: zip, page: page)
                }
            }
            return nil
        }
    }

    /// Điều kiện chữ ký của bản đang chạy. Ký tạm (ad hoc) thì điều kiện gắn với đúng một bản dựng, không dùng để nhận bản mới được.
    private static let rule: SecRequirement? = {
        var me: SecCode?, code: SecStaticCode?, r: SecRequirement?, t: CFString?
        guard SecCodeCopySelf([], &me) == errSecSuccess, let me, SecCodeCopyStaticCode(me, [], &code) == errSecSuccess, let code,
              SecCodeCopyDesignatedRequirement(code, [], &r) == errSecSuccess, let r, SecRequirementCopyString(r, [], &t) == errSecSuccess,
              let s = t as String?, s.contains("certificate"), !s.contains("cdhash") else { return nil }
        return r
    }()
    /// Bản dựng riêng ký khác bản công khai thì chỉ báo có bản mới, không tự thay.
    let canInstall = Bundle.main.bundleIdentifier == identifier && rule != nil && FileManager.default.isWritableFile(atPath: Bundle.main.bundlePath) && !Bundle.main.bundlePath.contains("/AppTranslocation/")

    // MARK: Tìm và tải

    /// Gọi mỗi phút: sáu giờ hỏi GitHub một lần, có bản mới thì tải, máy rảnh thì cài.
    func tick() {
        guard Store.shared.config.autoUpdate else { return }
        if Date().timeIntervalSince(checked) > 6 * 3600, step != .loading, step != .ready { Task { @MainActor in await check(); if step == .found, canInstall { await load() } } }
        else if step == .ready, quiet { install() }
    }
    /// Kiểm tra lại ngay trước khi cài, kể cả khi bắt đầu ghi trong lúc tải.
    var installBlockedReason: String? {
        let voice = Voice.shared, capture = Capture.shared, queue = Transcripts.shared
        if capture.on || capture.starting || voice.on || voice.starting || queue.isBusy || !queue.waiting.isEmpty {
            return tr("Đợi ghi âm, quay màn hình và chép lời hoàn tất rồi cài đặt.",
                      "Wait for recording and transcription to finish before installing.")
        }
        if voice.textResult != nil {
            return tr("Sao chép rồi xoá bản chép lời trong mục Ghi âm trước khi cài đặt.",
                      "Copy and clear your transcript in Recordings before installing.")
        }
        return nil
    }

    private var quiet: Bool {
        installBlockedReason == nil && Transcripts.shared.unsaved.isEmpty && Transcripts.shared.drafts.isEmpty
            && !Focus.shared.active && !Popup.shared.isOpen
            && !NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
            && CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!) > 120
    }

    @MainActor func check() async {
        guard step != .checking, step != .loading, step != .ready else { return }
        step = .checking; release = nil; checked = Date()
        var request = URLRequest(url: Self.feed, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("Dockie", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            readReleases(data, response: response)
        } catch {
            step = .failed(tr("Chưa kết nối được với GitHub. Dockie sẽ thử lại sau.",
                              "Couldn’t reach GitHub. Dockie will try again later."))
        }
    }

    func readReleases(_ data: Data, response: URLResponse) {
        release = nil
        guard let http = response as? HTTPURLResponse, http.url == Self.feed else {
            step = .failed(tr("Không xác minh được nguồn cập nhật của Dockie.",
                              "Couldn’t verify Dockie’s update source."))
            return
        }
        guard http.statusCode == 200 else {
            step = .failed(tr("Không tải được danh sách bản phát hành từ GitHub (HTTP \(http.statusCode)).",
                              "Couldn’t get Dockie’s releases from GitHub (HTTP \(http.statusCode))."))
            return
        }
        guard let list = try? JSONDecoder().decode([GitHubRelease].self, from: data) else {
            step = .failed(tr("Không đọc được danh sách bản phát hành của Dockie.",
                              "Couldn’t read Dockie’s release list."))
            return
        }
        let valid = list.compactMap(\.dockie)
        guard let latest = valid.max(by: { Self.newer($1.version, than: $0.version) }) else {
            step = .empty
            return
        }
        guard Self.newer(latest.version, than: Self.current) else { step = .latest; return }
        release = latest
        step = .found
    }

    @MainActor func load() async {
        guard canInstall, step == .found, let r = release else { return }
        step = .loading
        let here = Bundle.main.bundleURL
        do {
            let (tmp, response) = try await URLSession.shared.download(from: r.zip)
            defer { try? FileManager.default.removeItem(at: tmp) }
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            // Cùng ổ đĩa với app để lúc thay chỉ là đổi tên.
            let box = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: here, create: true)
            let app = try await Task.detached { try Self.open(tmp, in: box, version: r.version) }.value
            fresh = app; step = .ready
        } catch { step = .failed((error as? Refused)?.why ?? tr("Tải bản \(r.version) chưa xong. Dockie sẽ thử lại sau.", "Download of version \(r.version) failed. Dockie will try again later.")) }
    }
    private struct Refused: Error { var why: String }
    private static func open(_ zip: URL, in box: URL, version: String) throws -> URL {
        do {
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/ditto"); p.arguments = ["-x", "-k", zip.path, box.path]
            try p.run(); p.waitUntilExit()
            let app = box.appendingPathComponent("Dockie.app")
            guard p.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }
            try validate(app, version: version)
            return app
        } catch { try? FileManager.default.removeItem(at: box); throw error }
    }

    static func matches(_ info: [String: Any], version: String) -> Bool {
        info["CFBundleIdentifier"] as? String == identifier
            && info["CFBundleShortVersionString"] as? String == version
            && newer(version, than: current)
    }

    private static func validate(_ app: URL, version: String) throws {
        guard (try? app.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == false,
              let info = Bundle(url: app)?.infoDictionary, matches(info, version: version) else {
            throw Refused(why: tr("Ứng dụng hoặc phiên bản không khớp. Đã bỏ bản tải về.",
                                  "The app or version didn’t match. The download was discarded."))
        }
        var code: SecStaticCode?
        guard let rule, SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSStrictValidate | kSecCSCheckNestedCode), rule) == errSecSuccess
        else { throw Refused(why: tr("Bản tải về không đúng chữ ký của Dockie nên đã bị bỏ.",
                                     "The signature didn’t match Dockie. The download was discarded.")) }
    }

    // MARK: Cài

    func install() {
        guard step == .ready, canInstall, let fresh, let release, installBlockedReason == nil else { return }
        // Bản tải về có thể đã nằm trên đĩa nhiều giờ trong khi chờ máy rảnh.
        do {
            try Self.validate(fresh, version: release.version)
        } catch {
            try? FileManager.default.removeItem(at: fresh.deletingLastPathComponent())
            self.fresh = nil
            step = .failed((error as? Refused)?.why ?? error.localizedDescription)
            return
        }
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
            LabeledContent(tr("Nguồn cập nhật", "Update source")) {
                Link("GitHub · \(Updater.repository)", destination: Updater.releases)
            }
            Toggle(isOn: $s.config.autoUpdate) {
                Text(tr("Tự động cập nhật", "Automatic updates"))
                Text(u.canInstall
                     ? tr("Tải bản mới đã ký của Dockie và cài khi máy rảnh. Dockie sẽ khởi động lại.",
                          "Download signed Dockie releases and install when your Mac is idle. Dockie will restart.")
                     : tr("Báo khi có bản mới của Dockie để bạn tải về và tự cài.",
                          "Notify me when a new Dockie release is available for manual installation."))
            }
            LabeledContent {
                switch u.step {
                case .checking, .loading: ProgressView().controlSize(.small)
                case .found where u.canInstall:
                    Button(tr("Tải và cài", "Download and Install")) { Task { await u.load(); u.install() } }
                        .disabled(u.installBlockedReason != nil)
                case .found: Button(tr("Mở trang tải", "Open Downloads")) { u.release.map { _ = NSWorkspace.shared.open($0.page) } }
                case .ready:
                    Button(tr("Cài ngay", "Install Now")) { u.install() }
                        .disabled(u.installBlockedReason != nil)
                default: Button(tr("Kiểm tra ngay", "Check Now")) { Task { await u.check() } }
                }
            } label: { Text(tr("Phiên bản \(Updater.current)", "Version \(Updater.current)")); if let t = note { Text(t) } }
        }
    }
    private var note: String? {
        if u.canInstall, u.step == .ready || u.step == .found, let reason = u.installBlockedReason { return reason }
        return switch u.step {
        case .idle: nil
        case .checking: tr("Đang hỏi GitHub", "Checking GitHub…")
        case .empty: tr("Chưa có bản phát hành ổn định của Dockie.", "No stable Dockie releases are available yet.")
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
        .onChange(of: Store.shared.config.replaceDock) { _, _ in st = SystemDock.loginStatus }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in st = SystemDock.loginStatus }
        if st == .requiresApproval || failed {
            HStack { Text(failed ? tr("macOS chưa nhận. Bạn thêm Dockie trong mục Login Items giúp.", "Add Dockie manually in Login Items.") : tr("macOS đang chờ bạn cho phép trong mục Login Items.", "Allow Dockie to open in Login Items.")).font(.callout).foregroundStyle(.secondary); Spacer(); Button(tr("Mở Login Items", "Open Login Items")) { SystemDock.openLoginItems() } }
        }
    }
}
