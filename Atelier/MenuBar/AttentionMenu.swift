import AtelierCore
import SwiftUI

/// The menu of the menu bar item: the attention queue, then the ways into the app.
struct AttentionMenu: View {
    let library: TaskLibrary
    let navigator: TaskNavigator
    let panel: AttentionPanel
    let shortcuts: GlobalShortcuts

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let summary = AttentionSummary(tasks: library.visibleTasks)
        Section {
            ForEach(summary.queue.tasks) { task in
                Button {
                    go { navigator.show(task.id) }
                } label: {
                    let state = AgentState(task.state)
                    Label {
                        Text(task.name)
                        Text(subtitle(for: task, state: state))
                    } icon: {
                        Image(systemName: state.symbolName)
                    }
                }
            }
        } header: {
            Text(summary.waitingCount > 0
                ? AttentionCopy.waitingCount(summary.waitingCount)
                : String(localized: "Nothing Waiting", comment: "Empty attention panel title."))
        }

        Divider()

        Button(panel.isShown
            ? String(localized: "Hide Attention Panel", comment: "Menu item that hides the floating attention panel.")
            : String(localized: "Show Attention Panel", comment: "Menu item that shows the floating attention panel.")) {
            panel.toggle()
        }
        Button(String(localized: "Open Atelier", comment: "Menu bar item's menu item that brings the main window forward.")) {
            go { navigator.bringMainWindowForward() }
        }

        UnavailableShortcutsSection(shortcuts: shortcuts)
    }

    /// The state's word and the time it has waited; for a permission, the start of the command.
    private func subtitle(for task: AtelierTask, state: AgentState) -> String {
        let elapsed = ElapsedTime(from: task.stateEnteredAt, to: .now).text
        if task.state == .permission, let request = library.oldestAnswerablePermission(task.id) {
            return "\(String(localized: state.title)) · \(elapsed) · \(request.menuSummary)"
        }
        return "\(String(localized: state.title)) · \(elapsed)"
    }

    private func go(_ action: () -> Void) {
        navigator.openWindow = openWindow
        action()
    }
}
