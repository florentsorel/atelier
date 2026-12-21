import AtelierCore
import SwiftUI

/// A task's terminal docked in the main window, next to its agent: a header with the way to
/// detach or close it, then the terminal.
struct TerminalPane: View {
    let task: AtelierTask
    let library: TaskLibrary
    let widgets: WidgetWindows
    let navigator: TaskNavigator

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Label(WidgetKind.terminal.title, systemImage: WidgetKind.terminal.symbolName)
                    .font(.headline)
                    .labelStyle(.titleAndIcon)
                Spacer()
                Button {
                    widgets.detach(task.id, .terminal)
                } label: {
                    Label(String(localized: "Detach", comment: "Button of the docked terminal that moves it into a window of its own."), systemImage: WidgetPlacement.detached.actionSymbolName)
                }
                .help(Text("Detach the terminal into its own window", comment: "Help tag of the docked terminal's Detach button."))
                .disabled(library.canDetach(task.id, .terminal) == false)
                Button {
                    navigator.closeTerminal(task.id)
                } label: {
                    Label(String(localized: "Close Terminal", comment: "Button of the docked terminal that ends its shell and closes it."), systemImage: "xmark")
                        .labelStyle(.iconOnly)
                }
                .help(Text("Close the terminal", comment: "Help tag of the docked terminal's Close button."))
            }
            .buttonStyle(.borderless)
            .padding(.leading, 12)
            .padding(.trailing, 8)
            .frame(height: 34)
            Divider()
            if let session = library.terminal(for: task.id) {
                TerminalContent(session: session)
            }
        }
    }
}
