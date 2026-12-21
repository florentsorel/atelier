import AtelierCore
import SwiftUI

/// The selected task's name, project, branch and state, then its actions.
struct TaskToolbar: ToolbarContent {
    let task: AtelierTask
    let library: TaskLibrary
    let navigator: TaskNavigator
    let widgets: WidgetWindows

    private var conversation: AgentConversation {
        library.conversation(for: task.id)
    }

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(task.name)
                        .font(.headline)
                    Text(location)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .fixedSize()
                AgentStateBadge(state: AgentState(task.state))
            }
            .padding(.leading, 8)
            .accessibilityElement(children: .combine)
        }
        .sharedBackgroundVisibility(.hidden)

        ToolbarSpacer(.flexible)

        ToolbarItemGroup(placement: .primaryAction) {
            if conversation.isRunning {
                Button {
                    Task { await library.interrupt(task.id) }
                } label: {
                    Label(String(localized: "Interrupt", comment: "Toolbar button that stops the agent's current turn."), systemImage: "pause")
                }
                .help(Text("Interrupt the turn", comment: "Help tag of the toolbar Interrupt button."))
                .disabled(library.canInterrupt(task.id) == false)
                Button {
                    Task { await library.stop(task.id) }
                } label: {
                    Label(String(localized: "Stop Agent", comment: "Toolbar button that ends the agent session."), systemImage: "stop")
                }
                .help(Text("Stop the agent", comment: "Help tag of the toolbar Stop button."))
            } else {
                Button {
                    Task { await library.launch(task.id) }
                } label: {
                    Label(String(localized: "Launch", comment: "Toolbar button that starts the task's agent."), systemImage: "play")
                }
                .help(Text("Launch the agent", comment: "Help tag of the toolbar Launch button."))
                .disabled(library.canLaunch(task.id) == false)
            }
            if task.widgets.placement(of: .agent) == .detached {
                Button {
                    widgets.attach(task.id, .agent)
                } label: {
                    Label(String(localized: "Attach", comment: "Toolbar button that puts the detached agent back in the main window."), systemImage: WidgetPlacement.docked.actionSymbolName)
                }
                .help(Text("Attach the agent to the main window", comment: "Help tag of the toolbar Attach button."))
            } else {
                Button {
                    widgets.detach(task.id, .agent)
                } label: {
                    Label(String(localized: "Detach", comment: "Toolbar button that moves the agent into a window of its own."), systemImage: WidgetPlacement.detached.actionSymbolName)
                }
                .help(Text("Detach the agent into its own window", comment: "Help tag of the toolbar Detach button."))
                .disabled(library.canDetach(task.id, .agent) == false)
            }
            Button {
                navigator.showTerminal(task.id)
            } label: {
                Label(String(localized: "Terminal", comment: "Toolbar button that shows the task's terminal, opening one if needed."), systemImage: WidgetKind.terminal.symbolName)
            }
            .help(Text("Show the terminal in the task's worktree", comment: "Help tag of the toolbar Terminal button."))
            .disabled(task.canShowTerminal == false)
            Button {
                navigator.confirmArchive(task.id)
            } label: {
                Label(String(localized: "Archive…", comment: "Toolbar button that archives the task after a confirmation."), systemImage: "archivebox")
            }
            .help(Text("Archive the task", comment: "Help tag of the toolbar Archive button."))
        }
    }

    /// The project, then the branch, as the user would read them in a terminal.
    private var location: String {
        [task.projectFolder.lastPathComponent, task.branch]
            .compactMap(\.self)
            .joined(separator: " · ")
    }
}
