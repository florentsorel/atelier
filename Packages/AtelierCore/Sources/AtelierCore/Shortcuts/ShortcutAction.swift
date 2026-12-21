/// An action of the app that a shortcut can trigger. The keys that go to tasks 1 to 9 are one
/// family, `ShortcutSlot.taskNumbers`, not nine actions.
public enum ShortcutAction: String, CaseIterable, Hashable, Codable, CodingKeyRepresentable, Sendable {
    case newTask
    case launchTask
    case interruptTurn
    case stopSession
    case archiveTask
    case allowPermission
    case denyPermission
    case sendMessage
    case detachAgent
    case attachAgent
    case toggleAttentionPanel
    case nextWaitingTask
    case overview
    case newUpcomingTask
    case voiceLabHoldToTalk

    public var scope: ShortcutScope {
        switch self {
        case .nextWaitingTask, .overview, .newUpcomingTask, .voiceLabHoldToTalk: .global
        default: .menu
        }
    }

    /// The keys an action has until the user changes them. `nil`: none by default.
    public var defaultKeys: KeyCombination? {
        switch self {
        case .newTask: KeyCombination(.character("n", keyCode: 45), .command)
        case .launchTask: KeyCombination(.character("r", keyCode: 15), .command)
        // ⌘. is the Mac's usual "stop what you are doing".
        case .interruptTurn: KeyCombination(.character(".", keyCode: 47), .command)
        case .stopSession: KeyCombination(.character(".", keyCode: 47), [.command, .shift])
        case .archiveTask: KeyCombination(.character("a", keyCode: 0), [.control, .command])
        // Allowing runs what the agent asked for, so it takes a deliberate chord and never
        // Return, which a user typing elsewhere could press by accident.
        case .allowPermission: KeyCombination(.character("y", keyCode: 16), [.option, .command])
        case .denyPermission: KeyCombination(.character("n", keyCode: 45), [.option, .command])
        case .sendMessage: KeyCombination(.returnKey, .command)
        case .detachAgent, .attachAgent, .toggleAttentionPanel: nil
        case .nextWaitingTask: KeyCombination(.tab, .control)
        case .overview: KeyCombination(.character("o", keyCode: 31), ShortcutSlot.defaultTaskModifiers)
        case .newUpcomingTask: KeyCombination(.character("n", keyCode: 45), ShortcutSlot.defaultTaskModifiers)
        // The plan's push-to-talk key. While it is held by Atelier, ⌥Space no longer types a
        // non-breaking space in other apps.
        case .voiceLabHoldToTalk: KeyCombination(.space, .option)
        }
    }
}
