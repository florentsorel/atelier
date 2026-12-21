import AtelierCore
import Foundation

extension VoiceCommandLanguage {
    /// The recognition locale for the language. The spike checks France French and US English.
    var locale: Locale {
        switch self {
        case .english: Locale(identifier: "en-US")
        case .french: Locale(identifier: "fr-FR")
        }
    }

    var title: String {
        switch self {
        case .english: String(localized: "English", comment: "Language of voice commands.")
        case .french: String(localized: "French", comment: "Language of voice commands.")
        }
    }
}
