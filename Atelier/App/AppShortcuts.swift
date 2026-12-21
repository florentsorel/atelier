import SwiftUI

/// Every keyboard shortcut of the app, in one place, so that they cannot collide unseen and
/// so that Settings can later make them changeable.
enum AppShortcuts {
    static let newTask = KeyboardShortcut("n", modifiers: .command)
    static let launchTask = KeyboardShortcut("r", modifiers: .command)
    /// ⌘. is the Mac's usual "stop what you are doing".
    static let interruptTurn = KeyboardShortcut(".", modifiers: .command)
    static let stopSession = KeyboardShortcut(".", modifiers: [.command, .shift])
    static let archiveTask = KeyboardShortcut("a", modifiers: [.command, .control])
    /// Allowing runs what the agent asked for, so it takes a deliberate chord and never
    /// Return, which a user typing elsewhere could press by accident.
    static let allowPermission = KeyboardShortcut("y", modifiers: [.command, .option])
    static let denyPermission = KeyboardShortcut("n", modifiers: [.command, .option])
    static let sendMessage = KeyboardShortcut(.return, modifiers: .command)
}
