import Carbon.HIToolbox
import Foundation

/// The shortcuts the Voice Lab can register to hold and talk. ⌥Space is the plan's choice; the
/// others are there to compare conflicts with the system and with other apps.
enum HoldToTalkShortcut: String, CaseIterable, Identifiable {
    case optionSpace
    case shiftOptionSpace
    case controlOptionSpace
    case commandOptionSpace

    var id: Self { self }

    var keyCode: UInt32 { UInt32(kVK_Space) }

    var carbonModifiers: UInt32 {
        switch self {
        case .optionSpace: UInt32(optionKey)
        case .shiftOptionSpace: UInt32(shiftKey | optionKey)
        case .controlOptionSpace: UInt32(controlKey | optionKey)
        case .commandOptionSpace: UInt32(cmdKey | optionKey)
        }
    }

    /// The modifier symbols, in the order macOS menus show them.
    var modifierSymbols: String {
        switch self {
        case .optionSpace: "⌥"
        case .shiftOptionSpace: "⇧⌥"
        case .controlOptionSpace: "⌃⌥"
        case .commandOptionSpace: "⌥⌘"
        }
    }

    static var spaceKeyName: String {
        String(localized: "Space", comment: "Name of the space bar in a keyboard shortcut.")
    }

    var title: String { "\(modifierSymbols)\(Self.spaceKeyName)" }

    /// What else uses this shortcut on a Mac with default settings.
    var knownConflict: String? {
        switch self {
        case .optionSpace:
            String(localized: "While Atelier holds it, it no longer types a non-breaking space in other apps. Alfred and some launchers use it by default.", comment: "Known conflict of the Option-Space shortcut.")
        case .shiftOptionSpace:
            nil
        case .controlOptionSpace:
            String(localized: "macOS uses it to select the next input source, when that shortcut is on.", comment: "Known conflict of the Control-Option-Space shortcut.")
        case .commandOptionSpace:
            String(localized: "macOS uses it to open a Finder search window.", comment: "Known conflict of the Option-Command-Space shortcut.")
        }
    }
}
