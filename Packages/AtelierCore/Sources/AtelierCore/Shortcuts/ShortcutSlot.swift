/// One row of the shortcut settings: an action, or the family of keys that go to tasks 1 to 9.
public enum ShortcutSlot: Hashable, Sendable {
    case action(ShortcutAction)
    /// The modifiers held with a digit from 1 to 9 to go to that task.
    case taskNumbers

    public var scope: ShortcutScope {
        switch self {
        case .action(let action): action.scope
        case .taskNumbers: .global
        }
    }

    /// Every slot, in the order the settings list them.
    public static var all: [ShortcutSlot] {
        ShortcutAction.allCases.map(ShortcutSlot.action) + [.taskNumbers]
    }

    /// ⌃⌥ and not ⌥ alone: an exclusive hot key takes its keys from every app, and ⌥ with a
    /// digit or a letter types a character on many layouts (`{` on French ⌥5, brackets on
    /// German ⌥5 to ⌥9, the `~` dead key on ⌥N).
    public static let defaultTaskModifiers: KeyModifiers = [.control, .option]
}
