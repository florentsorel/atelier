import AtelierCore
import SwiftUI

/// What a detached widget's window shows: the same views as the main window, driven by the
/// same objects, so that the agent's conversation is one session wherever it is shown.
struct DetachedWidgetContent: View {
    let key: WidgetKey
    let library: TaskLibrary

    var body: some View {
        if let task = library.task(key.taskID) {
            switch key.kind {
            case .agent:
                AgentWidget(task: task, library: library)
            case .terminal:
                if let session = library.terminal(for: task.id) {
                    TerminalContent(session: session)
                }
            case .preview, .diff:
                PlaceholderPane(kind: key.kind)
            }
        }
    }
}

/// The end of a detached widget's title bar: its task's state, then the button that puts the
/// widget back in the main window.
struct DetachedWidgetTitlebarAccessory: View {
    let key: WidgetKey
    let library: TaskLibrary
    let attach: () -> Void
    let onSizeChange: (CGSize) -> Void

    var body: some View {
        HStack(spacing: 6) {
            if let task = library.task(key.taskID) {
                AgentStateBadge(state: AgentState(task.state))
            }
            Button(action: attach) {
                Label(
                    String(localized: "Attach to Main Window", comment: "Title bar button of a detached widget that puts it back in the main window."),
                    systemImage: WidgetPlacement.docked.actionSymbolName
                )
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help(Text("Attach to the main window", comment: "Help tag of the title bar button that attaches a detached widget."))
        }
        .padding(.horizontal, 10)
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { onSizeChange($0) }
    }
}
