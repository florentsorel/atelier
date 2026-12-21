import AtelierCore
import SwiftUI

/// The actions on a task's agent widget, as menu items. The Widget menu and the sidebar's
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
    }
}
