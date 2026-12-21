import AtelierCore
import SwiftUI

/// The Widget menu. It acts on the task of the detached widget the user is in, else on the
/// task selected in the main window.
struct WidgetCommands: Commands {
    let library: TaskLibrary
    let widgets: WidgetWindows

    var body: some Commands {
        CommandMenu(String(localized: "Widget", comment: "Menu bar menu with the actions on widgets.")) {
            WidgetActions(library: library, widgets: widgets, taskID: widgets.keyTaskID ?? library.selection, showsShortcuts: true)
        }
    }
}
