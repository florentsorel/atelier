import AtelierCore
import SwiftUI

/// The Go menu: the global shortcuts as menu items, and the attention panel in the Window menu.
struct GoCommands: Commands {
    let library: TaskLibrary
    let navigator: TaskNavigator
    let panel: AttentionPanel
    let shortcuts: GlobalShortcuts

    var body: some Commands {
        CommandMenu(String(localized: "Go", comment: "Menu bar menu that goes to tasks.")) {
            GoMenu(library: library, navigator: navigator, shortcuts: shortcuts)
        }
        CommandGroup(before: .windowArrangement) {
            Button(panel.isShown
                ? String(localized: "Hide Attention Panel", comment: "Menu item that hides the floating attention panel.")
                : String(localized: "Show Attention Panel", comment: "Menu item that shows the floating attention panel.")) {
                panel.toggle()
            }
            .keyboardShortcut(AppShortcuts.toggleAttentionPanel)
            Divider()
        }
    }
}

private struct GoMenu: View {
    let library: TaskLibrary
    let navigator: TaskNavigator
    let shortcuts: GlobalShortcuts

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        item(.nextWaitingTask, String(localized: "Next Waiting Task", comment: "Go menu item that goes to the next task waiting for the user."))
            .disabled(AttentionQueue(from: library.visibleTasks).next == nil)
        item(.overview, String(localized: "Overview", comment: "Go menu item that shows the main window with every task."))

        let numbers = TaskNumbers(library.visibleTasks)
        if numbers.tasks.isEmpty == false {
            Divider()
            ForEach(Array(numbers.tasks.prefix(9).enumerated()), id: \.element.id) { offset, task in
                item(.task(number: offset + 1), task.name) { navigator.show(task.id) }
            }
        }

        Divider()
        item(.newUpcomingTask, String(localized: "New Upcoming Task…", comment: "Go menu item that opens the New Task sheet from anywhere."))
            .disabled(library.isStoreAvailable == false)

        UnavailableShortcutsSection(shortcuts: shortcuts)
    }

    /// A shortcut another app holds never reaches Atelier, so its item does not show it.
    private func item(_ globalAction: GlobalShortcut.Action, _ title: String, action: (() -> Void)? = nil) -> some View {
        Button(title) {
            navigator.openWindow = openWindow
            if let action {
                action()
            } else {
                navigator.perform(globalAction)
            }
        }
        .keyboardShortcut(shortcuts.problem(for: globalAction) == nil ? AppShortcuts.global(globalAction)?.keyboardShortcut : nil)
    }
}
