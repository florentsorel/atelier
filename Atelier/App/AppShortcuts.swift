import Carbon.HIToolbox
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

    // MARK: Global shortcuts

    /// They work from any app. None of them answers a permission: that is done on screen,
    /// with the exact command in view.
    static let nextWaitingTask = GlobalShortcut(
        action: .nextWaitingTask,
        keyCode: UInt32(kVK_Tab),
        carbonModifiers: UInt32(controlKey),
        keyboardShortcut: KeyboardShortcut(.tab, modifiers: .control),
        symbols: "⌃⇥"
    )
    static let overview = taskShortcut(.overview, keyCode: kVK_ANSI_O, key: "o", symbol: "O")
    static let newUpcomingTask = taskShortcut(.newUpcomingTask, keyCode: kVK_ANSI_N, key: "n", symbol: "N")
    /// ⌃⌥1 to ⌃⌥9, the tasks in creation order.
    static let taskNumbers: [GlobalShortcut] = [
        kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
        kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9,
    ].enumerated().map { offset, keyCode in
        let number = String(offset + 1)
        return taskShortcut(.task(number: offset + 1), keyCode: keyCode, key: KeyEquivalent(Character(number)), symbol: number)
    }

    /// The modifiers of the shortcuts that go to a task, show the overview or create a task.
    /// ⌃⌥ and not ⌥ alone: an exclusive hot key takes its keys from every app, and ⌥ with a
    /// digit or a letter types a character on many layouts (`{` on French ⌥5, brackets on
    /// German ⌥5 to ⌥9, the `~` dead key on ⌥N).
    private static let taskModifiers = (carbon: UInt32(controlKey | optionKey), menu: EventModifiers([.control, .option]), symbols: "⌃⌥")

    private static func taskShortcut(_ action: GlobalShortcut.Action, keyCode: Int, key: KeyEquivalent, symbol: String) -> GlobalShortcut {
        GlobalShortcut(
            action: action,
            keyCode: UInt32(keyCode),
            carbonModifiers: taskModifiers.carbon,
            keyboardShortcut: KeyboardShortcut(key, modifiers: taskModifiers.menu),
            symbols: taskModifiers.symbols + symbol
        )
    }

    static var global: [GlobalShortcut] {
        [nextWaitingTask] + taskNumbers + [overview, newUpcomingTask]
    }

    static func global(_ action: GlobalShortcut.Action) -> GlobalShortcut? {
        global.first { $0.action == action }
    }
}
