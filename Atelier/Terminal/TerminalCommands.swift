import AtelierCore
import SwiftUI

/// The Terminal menu. Like the Task and Widget menus, it acts on the task of the detached
/// widget the user is in, else on the task selected in the main window. Copy, Paste and Select
/// All are the Edit menu's, which reach the terminal when it has the keyboard.
struct TerminalCommands: Commands {
    let library: TaskLibrary
    let widgets: WidgetWindows
    let navigator: TaskNavigator

    var body: some Commands {
        CommandMenu(String(localized: "Terminal", comment: "Menu bar menu with the actions on the task's terminal.")) {
            let taskID = widgets.keyTaskID ?? library.selection
            let hasTerminal = taskID.map(library.hasTerminal) == true
            let textSize = library.terminals.textSize

            Button(String(localized: "Show Terminal", comment: "Menu item that shows the task's terminal and gives it the keyboard, opening one if needed.")) {
                guard let taskID else { return }
                navigator.showTerminal(taskID)
            }
            .keyboardShortcut(AppShortcuts.menu(.showTerminal))
            .disabled(taskID.map(library.canShowTerminal) != true)

            Divider()

            Button(String(localized: "Clear", comment: "Menu item that clears the task's terminal and its scrollback.")) {
                guard let taskID else { return }
                library.terminal(for: taskID)?.clear()
            }
            .keyboardShortcut(AppShortcuts.menu(.clearTerminal))
            .disabled(hasTerminal == false)

            Button(String(localized: "Find…", comment: "Menu item that shows the find bar of the task's terminal.")) {
                guard let taskID else { return }
                navigator.showTerminal(taskID)
                library.terminal(for: taskID)?.showFind()
            }
            .keyboardShortcut(AppShortcuts.menu(.findInTerminal))
            .disabled(hasTerminal == false)

            Divider()

            Button(String(localized: "Bigger", comment: "Menu item that makes the terminals' text bigger.")) {
                library.terminals.setTextSize(textSize.bigger)
            }
            .keyboardShortcut(AppShortcuts.menu(.biggerTerminalText))
            .disabled(textSize.canGrow == false)

            Button(String(localized: "Smaller", comment: "Menu item that makes the terminals' text smaller.")) {
                library.terminals.setTextSize(textSize.smaller)
            }
            .keyboardShortcut(AppShortcuts.menu(.smallerTerminalText))
            .disabled(textSize.canShrink == false)

            Button(String(localized: "Actual Size", comment: "Menu item that gives the terminals' text its default size.")) {
                library.terminals.setTextSize(.standard)
            }
            .keyboardShortcut(AppShortcuts.menu(.actualSizeTerminalText))
            .disabled(textSize == .standard)

            Divider()

            Button(String(localized: "Close Terminal", comment: "Menu item that ends the task's shell and closes its terminal.")) {
                guard let taskID else { return }
                navigator.closeTerminal(taskID)
            }
            .keyboardShortcut(AppShortcuts.menu(.closeTerminal))
            .disabled(hasTerminal == false)
        }
    }
}
