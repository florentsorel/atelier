/// A key with the modifiers held with it, such as ⌃⌥O.
public struct KeyCombination: Hashable, Codable, Sendable {
    public var key: ShortcutKey
    public var modifiers: KeyModifiers

    public init(_ key: ShortcutKey, _ modifiers: KeyModifiers) {
        self.key = key
        self.modifiers = modifiers
    }

    public init(_ named: NamedKey, _ modifiers: KeyModifiers) {
        self.init(ShortcutKey(named), modifiers)
    }

    /// The keys as menus write them. `spaceName` is the word for the space bar in the user's
    /// language.
    public func symbols(spaceName: String) -> String {
        modifiers.symbols + keySymbol(spaceName: spaceName)
    }

    public func keySymbol(spaceName: String) -> String {
        if let named = key.named, named == .space || key.character == nil {
            return named.symbol ?? spaceName
        }
        return key.character?.uppercased() ?? "?"
    }

    /// Whether pressing one would also press the other where they work. Menus match the
    /// character a key types, global hot keys match its place on the keyboard. A key that types
    /// no character is the same key on every layout.
    public static func collide(_ a: KeyCombination, _ aScope: ShortcutScope, _ b: KeyCombination, _ bScope: ShortcutScope) -> Bool {
        guard a.modifiers == b.modifiers else { return false }
        if let first = a.key.character, let second = b.key.character, first == second {
            return true
        }
        guard a.key.keyCode == b.key.keyCode else { return false }
        return aScope == .global || bScope == .global || a.key.character == nil || b.key.character == nil
    }
}
