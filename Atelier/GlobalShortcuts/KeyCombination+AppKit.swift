import AppKit
import AtelierCore
import Carbon.HIToolbox
import SwiftUI

extension KeyCombination {
    /// The keys of a key press, or `nil` for a key that types nothing a menu can match.
    init?(event: NSEvent) {
        let modifiers = KeyModifiers(event.modifierFlags)
        let keyCode = event.keyCode
        if let named = NamedKey(keyCode: keyCode) {
            self.init(named, modifiers)
            return
        }
        guard let characters = event.characters(byApplyingModifiers: []),
              let scalar = characters.unicodeScalars.first,
              CharacterSet.controlCharacters.contains(scalar) == false,
              // Keys AppKit reports in the function-key range, such as F13 or Help.
              (0xF700...0xF8FF).contains(scalar.value) == false
        else { return nil }
        self.init(ShortcutKey(keyCode: keyCode, character: characters), modifiers)
    }

    /// The keys as menus write them, with the space bar named in the user's language.
    var symbols: String {
        symbols(spaceName: Self.spaceName)
    }

    /// The keys as the user sees them where they work. A menu shortcut matches the character it
    /// was recorded with. A global shortcut matches the key's place on the keyboard, so it shows
    /// what that key types on the layout selected now: ⌃⌥O recorded on a US keyboard is ⌃⌥R on
    /// Dvorak.
    func symbols(in scope: ShortcutScope) -> String {
        (onLayout(for: scope) ?? self).symbols
    }

    /// `nil` when the layout has no character for the key of a global shortcut: a menu item
    /// with the recorded character would answer another key than the hot key.
    func keyboardShortcut(in scope: ShortcutScope) -> KeyboardShortcut? {
        onLayout(for: scope)?.keyboardShortcut
    }

    private func onLayout(for scope: ShortcutScope) -> KeyCombination? {
        // The number row keeps its digit: its keycaps show it on every layout, also French
        // AZERTY where the digit is the shifted character.
        guard scope == .global, key.typesCharacter, key.named == nil, key.digit == nil else { return self }
        return KeyboardLayout.shared.character(forKeyCode: key.keyCode).map {
            KeyCombination(ShortcutKey(keyCode: key.keyCode, character: $0), modifiers)
        }
    }

    static var spaceName: String {
        String(localized: "Space", comment: "Name of the space bar in a keyboard shortcut.")
    }

    var keyboardShortcut: KeyboardShortcut {
        KeyboardShortcut(keyEquivalent, modifiers: eventModifiers)
    }

    var carbonModifiers: UInt32 {
        var carbon = 0
        if modifiers.contains(.control) { carbon |= controlKey }
        if modifiers.contains(.option) { carbon |= optionKey }
        if modifiers.contains(.shift) { carbon |= shiftKey }
        if modifiers.contains(.command) { carbon |= cmdKey }
        return UInt32(carbon)
    }

    private var eventModifiers: SwiftUI.EventModifiers {
        var result: SwiftUI.EventModifiers = []
        if modifiers.contains(.control) { result.insert(.control) }
        if modifiers.contains(.option) { result.insert(.option) }
        if modifiers.contains(.shift) { result.insert(.shift) }
        if modifiers.contains(.command) { result.insert(.command) }
        return result
    }

    private var keyEquivalent: KeyEquivalent {
        if let named = key.named {
            switch named {
            case .tab: return .tab
            case .space: return .space
            case .returnKey: return .return
            case .escape: return .escape
            case .delete: return .delete
            case .forwardDelete: return .deleteForward
            case .leftArrow: return .leftArrow
            case .rightArrow: return .rightArrow
            case .downArrow: return .downArrow
            case .upArrow: return .upArrow
            case .home: return .home
            case .end: return .end
            case .pageUp: return .pageUp
            case .pageDown: return .pageDown
            default:
                if let number = named.functionNumber, let scalar = UnicodeScalar(NSF1FunctionKey - 1 + number) {
                    return KeyEquivalent(Character(scalar))
                }
            }
        }
        return KeyEquivalent(key.character?.first ?? " ")
    }
}
