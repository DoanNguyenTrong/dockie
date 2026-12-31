import AppKit
import SwiftUI

enum UpdateMode: CaseIterable {
    case ask, auto, off

    var title: String {
        switch self {
        case .ask: tr("Hỏi tôi trước", "Ask First")
        case .auto: tr("Tự động cập nhật", "Update Automatically")
        case .off: tr("Không kiểm tra", "Don’t Check")
        }
    }

    var detail: String {
        switch self {
        case .ask: tr("Xem các thay đổi rồi quyết định có cài đặt hay không.",
                      "Review the changes before deciding whether to install.")
        case .auto: tr("Tải bản mới đã ký và cài khi máy rảnh. Dockie sẽ khởi động lại.",
                       "Download signed updates and install when your Mac is idle. Dockie will restart.")
        case .off: tr("Bấm Kiểm tra ngay khi cần.", "Choose Check Now to look for updates manually.")
        }
    }
}

/// Ghi chú phát hành gồm tiêu đề, danh sách và đoạn văn.
struct NoteLine: Identifiable, Equatable {
    enum Kind { case version, head, item, text }
    let id: Int, kind: Kind, text: String

    static func read(_ notes: [(version: String, body: String)]) -> [NoteLine] {
        var out: [NoteLine] = []
        func add(_ k: Kind, _ t: String) { out.append(NoteLine(id: out.count, kind: k, text: t)) }
        for n in notes {
            var started = false
            for raw in n.body.components(separatedBy: .newlines) {
                let l = raw.trimmingCharacters(in: .whitespaces)
                if l.isEmpty { continue }
                let heading = l.drop { $0 == "#" }.trimmingCharacters(in: .whitespaces).lowercased()
                if l.hasPrefix("SHA-256") || (l.hasPrefix("#") && (heading.hasPrefix("cài đặt") || heading.hasPrefix("install"))) { break }
                if !started, notes.count > 1 { add(.version, n.version) }
                started = true
                if l.hasPrefix("#") { add(.head, l.drop { $0 == "#" }.trimmingCharacters(in: .whitespaces)) }
                else if l.hasPrefix("**"), l.hasSuffix("**"), l.count > 4 { add(.head, String(l.dropFirst(2).dropLast(2))) }
                else if l.hasPrefix("- ") || l.hasPrefix("* ") { add(.item, String(l.dropFirst(2))) }
                else { add(.text, l) }
                if out.count >= 200 { return Array(out.prefix(200)) }
            }
        }
        return out
    }

    var styled: AttributedString {
        var content = (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(text)
        // Chỉ nút của Dockie được mở trang phát hành, không mở liên kết trong ghi chú.
        content.link = nil
        return content
    }
}

/// Hiện lời nhắc tự động mà không giành bàn phím của ứng dụng đang dùng.
final class AskWindow: NSObject, NSWindowDelegate {
    static let shared = AskWindow()
    private(set) var window: NSWindow?

    static func postponed(_ version: String, _ c: Config, _ now: Double = Date().timeIntervalSince1970) -> Bool {
        c.laterVersion == version && now < c.laterUntil
    }
    static func due(_ version: String, _ c: Config, _ now: Double = Date().timeIntervalSince1970) -> Bool {
        c.updates == .ask && !postponed(version, c, now)
    }

    func show(front bring: Bool) {
        let u = Updater.shared
        guard u.release != nil, u.step == .found || u.step == .ready else { return }
        if window == nil {
            let w = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = tr("Cập nhật Dockie", "Update Dockie")
            w.contentViewController = NSHostingController(rootView: AskView())
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.level = .floating
            w.center()
            window = w
        }
        if bring { NSApp.activate(); window?.makeKeyAndOrderFront(nil) }
        else { window?.orderFrontRegardless() }
    }
    func close() { window?.close() }

    /// Đóng bằng nút đỏ cũng là Để sau. Chỉ hoãn ba ngày cho đúng bản này.
    func windowWillClose(_ n: Notification) {
        if let r = Updater.shared.release {
            Store.shared.config.laterVersion = r.version
            Store.shared.config.laterUntil = Date().timeIntervalSince1970 + 3 * 86400
        }
        Updater.shared.shelve()
        let w = window
        window = nil
        DispatchQueue.main.async { w?.contentViewController = nil }
    }
}

struct AskView: View {
    private let u = Updater.shared
    @State private var always = Store.shared.config.updates == .auto
    @State private var pressed = false
    private var busy: Bool { u.step == .loading || u.step == .checking || pressed }
    private var failed: String? { if case .failed(let t) = u.step { return t }; return nil }
    private var blocked: String? { u.canInstall ? u.installBlockedReason : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 60, height: 60).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    let version = u.release?.version ?? ""
                    Text(tr("Đã có Dockie \(version)", "Dockie \(version) is available")).font(.system(size: 20, weight: .semibold))
                    Text(tr("Bạn đang dùng bản \(Updater.current).", "You’re using version \(Updater.current)."))
                        .font(.system(size: 13)).foregroundStyle(.secondary)
                }
            }
            Group {
                if u.notes.count > 6 || u.notes.contains(where: { $0.text.count > 160 }) {
                    ScrollView { list }.frame(height: 270)
                } else { list }
            }.background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            if let message = blocked ?? failed {
                Text(message).font(.callout).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            if u.canInstall {
                Toggle(tr("Tự động cài các bản cập nhật sau", "Install future updates automatically"), isOn: $always)
                    .toggleStyle(.checkbox).font(.system(size: 13)).disabled(busy)
            } else {
                Text(tr("Hãy tải bản mới từ GitHub rồi thay Dockie trong thư mục Ứng dụng.",
                        "Download the new version from GitHub and replace Dockie in Applications."))
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 10) {
                if u.canInstall, let page = u.release?.page {
                    Link(tr("Xem trên GitHub", "View on GitHub"), destination: page)
                }
                Spacer()
                if busy { ProgressView().controlSize(.small) }
                Button(tr("Để sau", "Later")) { AskWindow.shared.close() }.keyboardShortcut(.cancelAction)
                Button(actionTitle) { go() }.keyboardShortcut(.defaultAction).disabled(busy || blocked != nil)
            }.controlSize(.large)
        }.padding(.horizontal, 24).padding(.vertical, 20).frame(width: 520)
    }

    private var actionTitle: String {
        if !u.canInstall { return tr("Mở trang tải", "Open Downloads") }
        return failed == nil ? tr("Cập nhật ngay", "Update Now") : tr("Thử lại", "Try Again")
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 7) {
            if u.notes.isEmpty {
                Text(tr("Chưa có ghi chú cho bản này. Bạn có thể xem thêm trên GitHub.",
                        "No release notes are available. View the release on GitHub for details."))
                    .foregroundStyle(.secondary)
            }
            ForEach(u.notes) { l in row(l) }
        }.font(.system(size: 13)).padding(14).frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func row(_ l: NoteLine) -> some View {
        switch l.kind {
        case .version: Text(tr("Bản \(l.text)", "Version \(l.text)")).font(.system(size: 15, weight: .semibold)).padding(.top, l.id == 0 ? 0 : 12)
        case .head: Text(l.styled).font(.system(size: 13, weight: .semibold)).padding(.top, l.id == 0 ? 0 : 6)
        case .item: HStack(alignment: .firstTextBaseline, spacing: 8) { Text("•").foregroundStyle(.secondary); Text(l.styled).fixedSize(horizontal: false, vertical: true) }
        case .text: Text(l.styled).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func go() {
        guard u.canInstall else {
            if let page = u.release?.page { NSWorkspace.shared.open(page) }
            AskWindow.shared.close()
            return
        }
        guard !busy, blocked == nil else { return }
        if always { Store.shared.config.updates = .auto }
        else if Store.shared.config.updates == .auto { Store.shared.config.updates = .ask }
        pressed = true
        Task { @MainActor in await u.now(); pressed = false }
    }
}
