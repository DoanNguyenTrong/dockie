import Foundation
import Observation
import os

enum AppLanguage: String, CaseIterable, Codable {
    case vi, en

    var name: String { self == .vi ? "Tiếng Việt" : "English" }
    var locale: Locale { Locale(identifier: self == .vi ? "vi_VN" : "en_US") }

    // Keep localization independent of Store initialization and unrelated configuration edits.
    // SwiftUI tracks reads. Background error callbacks can safely read the same selection.
    @Observable fileprivate final class Selection {
        @ObservationIgnored private let value = OSAllocatedUnfairLock(initialState: AppLanguage.vi)
        var language: AppLanguage {
            get {
                access(keyPath: \.language)
                return value.withLock { $0 }
            }
            set {
                withMutation(keyPath: \.language) { value.withLock { $0 = newValue } }
            }
        }
    }

    private static let selection = Selection()
    static var current: AppLanguage {
        get { selection.language }
        set { if current != newValue { selection.language = newValue } }
    }
}

func tr(_ vi: @autoclosure () -> String, _ en: @autoclosure () -> String) -> String {
    switch AppLanguage.current {
    case .vi: vi()
    case .en: en()
    }
}
