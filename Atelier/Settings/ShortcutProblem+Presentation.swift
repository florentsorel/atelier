import AtelierCore
import Foundation

extension ShortcutProblem {
    /// Why the keys were not taken, and what to do instead.
    func message(keys: KeyCombination) -> String {
        let symbols = keys.symbols
        switch self {
        case .needsModifier:
            return String(localized: "Add ⌃ or ⌘ to the key: a key alone would act while you type.", comment: "Shortcut recording refused: a key without modifiers.")
        case .textEditing:
            return String(localized: "\(symbols) moves, selects or deletes text in every app. Choose other keys.", comment: "Shortcut recording refused: one modifier with an arrow, Delete, Return, Home, End or Page Up/Down. The argument is the keys.")
        case .tooFewModifiers:
            return String(localized: "Shortcuts that work anywhere take their keys from every app. Hold two of ⌃, ⌥ and ⌘, or ⇧ with ⌃ or ⌘.", comment: "Shortcut recording refused: a global shortcut with too few modifiers.")
        case .allowNeedsChord:
            return String(localized: "Allowing runs what the agent asked for. Hold ⌘ with ⌃, ⌥ or ⇧, on a key other than Return, Space or Tab.", comment: "Shortcut recording refused for Allow Permission.")
        case .typesCharacter:
            return String(localized: "\(symbols) types a character in every app, such as { with ⌥5 on a French keyboard. Add ⌃ or ⌘.", comment: "Shortcut recording refused: Option or Shift with a key types a character. The argument is the keys.")
        case .reserved(let reserved):
            return reserved.isSystem
                ? String(localized: "macOS uses \(symbols) to \(reserved.purpose).", comment: "Shortcut recording refused: a macOS shortcut. The first argument is the keys, the second what macOS does with them, such as “open Spotlight”.")
                : String(localized: "Every Mac app uses \(symbols) to \(reserved.purpose).", comment: "Shortcut recording refused: a standard menu shortcut. The first argument is the keys, the second what it does, such as “quit”.")
        case .usedBy(let slot):
            return String(localized: "\(symbols) is already the shortcut of “\(slot.title)”. Change that one first.", comment: "Shortcut recording refused: another Atelier shortcut has these keys. The first argument is the keys, the second the other shortcut's name.")
        case .notADigit:
            return String(localized: "Hold the modifiers and press a digit from 1 to 9.", comment: "Shortcut recording refused for the task keys: the key was not a digit.")
        }
    }

    /// A saved shortcut that collides now, shown on its row.
    var standingMessage: String {
        switch self {
        case .usedBy(let slot):
            String(localized: "Same keys as “\(slot.title)”: only one of them works. Change one.", comment: "Shown under a shortcut whose keys another Atelier shortcut also has. The argument is the other shortcut's name.")
        case .reserved(let reserved):
            String(localized: "These keys are used to \(reserved.purpose). Choose other keys.", comment: "Shown under a saved shortcut whose keys macOS or a standard menu uses. The argument says what they do, such as “quit”.")
        case .needsModifier, .typesCharacter, .textEditing, .tooFewModifiers, .allowNeedsChord, .notADigit:
            String(localized: "These keys cannot be a shortcut. Choose other keys.", comment: "Shown under a saved shortcut whose keys are not allowed.")
        }
    }
}
