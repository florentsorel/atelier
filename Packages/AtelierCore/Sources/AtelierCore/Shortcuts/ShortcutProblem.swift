/// Why keys cannot be a shortcut of the app.
public enum ShortcutProblem: Hashable, Sendable {
    /// A key alone, other than a function key: it would fire while the user types.
    case needsModifier
    /// ⌥ or ⇧ with a key that types a character: the character could no longer be typed.
    case typesCharacter
    /// One modifier with a key that moves, selects or deletes in text, such as ⇧← or ⌥⌫.
    case textEditing
    /// A shortcut that works anywhere with too few modifiers: it would take keys every app
    /// needs, such as ⌃C in a terminal.
    case tooFewModifiers
    /// Allow Permission without a deliberate chord.
    case allowNeedsChord
    /// macOS or a standard menu item uses these keys.
    case reserved(ReservedShortcut)
    /// Another shortcut of Atelier uses these keys.
    case usedBy(ShortcutSlot)
    /// The keys that go to tasks are modifiers with a digit from 1 to 9.
    case notADigit
}
