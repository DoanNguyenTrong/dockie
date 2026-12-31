import AppKit
import SwiftUI

struct MusicPanel: Seen {
    @State private var showLyrics = false
    private let media = Music.shared

    var seen: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                if media.sources.isEmpty {
                    Label(WidgetKind.music.title, systemImage: "waveform").font(.headline)
                } else {
                    sourceMenu
                }
                Spacer(minLength: 0)
                if media.tabs.count > 1 { tabMenu }
                Button { media.listen(immediate: true) } label: {
                    Image(systemName: "arrow.clockwise").frame(width: 16, height: 16)
                        .symbolEffect(.rotate, isActive: media.refreshing)
                }
                .buttonStyle(Ghost(pad: 5))
                .help(tr("Tìm nguồn phát", "Refresh sources"))
                .accessibilityLabel(tr("Tìm nguồn phát", "Refresh sources"))
            }
            if media.hasTrack {
                track
                if media.canSeek { MediaProgress().id(media.trackID) }
                controls
                if media.commandFailed {
                    Text(tr("Ứng dụng không phản hồi. Hãy mở ứng dụng để điều khiển.", "The player didn’t respond. Open it to control playback."))
                        .foregroundStyle(Theme.dim).font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                if let source = media.source, !media.allowed, source.direct || source.browser {
                    Button(source.browser ? tr("Cho phép đọc tên thẻ từ \(source.app)", "Allow tab titles from \(source.app)")
                           : tr("Cho phép điều khiển \(source.app)", "Allow control of \(source.app)")) { media.requestAccess() }
                }
                if media.usesMediaKeys {
                    if AXIsProcessTrusted() {
                        Group {
                            if let sent = media.sentKey {
                                Label(tr("Đã gửi đến macOS", "Sent to macOS"), systemImage: sent.symbol(playing: media.playing))
                                    .foregroundStyle(.tint)
                            } else {
                                Text(tr("macOS gửi phím điều khiển đến trình phát đang hoạt động.",
                                        "macOS sends media keys to the active player.")).foregroundStyle(Theme.dim)
                            }
                        }.font(.caption).multilineTextAlignment(.center).frame(minHeight: 15)
                    } else {
                        Button(tr("Bật phím phát trong Trợ năng", "Enable media keys in Accessibility")) { openPrivacy("Accessibility") }
                    }
                }
                if showLyrics && media.hasLyrics {
                    if media.lyrics.isEmpty {
                        Text(media.lyricState).font(.callout).foregroundStyle(Theme.dim).frame(height: 60)
                            .follow(media.trackID) { _ in media.loadLyrics() }
                    } else { LyricsView() }
                }
            } else {
                empty
            }
        }
        .frame(width: 328)
        .onAppear { media.listen(immediate: true) }
        .onChange(of: media.source?.id) { showLyrics = false }
    }

    private var sourceMenu: some View {
        Menu {
            Picker(tr("Nguồn phát", "Audio source"), selection: Binding(get: { media.selection.pinned }, set: media.choose)) {
                Text(tr("Tự động", "Automatic")).tag(String?.none)
                Divider()
                ForEach(media.sources, id: \.id) { source in
                    Label(source.app, systemImage: media.selection.active.contains(source.id) ? "waveform" : "pause.fill")
                        .tag(Optional(source.id))
                }
            }.pickerStyle(.inline)
        } label: {
            let automatic = media.selection.pinned == nil
            let label = media.generic && automatic ? tr("Nguồn tự động", "Automatic source") : media.source?.name ?? tr("Tự động", "Automatic")
            Label(label, systemImage: automatic ? "waveform" : "pin.fill").font(.headline).lineLimit(1)
        }
        .menuStyle(.borderlessButton).menuIndicator(.visible).fixedSize(horizontal: false, vertical: true)
        .help(tr("Chọn ứng dụng để hiển thị", "Choose which app to show"))
        .accessibilityLabel(tr("Nguồn phát", "Audio source"))
    }

    private var tabMenu: some View {
        Menu {
            Picker(tr("Thẻ hiển thị", "Displayed tab"), selection: Binding(get: { media.chosenTab }, set: media.chooseTab)) {
                Text(tr("Tự động", "Automatic")).tag(String?.none)
                Divider()
                ForEach(media.tabs, id: \.url) { row in
                    Text(verbatim: row.page.title).lineLimit(1).tag(Optional(row.url))
                }
            }.pickerStyle(.inline)
        } label: {
            Image(systemName: "square.on.square").frame(width: 24, height: 24)
        }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        .help(tr("Chọn thẻ hiển thị", "Choose which tab to show"))
        .accessibilityLabel(tr("Thẻ hiển thị", "Displayed tab"))
    }

    private var track: some View {
        let open = tr("Mở \(media.source?.app ?? "ứng dụng")", "Open \(media.source?.app ?? "player")")
        return Button { media.openSource() } label: {
            HStack(spacing: 12) {
                ArtView(size: 72, radius: 12)
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: media.title).font(.system(size: 16, weight: .semibold)).lineLimit(2)
                    Text(verbatim: media.subtitle).foregroundStyle(Theme.dim).lineLimit(1)
                    if !media.album.isEmpty && media.album != media.title {
                        Text(verbatim: media.album).font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
                    }
                }.multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.up.right").font(.callout).foregroundStyle(Theme.dim)
            }.contentShape(Rectangle())
        }
        .buttonStyle(Ghost(pad: 3)).help(open).accessibilityHint(open)
    }

    private var controls: some View {
        let theme = Store.shared.theme
        return HStack(spacing: 12) {
            ForEach(MusicTileControl.allCases, id: \.rawValue) { control in
                let toggle = control == .toggle
                let title = control.title(playing: media.playing, system: media.usesMediaKeys)
                Button { control.perform() } label: {
                    Image(systemName: control.symbol(playing: media.playing))
                        .font(.system(size: toggle ? 20 : 16, weight: .semibold))
                        .foregroundStyle(toggle ? (theme.tint == nil ? .white : theme.onAccent) : Color.primary)
                        .frame(width: 44, height: 44)
                        .background(toggle ? (theme.tint ?? Color.accentColor) : .clear, in: Circle())
                        .swapping()
                }
                .buttonStyle(Ghost(pad: 1)).help(title).accessibilityLabel(title)
                .keyboardShortcut(toggle ? .space : control == .previous ? .leftArrow : .rightArrow, modifiers: [])
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .trailing) {
            if media.hasLyrics {
                Button { showLyrics.toggle() } label: {
                    Image(systemName: showLyrics ? "quote.bubble.fill" : "quote.bubble").font(.title3)
                }
                .buttonStyle(Ghost()).help(tr("Lời bài hát", "Lyrics")).accessibilityLabel(tr("Lời bài hát", "Lyrics"))
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: "play.rectangle.on.rectangle").font(.system(size: 30)).foregroundStyle(.tint)
            Text(tr("Chưa phát", "Not Playing")).font(.headline)
            Text(tr("Mở nhạc, video hoặc âm thanh trong ứng dụng bất kỳ. Dockie sẽ hiện nguồn phát ở đây.",
                    "Play audio or video in any app. Dockie will show the source here."))
                .multilineTextAlignment(.center).foregroundStyle(Theme.dim).fixedSize(horizontal: false, vertical: true)
            HStack {
                ForEach([Music.Source.apple, .spotify, .init(id: "org.videolan.vlc")], id: \.id) { s in
                    if let url = Player.url(s.id) {
                        Button { Popup.shared.close(); Apps.shared.open(url.path) } label: {
                            HStack(spacing: 5) {
                                Image(nsImage: Apps.shared.icon(url.path)).resizable().frame(width: 18, height: 18)
                                Text(s.app)
                            }
                        }.help(tr("Mở \(s.app)", "Open \(s.app)"))
                    }
                }
            }
        }.padding(.bottom, 6)
    }
}

private struct MediaProgress: View {
    @State private var scrub: Double?
    @State private var hovered = false
    var body: some View {
        let media = Music.shared
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            let duration = max(0.001, media.duration)
            let time = (scrub ?? media.now).clamped(0, duration)
            VStack(spacing: 1) {
                GeometryReader { g in
                    let width = max(1, g.size.width - 12)
                    let x = width * time / duration
                    let thickness: CGFloat = hovered || scrub != nil ? 6 : 4
                    ZStack(alignment: .leading) {
                        Capsule().fill(.primary.opacity(0.18)).frame(width: width, height: thickness)
                        Capsule().fill(.tint).frame(width: x, height: thickness)
                        Circle().fill(.tint).frame(width: 12, height: 12)
                            .scaleEffect(hovered || scrub != nil ? 1 : 0.68)
                            .offset(x: x - 6)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle()).onHover { hovered = $0 }
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { scrub = (($0.location.x - 6) / width).clamped(0, 1) * duration }
                        .onEnded { drag in
                            media.seek(((drag.location.x - 6) / width).clamped(0, 1) * duration)
                            scrub = nil
                        })
                }.frame(height: 20)
                HStack { Text(VN.clock(time)); Spacer(); Text(VN.clock(duration)) }
                    .font(.caption).monospacedDigit().foregroundStyle(Theme.dim)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tr("Vị trí phát", "Playback position"))
            .accessibilityValue("\(VN.clock(time)) / \(VN.clock(duration))")
            .accessibilityAdjustableAction { media.seek(time + ($0 == .increment ? 10 : -10)) }
        }
    }
}
