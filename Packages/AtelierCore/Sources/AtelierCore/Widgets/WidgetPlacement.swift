/// Where a widget lives: inside its task's main window, or in a window of its own.
public enum WidgetPlacement: String, Sendable, Codable {
    case docked
    case detached
}
