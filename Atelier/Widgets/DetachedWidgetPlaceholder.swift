import AtelierCore
import SwiftUI

/// Stands in the main window for a widget that is in a window of its own, with the ways to
/// reach it or bring it back.
struct DetachedWidgetPlaceholder: View {
    let task: AtelierTask
    let kind: WidgetKind
    let widgets: WidgetWindows

    var body: some View {
        ContentUnavailableView {
            Label(
                String(localized: "\(kind.title) in Its Own Window", comment: "Main window title for a widget that is detached. The argument is the widget kind, such as Agent."),
                systemImage: "macwindow"
            )
        } description: {
            Text("The window can be on another desktop. Showing it takes you there.", comment: "Main window explanation for a detached widget.")
        } actions: {
            Button(String(localized: "Show Window", comment: "Button that brings a detached widget's window forward.")) {
                widgets.bringForward(task.id, kind)
            }
            .buttonStyle(.borderedProminent)
            Button(String(localized: "Attach to Main Window", comment: "Button that puts a detached widget back in the main window.")) {
                widgets.attach(task.id, kind)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}
