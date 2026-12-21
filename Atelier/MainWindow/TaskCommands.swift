import AtelierCore
import SwiftUI

/// The Task menu. It acts on the task of the detached widget the user is in, else on the
/// task selected in the main window.
struct TaskCommands: Commands {
    let library: TaskLibrary
    let window: MainWindowState
    let widgets: WidgetWindows

    var body: some Commands {
        CommandMenu(String(localized: "Task", comment: "Menu bar menu with the actions on tasks.")) {
            Button(String(localized: "New Task…", comment: "Menu item that opens the New Task sheet.")) {
                window.isCreatingTask = true
            }
            .keyboardShortcut(AppShortcuts.newTask)
            .disabled(library.isStoreAvailable == false)

            Divider()

            TaskActions(library: library, window: window, taskID: widgets.keyTaskID ?? library.selection, showsShortcuts: true)
        }
    }
}
