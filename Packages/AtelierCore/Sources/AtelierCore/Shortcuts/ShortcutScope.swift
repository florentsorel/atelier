/// Where a shortcut works.
public enum ShortcutScope: Hashable, Sendable {
    /// A menu item's shortcut: it works while Atelier is the active app.
    case menu
    /// A global hot key: it works whichever app is in front, on any Space.
    case global
}
