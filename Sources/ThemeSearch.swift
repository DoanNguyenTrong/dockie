import Foundation

enum ThemeSearch {
    private static func normalized(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "đ", with: "d")
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    // Index both translations once. A language change only affects how results are displayed.
    private struct Entry {
        let id: ThemeID
        let group: ThemeGroup
        let names: [String]
        let nameWords: [Substring]
        let words: [Substring]

        init(id: ThemeID, group: ThemeGroup) {
            self.id = id
            self.group = group
            let theme = Theme.all[id]!
            names = [normalized(theme.names.vi), normalized(theme.names.en), id.rawValue]
            nameWords = names.flatMap { $0.split(separator: " ") }
            let details = [theme.notes.vi, theme.notes.en, group.rawValue, group.englishTitle]
            words = nameWords + normalized(details.joined(separator: " ")).split { !$0.isLetter && !$0.isNumber }
        }

        func rank(_ query: String, terms: [Substring]) -> Int? {
            if names.contains(query) { return 0 }
            if names.contains(where: { $0.hasPrefix(query) }) { return 1 }
            if names.contains(where: { $0.contains(query) }) { return 2 }
            // Keep the word being typed partial, but don't match "Sa Pa" to "Sai" and "Patterned".
            guard let last = terms.last else { return nil }
            func matchesAll(_ words: [Substring]) -> Bool {
                terms.dropLast().allSatisfy { words.contains($0) } && words.contains { $0.hasPrefix(last) }
            }
            if matchesAll(nameWords) { return 3 }
            return matchesAll(words) ? 4 : nil
        }
    }

    private static let entries = ThemeGroup.allCases.flatMap { group in
        group.ids.map { Entry(id: $0, group: group) }
    }

    static func matches(_ query: String, group: ThemeGroup? = nil) -> [ThemeID] {
        let phrase = normalized(query)
        guard !phrase.isEmpty else { return group?.ids ?? ThemeGroup.allCases.flatMap(\.ids) }
        let terms = phrase.split(separator: " ")
        // Swift's stable sort preserves catalog order for equally strong matches.
        return entries.compactMap { entry -> (id: ThemeID, rank: Int)? in
            guard group == nil || entry.group == group, let rank = entry.rank(phrase, terms: terms) else { return nil }
            return (entry.id, rank)
        }.sorted { $0.rank < $1.rank }.map(\.id)
    }

    static func neighbor(of selection: ThemeID, step: Int, in ids: [ThemeID]) -> ThemeID? {
        guard let index = ids.firstIndex(of: selection) else { return step < 0 ? ids.last : ids.first }
        return ids[(index + step % ids.count + ids.count) % ids.count]
    }
}
