import AtelierCore
import Foundation

extension ShortcutSlot {
    /// The action's name, as its menu item says it.
    var title: String {
        switch self {
        case .taskNumbers:
            String(localized: "Go to Task 1 to 9", comment: "Shortcut settings row: the keys that go to the tasks numbered 1 to 9.")
        case .action(let action):
            switch action {
            case .newTask: String(localized: "New Task", comment: "Shortcut settings row for the Task menu's New Task item.")
            case .launchTask: String(localized: "Launch", comment: "Shortcut settings row for the Task menu's Launch item.")
            case .interruptTurn: String(localized: "Interrupt", comment: "Shortcut settings row for the Task menu's Interrupt item.")
            case .stopSession: String(localized: "Stop Agent", comment: "Shortcut settings row for the Task menu's Stop Agent item.")
            case .archiveTask: String(localized: "Archive Task", comment: "Shortcut settings row for the Task menu's Archive item.")
            case .allowPermission: String(localized: "Allow Permission", comment: "Shortcut settings row for the Task menu's Allow item.")
            case .denyPermission: String(localized: "Deny Permission", comment: "Shortcut settings row for the Task menu's Deny item.")
            case .sendMessage: String(localized: "Send Message", comment: "Shortcut settings row for the agent composer's Send button.")
            case .detachAgent: String(localized: "Detach Agent", comment: "Shortcut settings row for the Widget menu's Detach Agent item.")
            case .attachAgent: String(localized: "Attach Agent to Main Window", comment: "Shortcut settings row for the Widget menu's Attach Agent item.")
            case .showTerminal: String(localized: "Show Terminal", comment: "Shortcut settings row for the Terminal menu's Show Terminal item.")
            case .clearTerminal: String(localized: "Clear Terminal", comment: "Shortcut settings row for the Terminal menu's Clear item.")
            case .findInTerminal: String(localized: "Find in Terminal", comment: "Shortcut settings row for the Terminal menu's Find item.")
            case .biggerTerminalText: String(localized: "Bigger Terminal Text", comment: "Shortcut settings row for the Terminal menu's Bigger item.")
            case .smallerTerminalText: String(localized: "Smaller Terminal Text", comment: "Shortcut settings row for the Terminal menu's Smaller item.")
            case .actualSizeTerminalText: String(localized: "Terminal Text at Actual Size", comment: "Shortcut settings row for the Terminal menu's Actual Size item.")
            case .detachTerminal: String(localized: "Detach Terminal", comment: "Shortcut settings row for the Widget menu's Detach Terminal item.")
            case .attachTerminal: String(localized: "Attach Terminal to Main Window", comment: "Shortcut settings row for the Widget menu's Attach Terminal item.")
            case .closeTerminal: String(localized: "Close Terminal", comment: "Shortcut settings row for the Terminal menu's Close Terminal item.")
            case .toggleAttentionPanel: String(localized: "Show or Hide Attention Panel", comment: "Shortcut settings row for the Window menu's Show/Hide Attention Panel item.")
            case .nextWaitingTask: String(localized: "Next Waiting Task", comment: "Shortcut settings row for the Go menu's Next Waiting Task item.")
            case .overview: String(localized: "Overview", comment: "Shortcut settings row for the Go menu's Overview item.")
            case .newUpcomingTask: String(localized: "New Upcoming Task", comment: "Shortcut settings row for the Go menu's New Upcoming Task item.")
            case .voiceLabHoldToTalk: String(localized: "Hold to Talk", comment: "Shortcut settings row for the Voice Lab's push-to-talk key.")
            }
        }
    }

    /// The global shortcuts whose registration problem shows on this row.
    var globalActions: [GlobalShortcut.Action] {
        GlobalShortcut.Action.all.filter { $0.slot == self }
    }
}
