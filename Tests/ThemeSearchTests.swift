import Foundation

/// Tests/run.sh Tests/ThemeSearchTests.swift
@main enum ThemeSearchTests {
    static func main() {
        let ordered = ThemeGroup.allCases.flatMap(\.ids)
        precondition(ThemeSearch.matches("") == ordered)
        precondition(ThemeSearch.matches("\t \n  ") == ordered)
        precondition(ordered.count == ThemeID.allCases.count && Set(ordered) == Set(ThemeID.allCases))
        for group in ThemeGroup.allCases {
            precondition(ThemeSearch.matches("", group: group) == group.ids)
        }

        // Switch the in-memory language only. Neither indexing nor searching requires a Store.
        let original = AppLanguage.current
        defer { AppLanguage.current = original }
        for language in AppLanguage.allCases {
            AppLanguage.current = language
            for theme in Theme.list {
                for name in [theme.names.vi, theme.names.en] {
                    precondition(ThemeSearch.matches(name).first == theme.id, "Exact match lost for \(name)")
                }
            }
            for group in ThemeGroup.allCases {
                precondition(ThemeSearch.matches(group.rawValue) == group.ids)
                precondition(ThemeSearch.matches(group.englishTitle) == group.ids)
            }
            precondition(ThemeSearch.matches("hue").first == .hue)
            precondition(ThemeSearch.matches("  sA\t   Pa\n") == [.sapa])
            precondition(ThemeSearch.matches("sapa").first == .sapa)
            precondition(ThemeSearch.matches("ĐIỆN BIÊN PHỦ".decomposedStringWithCanonicalMapping) == [.dienbien])
            precondition(ThemeSearch.matches("dien bien phu") == [.dienbien])
            precondition(ThemeSearch.matches("Da lat") == [.dalat])
            precondition(ThemeSearch.matches("GLASS") == [.kinh, .kinhtrong, .suong])
            precondition(ThemeSearch.matches("glass cle") == [.kinhtrong])
            precondition(ThemeSearch.matches("dragon").first == .caurong)
            precondition(ThemeSearch.matches("Sài Gòn") == [.saigon, .saigonmua, .gachbong])

            // Terms may span languages, descriptions and category labels.
            precondition(ThemeSearch.matches("sleeping cat") == [.caphe])
            precondition(ThemeSearch.matches("ho guom") == [.hanoi])
            precondition(ThemeSearch.matches("clouds ruộng") == [.sapa])
            precondition(ThemeSearch.matches("history elephant") == [.haibatrung, .quangtrung])
            precondition(ThemeSearch.matches("neon", group: .thegioi) == [.cyberpunk])
            precondition(ThemeSearch.matches("glass", group: .diadiem).isEmpty)
            precondition(ThemeSearch.matches("glass elephant").isEmpty)
        }
        print("Passed theme search in both languages, including accents, ranking, groups and mixed terms.")

        let glass = ThemeSearch.matches("glass")
        precondition(ThemeSearch.neighbor(of: .kinh, step: 1, in: glass) == .kinhtrong)
        precondition(ThemeSearch.neighbor(of: .kinh, step: -1, in: glass) == .suong)
        precondition(ThemeSearch.neighbor(of: .suong, step: 1, in: glass) == .kinh)
        precondition(ThemeSearch.neighbor(of: .kinhtrong, step: -4, in: glass) == .kinh)
        precondition(ThemeSearch.neighbor(of: .kinhtrong, step: 0, in: glass) == .kinhtrong)
        precondition(ThemeSearch.neighbor(of: .hue, step: 1, in: glass) == glass.first)
        precondition(ThemeSearch.neighbor(of: .hue, step: -1, in: glass) == glass.last)
        precondition(ThemeSearch.neighbor(of: .hue, step: -1, in: [.hue]) == .hue)
        precondition(ThemeSearch.neighbor(of: .hue, step: 1, in: []) == nil)
        print("Passed cycling in matching themes, including missing selections and empty results.")
    }
}
