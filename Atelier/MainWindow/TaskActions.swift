import AtelierCore
import SwiftUI

/// The actions on one task, as menu items. The Task menu and the sidebar's context menu
/// show the same ones.
struct TaskActions: View {
    let library: TaskLibrary
    let window: MainWindowState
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

        Button(String(localized: "Archive…", comment: "Menu item that archives a task after a confirmation.")) {
            window.taskToArchive = taskID
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.archiveTask : nil)
        .disabled(taskID.map(library.canArchive) != true)
    }
}
