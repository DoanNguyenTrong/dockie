import SwiftUI

/// Keep the preview, search and navigation in place while the gallery scrolls.
struct ThemeBrowser<Controls: View>: View {
    @Binding var selection: ThemeID
    let isSwitcher: Bool
    @ViewBuilder let controls: () -> Controls

    @State private var query = ""
    @State private var group: ThemeGroup?
    @State private var browsing = false
    @FocusState private var searchFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let ids = ThemeSearch.matches(query, group: group)
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                filters(ids)
                HStack(spacing: 10) {
                    Text(Theme.all[selection]!.name).font(.headline).lineLimit(1)
                    Spacer()
                    if let index = ids.firstIndex(of: selection) {
                        Text("\(index + 1) / \(ids.count)").monospacedDigit().foregroundStyle(.secondary)
                    } else {
                        Text(tr("\(ids.count) kết quả", ids.count == 1 ? "1 match" : "\(ids.count) matches"))
                            .foregroundStyle(.secondary)
                    }
                    ControlGroup {
                        stepButton(-1, in: ids)
                        stepButton(1, in: ids)
                    }
                    .fixedSize()
                    .disabled(ids.isEmpty || ids == [selection])
                }
                AppearancePreview(isSwitcher: isSwitcher)
            }
            .padding(.horizontal, 20).padding(.top, 14)
            if browsing {
                results(ids).frame(maxWidth: .infinity, maxHeight: .infinity).padding(.top, 16)
            } else {
                controls()
            }
        }
    }

    private func stepButton(_ step: Int, in ids: [ThemeID]) -> some View {
        let label = step < 0 ? tr("Chủ đề trước", "Previous theme") : tr("Chủ đề tiếp theo", "Next theme")
        return Button {
            if let next = ThemeSearch.neighbor(of: selection, step: step, in: ids) { selection = next }
        } label: {
            Label(label, systemImage: step < 0 ? "chevron.left" : "chevron.right")
        }.labelStyle(.iconOnly).help(label)
    }

    private func filters(_ ids: [ThemeID]) -> some View {
        let search = tr("Tìm chủ đề", "Search themes")
        return HStack(spacing: 10) {
            HStack(spacing: 6) {
                Button { searchFocused = true } label: { Image(systemName: "magnifyingglass") }
                    .buttonStyle(.plain).accessibilityLabel(search).keyboardShortcut("f", modifiers: .command)
                TextField(search, text: $query)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .onSubmit { if let first = ids.first { selection = first } }
                    .onExitCommand { finishBrowsing() }
                    .onChange(of: searchFocused) { if searchFocused { browsing = true } }
                    .onChange(of: query) { if !query.isEmpty { browsing = true } }
                if query.isEmpty {
                    Text("⌘F").font(.caption).foregroundStyle(.secondary).accessibilityHidden(true)
                } else {
                    Button { query = ""; searchFocused = true } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel(tr("Xóa tìm kiếm", "Clear search"))
                }
            }
            .padding(.horizontal, 9).frame(height: 28)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(searchFocused ? Color.accentColor : .clear, lineWidth: 2))
            Picker(tr("Nhóm chủ đề", "Category"), selection: $group) {
                Text(tr("Tất cả nhóm", "All Categories")).tag(ThemeGroup?.none)
                Divider()
                ForEach(ThemeGroup.allCases) { g in Text(g.title).tag(Optional(g)) }
            }
            .pickerStyle(.menu).labelsHidden().fixedSize()
            .onChange(of: group) { if group != nil { browsing = true } }
            Button(browsing ? tr("Xong", "Done") : tr("Duyệt", "Browse")) {
                if browsing { finishBrowsing() } else { browsing = true }
            }
        }
    }

    private func finishBrowsing() {
        searchFocused = false
        query = ""
        group = nil
        browsing = false
    }

    @ViewBuilder private func results(_ ids: [ThemeID]) -> some View {
        if ids.isEmpty {
            ContentUnavailableView {
                Label(tr("Không tìm thấy chủ đề", "No matching themes"), systemImage: "magnifyingglass")
            } actions: {
                Button(tr("Xóa bộ lọc", "Clear filters")) { query = ""; group = nil; searchFocused = true }
            }
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    ThemeGrid(ids: ids, selection: $selection, isSwitcher: isSwitcher)
                        .padding(.horizontal, 20).padding(.bottom, 16)
                }
                .onChange(of: ids, initial: true) { _, matches in
                    if query.isEmpty, matches.contains(selection) {
                        proxy.scrollTo(selection.id, anchor: .center)
                    } else if let first = matches.first {
                        proxy.scrollTo(first.id, anchor: .top)
                    }
                }
                .onChange(of: selection) {
                    withAnimation(reduceMotion ? nil : .snappy) { proxy.scrollTo(selection.id) }
                }
            }
        }
    }
}
