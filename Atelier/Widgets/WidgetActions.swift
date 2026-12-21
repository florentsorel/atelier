import AtelierCore
import SwiftUI

/// The actions on a task's agent and terminal widgets, as menu items. The Widget menu and the sidebar's
/// context menu show the same ones.
struct WidgetActions: View {
    let library: TaskLibrary
    let widgets: WidgetWindows
    let taskID: TaskID?
    var showsShortcuts = false

    var body: some View {
        Button(String(localized: "Detach Agent", comment: "Menu item that moves a task's agent into a window of its own.")) {
            guard let taskID else { return }
            widgets.detach(taskID, .agent)
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.detachAgent : nil)
        .disabled(taskID.map { library.canDetach($0, .agent) } != true)

        Button(String(localized: "Attach Agent to Main Window", comment: "Menu item that puts a task's detached agent back in the main window.")) {
            guard let taskID else { return }
            widgets.attach(taskID, .agent)
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.attachAgent : nil)
        .disabled(taskID.map { library.isDetached($0, .agent) } != true)

        Button(String(localized: "Show Agent Window", comment: "Menu item that brings a task's detached agent window forward.")) {
            guard let taskID else { return }
            widgets.bringForward(taskID, .agent)
        }
        .disabled(taskID.map { library.isDetached($0, .agent) } != true)

        Divider()

        Button(String(localized: "Detach Terminal", comment: "Menu item that moves a task's terminal into a window of its own.")) {
            guard let taskID else { return }
            widgets.detach(taskID, .terminal)
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.menu(.detachTerminal) : nil)
        .disabled(taskID.map { library.hasTerminal($0) && library.canDetach($0, .terminal) } != true)

        Button(String(localized: "Attach Terminal to Main Window", comment: "Menu item that puts a task's detached terminal back in the main window.")) {
            guard let taskID else { return }
            widgets.attach(taskID, .terminal)
        }
        .keyboardShortcut(showsShortcuts ? AppShortcuts.menu(.attachTerminal) : nil)
        .disabled(taskID.map { library.isDetached($0, .terminal) } != true)

        Button(String(localized: "Show Terminal Window", comment: "Menu item that brings a task's detached terminal window forward.")) {
            guard let taskID else { return }
            widgets.bringForward(taskID, .terminal)
        }
        .disabled(taskID.map { library.isDetached($0, .terminal) } != true)
    }
}
