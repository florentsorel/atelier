import AtelierCore
import Foundation

extension KeyCombination {
    /// What else uses these keys on a Mac with default settings, for the hold-to-talk combinations
    /// worth comparing in the Voice Lab.
    var knownHoldToTalkConflict: String? {
        guard key.named == .space else { return nil }
        switch modifiers {
        case [.option]:
            return String(localized: "While Atelier holds it, it no longer types a non-breaking space in other apps. Alfred and some launchers use it by default.", comment: "Known conflict of the Option-Space shortcut.")
        case [.control, .option]:
            return String(localized: "macOS uses it to select the next input source, when that shortcut is on.", comment: "Known conflict of the Control-Option-Space shortcut.")
        case [.option, .command]:
            return String(localized: "macOS uses it to open a Finder search window.", comment: "Known conflict of the Option-Command-Space shortcut.")
        default:
            return nil
        }
    }
}
