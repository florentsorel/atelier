/// One key of the keyboard, as a shortcut uses it.
///
/// The key code is the key's place on the keyboard, whatever the layout: global hot keys match
/// it. The character is what the key types on the layout it was recorded with: menus match it.
/// Both are kept because a shortcut is one or the other depending on where it works.
public struct ShortcutKey: Hashable, Codable, Sendable {
    /// A macOS virtual key code.
    public var keyCode: UInt16
    /// What the key types with no modifier, lowercased. `nil` for a key that types no
    /// character, such as Tab, an arrow or F1.
    public var character: String?

    public init(keyCode: UInt16, character: String?) {
        self.keyCode = keyCode
        self.character = character?.lowercased()
    }

    public init(_ named: NamedKey) {
        self.init(keyCode: named.keyCode, character: named == .space ? " " : nil)
    }

    /// A key that types a character, at its place on a US keyboard.
    public static func character(_ character: String, keyCode: UInt16) -> ShortcutKey {
        ShortcutKey(keyCode: keyCode, character: character)
    }

    private enum CodingKeys: String, CodingKey {
        case keyCode, character
    }

    /// Goes through `init(keyCode:character:)`, so that a saved character is lowercased like a
    /// recorded one.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let character = try container.decodeIfPresent(String.self, forKey: .character)
        self.init(keyCode: try container.decode(UInt16.self, forKey: .keyCode), character: character?.isEmpty == true ? nil : character)
    }

    /// The named key at this key code, for the keys that have a name rather than a character.
    public var named: NamedKey? {
        NamedKey(keyCode: keyCode)
    }

    public var typesCharacter: Bool {
        character != nil
    }

    /// The keys 1 to 9 of the number row, by their place on the keyboard: on a French layout
    /// they type `&é"'(-è_ç` without Shift, and they are still the task keys.
    public var digit: Int? {
        ShortcutKey.digitKeyCodes.firstIndex(of: keyCode).map { $0 + 1 }
    }

    /// The number row's keys 1 to 9 (`kVK_ANSI_1` to `kVK_ANSI_9`).
    public static let digitKeyCodes: [UInt16] = [18, 19, 20, 21, 23, 22, 26, 28, 25]

    public static func digit(_ number: Int) -> ShortcutKey? {
        guard (1...9).contains(number) else { return nil }
        return .character(String(number), keyCode: digitKeyCodes[number - 1])
    }
}
