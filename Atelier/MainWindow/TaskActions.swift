import AtelierCore
import SwiftUI

/// The actions on one task, as menu items. The Task menu and the sidebar's context menu
/// show the same ones.
struct TaskActions: View {
    let library: TaskLibrary
    let navigator: TaskNavigator
    let taskID: TaskID?
    var showsShortcuts = false

    var body: some View {
        Button(String(localized: "Launch", comment: "Menu item that starts a task's agent.")) {
            guard let taskID else { return }
            Task { await library.launch(taskID) }
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.launchTask : nil)
        .disabled(taskID.map(library.canLaunch) != true)

        Button(String(localized: "Interrupt", comment: "Menu item that stops the agent's current turn.")) {
            guard let taskID else { return }
            Task { await library.interrupt(taskID) }
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.interruptTurn : nil)
        .disabled(taskID.map(library.canInterrupt) != true)

        Button(String(localized: "Stop Agent", comment: "Menu item that ends a task's agent session.")) {
            guard let taskID else { return }
            Task { await library.stop(taskID) }
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.stopSession : nil)
        .disabled(taskID.map(library.canStop) != true)

        Divider()

        permissionItems

        Divider()

        Button(String(localized: "Archive…", comment: "Menu item that archives a task after a confirmation.")) {
            guard let taskID else { return }
            navigator.confirmArchive(taskID)
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.archiveTask : nil)
        .disabled(taskID.map(library.canArchive) != true)
    }

    /// Allow and Deny answer the oldest request of the task, named in the item, whose card is
    /// on screen when the task is selected.
    @ViewBuilder
    private var permissionItems: some View {
        let request = taskID.flatMap(library.oldestAnswerablePermission)
        Button(request.map { String(localized: "Allow “\($0.menuSummary)”", comment: "Menu item that allows the agent's oldest permission request. The argument is the start of the command.") }
            ?? String(localized: "Allow", comment: "Menu item that allows the agent's oldest permission request, when there is none.")) {
            guard let taskID else { return }
            Task { await library.answerOldestPermission(taskID, allow: true) }
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.allowPermission : nil)
        .disabled(request == nil)

        Button(request.map { String(localized: "Deny “\($0.menuSummary)”", comment: "Menu item that denies the agent's oldest permission request. The argument is the start of the command.") }
            ?? String(localized: "Deny", comment: "Menu item that denies the agent's oldest permission request, when there is none.")) {
            guard let taskID else { return }
            Task { await library.answerOldestPermission(taskID, allow: false) }
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.denyPermission : nil)
        .disabled(request == nil)
    }
}

