import AppKit
import SwiftUI

enum Tab: String, CaseIterable, Identifiable { case look, dock, widgets, workspaces, recordings, general
    var id: String { rawValue }
    var title: String { switch self { case .look: tr("Giao diện", "Appearance"); case .dock: "Dock"; case .widgets: tr("Tiện ích", "Widgets"); case .workspaces: tr("Không gian", "Workspaces"); case .recordings: WidgetKind.voice.title; case .general: tr("Chung", "General") } }
    var symbol: String { switch self { case .look: "paintpalette"; case .dock: "dock.rectangle"; case .widgets: "square.grid.2x2"; case .workspaces: "square.stack"; case .recordings: "waveform"; case .general: "gearshape" } }
}
@Observable final class SettingsNav { var tab: Tab? = .look }

struct SettingsView: View {
    @Bindable var nav: SettingsNav
    var body: some View {
        NavigationSplitView {
            List(Tab.allCases, selection: $nav.tab) { Label($0.title, systemImage: $0.symbol).tag($0) }.navigationSplitViewColumnWidth(170)
        } detail: {
            Group { switch nav.tab ?? .look { case .look: LookTab(); case .dock: DockTab(); case .widgets: WidgetTab(); case .workspaces: WorkspaceTab(); case .recordings: RecordingsTab(); case .general: GeneralTab() } }
                .formStyle(.grouped).navigationTitle((nav.tab ?? .look).title)
        }.frame(minWidth: 720, minHeight: 520)
            .environment(\.locale, AppLanguage.current.locale)
    }
}

struct ThemeSwatch: View {
    var id: ThemeID; var selected: Bool
    var body: some View {
        let t = Theme.all[id]!, k = 0.86, W = 212.0, H = 56.0
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                LinearGradient(colors: [Color(hex: 0xC3D0D6), Color(hex: 0x8FA3AD)], startPoint: .top, endPoint: .bottom)
                ZStack(alignment: .bottomLeading) {
                    DockStrip(id: id, W: W, H: H, k: k)
                    HStack(spacing: 7) {
                        ForEach(Array(Store.shared.ws.apps.prefix(3)), id: \.self) { p in
                            let i = Apps.shared.icon(p)
                            Image(nsImage: t.pixel ? Apps.shared.pixelated(i) : i).resizable().interpolation(t.pixel ? .none : .high).saturation(t.icon == .mono ? 0 : 1).frame(width: 32, height: 32)
                        }
                        let l = t.look(.clock)
                        Text(VN.time(Date())).font(.system(size: 15, weight: .semibold)).foregroundStyle(id == .kinh ? .black : l.ink)
                            .frame(width: 64, height: 40).background { TileBack(theme: t, look: l, kind: .clock, k: 0.8, hovered: false) }
                    }.frame(width: W, height: H)
                }.padding(.top, id == .ben ? 25 : [.kinh, .kinhtrong, .suong].contains(id) ? 35 : -20)
            }.frame(height: 118).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(selected ? Color.accentColor : .primary.opacity(0.1), lineWidth: selected ? 3 : 1))
            VStack(alignment: .leading, spacing: 1) { Text(t.name).font(.system(size: 13, weight: .semibold)); Text(t.note).font(.system(size: 11.5)).foregroundStyle(.secondary).lineLimit(2) }
        }.contentShape(Rectangle())
    }
}
struct ThemeGrid: View {
    var ids: [ThemeID]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 16) {
            ForEach(ids) { t in
                Button { Store.shared.config.theme = t } label: { ThemeSwatch(id: t, selected: Store.shared.config.theme == t) }.buttonStyle(.plain)
                    .accessibilityLabel(Theme.all[t]!.name).accessibilityAddTraits(Store.shared.config.theme == t ? .isSelected : [])
            }
        }
    }
}

private struct InterfaceSection: View {
    @Bindable var store = Store.shared

    var body: some View {
        Section {
            Toggle(isOn: $store.config.dockEnabled) {
                Label("Dock", systemImage: "dock.rectangle")
                Text(tr("Hiện thanh Dockie với ứng dụng, tiện ích và thú nuôi.",
                        "Show Dockie with your apps, widgets and pets."))
            }
            Toggle(isOn: $store.config.quickAccessEnabled) {
                Label(tr("Trình chuyển ứng dụng", "App Switcher"), systemImage: "macwindow.on.rectangle")
                Text(tr("Dùng giao diện và hiệu ứng chuyển động của dock khi chuyển ứng dụng bằng ⌘Tab.",
                        "Use the dock’s theme and animations when switching apps with ⌘Tab."))
            }
            if store.config.quickAccessEnabled {
                TimelineView(.periodic(from: .now, by: 2)) { _ in
                    if !AXIsProcessTrusted() {
                        HStack {
                            Text(tr("Cho phép Dockie trong Trợ năng để nhận biết thứ tự ứng dụng và ứng dụng đang chọn.",
                                    "Allow Dockie in Accessibility to follow the app order and selection."))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button(tr("Mở phần Trợ năng", "Open Accessibility")) {
                                AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary)
                                openPrivacy("Accessibility")
                            }
                        }
                    } else if !QuickAccess.shared.isRunning {
                        Label(tr("Đang kết nối lại với Dock của macOS…", "Reconnecting to the macOS Dock…"), systemImage: "clock")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } footer: {
            if !store.config.dockEnabled {
                Text(tr("Mở Cài đặt từ biểu tượng Dockie trên thanh menu để bật lại dock.",
                        "Use the Dockie menu bar icon to open Settings and turn the dock back on."))
            }
        }
    }
}

struct LookTab: View {
    @Bindable var s = Store.shared
    var body: some View {
        Form {
            InterfaceSection()
            if s.config.theme == .ben { Section { Toggle(isOn: $s.config.showBoat) { Text(tr("Thuyền trên mặt nước", "Boat on the river")); Text(tr("Trôi từ trái sang phải trong một ngày. Khi hẹn giờ tập trung, thuyền đi theo phiên.", "The boat crosses the river over the course of a day. During a focus session it tracks the timer.")) } } }
            Section {
                LabeledContent(tr("Cỡ biểu tượng", "Icon size")) { HStack { Slider(value: $s.config.iconSize, in: 32...72); Text("\(Int(s.config.iconSize)) pt").monospacedDigit().frame(width: 48, alignment: .trailing) } }
                Toggle(tr("Phóng to khi rê chuột", "Magnify on hover"), isOn: $s.config.magnifyOn)
                if s.config.magnifyOn { LabeledContent(tr("Mức phóng to", "Magnification")) { HStack { Slider(value: $s.config.magnify, in: 1.1...2); Text("\(Int(s.config.magnify * 100))%").monospacedDigit().frame(width: 48, alignment: .trailing) } } }
                Toggle(tr("Hiện thú nuôi trên dock", "Show pets on the dock"), isOn: Binding(get: { !Pets.shared.hidden }, set: { Pets.shared.hidden = !$0 }))
                Toggle(tr("Hiện tên khi rê chuột", "Show names on hover"), isOn: $s.config.showLabels)
            } footer: { Text(tr("Nếu dock dài hơn màn hình, Dockie tự thu nhỏ biểu tượng cho vừa.", "Dockie shrinks icons to fit the screen when needed.")) }
            ForEach(ThemeGroup.allCases) { g in Section(g.title) { ThemeGrid(ids: g.ids).padding(.vertical, 6) } }
        }
    }
}

struct ReplaceToggle: View {
    @Bindable var s = Store.shared
    var body: some View {
        Toggle(isOn: Binding(get: { s.config.replaceDock }, set: { AppDelegate.shared.setReplace($0) })) {
            Text(tr("Thay Dock của macOS", "Replace the macOS Dock")); Text(tr("Dock cũ ẩn đi và Dockie mở cùng máy. Tắt mục này hoặc thoát Dockie thì Dock cũ trở lại như trước.", "Hide the macOS Dock and open Dockie at login. Turn this off or quit Dockie to restore the original Dock."))
        }.fixedSize(horizontal: false, vertical: true).disabled(!s.config.dockEnabled)
    }
}

/// Chừa chỗ cho dock khi luôn hiện.
struct RoomRow: View {
    @Bindable var s = Store.shared
    var body: some View {
        Picker(selection: Binding(get: { s.config.room }, set: { s.config.room = $0; if $0 != .none, !AXIsProcessTrusted() { ask() } })) { ForEach(RoomMode.allCases, id: \.self) { Text($0.title).tag($0) } } label: { Text(tr("Cửa sổ dừng ở đâu", "Window spacing")); Text(tr("Áp dụng cho cửa sổ phóng to hoặc xếp chạm đáy màn hình. Cửa sổ bạn tự kéo xuống thấp thì để yên.", "Applies to maximized windows and tiles at the bottom of the screen. Windows you position manually stay in place.")) }
        if s.config.room != .none { TimelineView(.periodic(from: .now, by: 2)) { _ in
            if !AXIsProcessTrusted() { HStack { Text(tr("Cần quyền Trợ năng để co cửa sổ lại. Chưa cho phép thì cửa sổ vẫn nằm dưới dock.", "Allow Accessibility so Dockie can resize windows to keep them above the dock.")).font(.callout).foregroundStyle(.secondary); Spacer(); Button(tr("Mở phần Trợ năng", "Open Accessibility")) { ask(); openPrivacy("Accessibility") } } }
        } }
    }
    private func ask() { AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) }
}

struct DockTab: View {
    @Bindable var s = Store.shared
    var body: some View {
        Form {
            Section { ReplaceToggle(); LoginToggle() }
            Section {
                Picker(selection: $s.config.hideMode) { ForEach(HideMode.allCases, id: \.self) { Text($0.title).tag($0) } } label: { Text(tr("Ẩn hiện", "Visibility")); Text(s.config.hideMode.detail) }
                if s.config.hideMode == .always { RoomRow() }
                Toggle(tr("Hiện trên mọi màn hình", "Show on all displays"), isOn: $s.config.allScreens)
                Toggle(tr("Hiện ứng dụng đang mở chưa ghim", "Show unpinned running apps"), isOn: $s.config.showOtherRunning)
            }
            Section {
                Toggle(isOn: Binding(get: { s.config.badges }, set: { v in
                    s.config.badges = v
                    if v && !AXIsProcessTrusted() { AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary) }
                    Apps.shared.setBadges(s.config.dockEnabled && v)
                })) { Text(tr("Số thông báo và danh sách cửa sổ", "Notification badges and window lists")); Text(tr("Cần quyền Trợ năng. Số lấy từ Dock macOS, danh sách cửa sổ nằm trong trình đơn chuột phải.", "Allow Accessibility to read badges from the macOS Dock and list windows in each app’s context menu.")) }
                if s.config.badges { TimelineView(.periodic(from: .now, by: 2)) { _ in
                    if !AXIsProcessTrusted() { HStack { Text(tr("macOS chưa cho phép. Nếu Dockie đã có trong danh sách, xoá bằng nút trừ rồi thêm lại.", "Access is still blocked. If Dockie is already listed, remove it and add it again.")).font(.callout).foregroundStyle(.secondary); Spacer(); Button(tr("Mở phần Trợ năng", "Open Accessibility")) { openPrivacy("Accessibility") } } }
                    else { Label(tr("Đã được phép", "Access granted"), systemImage: "checkmark.circle").foregroundStyle(.secondary) }
                }
                    Toggle(isOn: $s.config.ring) { Text(tr("Nhảy khi có thông báo mới", "Bounce for new notifications")); Text(tr("Dock đang ẩn thì riêng biểu tượng nhảy lên từ mép dưới. Bấm vào để mở app.", "When the dock is hidden, the icon bounces at the bottom of the screen. Click it to open the app.")) }
                }
            }
        }
    }
}

struct WorkspaceTab: View {
    @Bindable var s = Store.shared
    static let symbols = ["sun.max", "paintbrush.pointed", "chevron.left.forwardslash.chevron.right", "briefcase", "book", "music.note", "gamecontroller", "house", "camera", "film", "graduationcap", "moon", "leaf", "bolt", "heart", "star"]
    var body: some View {
        Form {
            Section {
                Picker(tr("Đang sửa", "Editing"), selection: $s.config.current) { ForEach(s.config.workspaces) { Label($0.displayName, systemImage: $0.symbol).tag($0.id) } }
                HStack {
                    Button(tr("Thêm không gian", "Add Workspace")) { let w = Workspace(name: tr("Không gian \(s.config.workspaces.count + 1)", "Workspace \(s.config.workspaces.count + 1)"), symbol: "star", apps: [Store.finder], folders: [], widgets: [.music, .clock]); s.config.workspaces.append(w); s.config.current = w.id }
                    Button(tr("Xoá không gian này", "Delete Workspace"), role: .destructive) { let i = s.wsIndex; let next = s.config.workspaces[i == 0 ? 1 : i - 1].id; let id = s.config.current; s.config.current = next; s.config.workspaces.removeAll { $0.id == id } }.disabled(s.config.workspaces.count < 2)
                }
            } footer: { Text(tr("⌃⌥1 đến ⌃⌥9 chuyển thẳng, ⌃⌥W sang không gian kế tiếp. Lăn chuột trên biểu tượng đầu dock cũng được. ⌃⌥S chụp vùng, ⌃⌥R quay hoặc dừng quay, ⌃⌥M ghi âm.", "Use ⌃⌥1 through ⌃⌥9 to switch workspaces, ⌃⌥W to cycle, or scroll over the first dock icon. Use ⌃⌥S for a screenshot, ⌃⌥R for screen recording and ⌃⌥M for audio.")) }
            Section {
                TextField(tr("Tên", "Name"), text: Binding(get: { s.ws.displayName }, set: { s.ws.displayName = $0 }))
                LabeledContent(tr("Biểu tượng", "Icon")) { LazyVGrid(columns: Array(repeating: GridItem(.fixed(32), spacing: 4), count: 8), spacing: 4) { ForEach(Self.symbols, id: \.self) { x in
                    Button { s.ws.symbol = x } label: { Image(systemName: x).frame(width: 32, height: 28).background(s.ws.symbol == x ? Color.accentColor.opacity(0.25) : .clear, in: RoundedRectangle(cornerRadius: 7)).contentShape(Rectangle()) }.buttonStyle(.plain) } } }
            }
            Section(tr("Tiện ích", "Widgets")) {
                LabeledContent(s.ws.widgets.isEmpty ? tr("Chưa có tiện ích nào", "No widgets yet") : s.ws.widgets.map(\.title).joined(separator: ", ")) { Button(tr("Sắp xếp…", "Arrange…")) { AppDelegate.shared.openSettings(.widgets) } }
            }
            Section(tr("Ứng dụng", "Apps")) {
                List { ForEach(s.ws.apps, id: \.self) { p in
                    HStack { Image(nsImage: Apps.shared.icon(p)).resizable().frame(width: 24, height: 24); Text(Apps.shared.name(p)); Spacer(); Button { s.ws.apps.removeAll { $0 == p } } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless).accessibilityLabel(tr("Bỏ \(Apps.shared.name(p))", "Remove \(Apps.shared.name(p))")) }
                }.onMove { s.ws.apps.move(fromOffsets: $0, toOffset: $1) } }
                HStack {
                    Button(tr("Thêm ứng dụng…", "Add Apps…")) { pick(apps: true) }
                    Button(tr("Lấy từ Dock macOS", "Import from macOS Dock")) { let d = Store.systemDock().apps; s.ws.apps += d.filter { !s.ws.apps.contains($0) } }
                }
            }
            Section(tr("Thư mục", "Folders")) {
                ForEach(s.ws.folders, id: \.self) { p in HStack { Image(nsImage: Apps.shared.icon(p)).resizable().frame(width: 24, height: 24); Text(Apps.shared.name(p)); Spacer(); Button { s.ws.folders.removeAll { $0 == p } } label: { Image(systemName: "minus.circle") }.buttonStyle(.borderless).accessibilityLabel(tr("Bỏ \(Apps.shared.name(p))", "Remove \(Apps.shared.name(p))")) } }
                Button(tr("Thêm thư mục…", "Add Folders…")) { pick(apps: false) }
            }
        }
    }
    private func pick(apps: Bool) {
        let o = NSOpenPanel(); o.allowsMultipleSelection = true; o.canChooseDirectories = !apps; o.canChooseFiles = apps; o.prompt = tr("Thêm", "Add")
        if apps { o.allowedContentTypes = [.application]; o.directoryURL = URL(fileURLWithPath: "/Applications") }
        guard o.runModal() == .OK else { return }
        for u in o.urls.map(\.path) { if apps { if !s.ws.apps.contains(u) { s.ws.apps.append(u) } } else if !s.ws.folders.contains(u) { s.ws.folders.append(u) } }
    }
}

struct LanguagePicker: View {
    @Bindable private var store = Store.shared
    var body: some View {
        Picker(tr("Ngôn ngữ", "Language"), selection: $store.config.language) {
            ForEach(AppLanguage.allCases, id: \.self) { Text($0.name).tag($0) }
        }
    }
}

struct GeneralTab: View {
    var body: some View {
        Form {
            Section { LanguagePicker(); LoginToggle() }
            UpdateSection()
            Section(tr("Dữ liệu ra ngoài máy", "Network access")) {
                LabeledContent(tr("Thời tiết", "Weather"), value: tr("Gửi toạ độ thành phố tới Open-Meteo", "Sends city coordinates to Open-Meteo"))
                LabeledContent(tr("Lời bài hát", "Lyrics"), value: tr("Gửi tên bài và ca sĩ tới LRCLIB khi bạn mở lời", "Sends title and artist to LRCLIB when you open lyrics"))
                LabeledContent(tr("Cập nhật", "Updates"), value: tr("Hỏi GitHub xem có bản mới không", "Checks GitHub for updates"))
                LabeledContent(tr("Bài trên trình duyệt", "Browser media"), value: tr("Hỏi YouTube, SoundCloud tên kênh và ảnh bìa", "Fetches channel names and artwork from YouTube and SoundCloud"))
                LabeledContent(tr("Bìa đĩa Spotify", "Spotify artwork"), value: tr("Tải từ máy chủ ảnh của Spotify", "Downloads artwork from Spotify"))
            }
            Section { Button(tr("Thoát Dockie", "Quit Dockie")) { NSApp.terminate(nil) } }
        }
    }
}

struct WelcomeView: View {
    var done: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(tr("Chào mừng tới Dockie", "Welcome to Dockie")).font(.system(size: 26, weight: .semibold))
                    Spacer()
                    LanguagePicker().labelsHidden().fixedSize()
                }
                Text(tr("Ứng dụng trong Dock của bạn đã có sẵn ở đây. Chọn một giao diện để bắt đầu.", "Your Dock apps are already here. Pick a theme to get started.")).font(.system(size: 14)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            ThemeGrid(ids: Theme.featured)
            ReplaceToggle().toggleStyle(.switch).padding(14).background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            HStack { Text(tr("Còn \(Theme.list.count - Theme.featured.count) giao diện nữa trong Cài đặt.", "Find \(Theme.list.count - Theme.featured.count) more themes in Settings.")).font(.system(size: 13)).foregroundStyle(.secondary); Spacer(); Button(tr("Bắt đầu dùng", "Get Started"), action: done).buttonStyle(.borderedProminent).controlSize(.large).keyboardShortcut(.defaultAction) }
        }.padding(26).frame(width: 540)
    }
}
