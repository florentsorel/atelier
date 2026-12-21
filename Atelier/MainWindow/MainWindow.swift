import AtelierCore
import SwiftUI

struct MainWindow: View {
    @Bindable var library: TaskLibrary
    @Bindable var window: MainWindowState
    let navigator: TaskNavigator
    let shortcuts: GlobalShortcuts
    let widgets: WidgetWindows
    let settings: AppSettings
    let agents: AgentDirectory

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationSplitView(columnVisibility: $window.columnVisibility) {
            TaskSidebar(library: library, window: window, shortcuts: shortcuts, widgets: widgets, navigator: navigator)
        } detail: {
            if let task = library.selectedTask {
                // The agent keeps its place in the split view whether the terminal shows or
                // not: moving it would make its view again, and its composer take the keyboard.
                HSplitView {
                    agentArea(task)
                        .frame(minWidth: 360, maxWidth: .infinity, maxHeight: .infinity)
                    if task.canShowTerminal, task.widgets.placement(of: .terminal) == .docked {
                        TerminalPane(task: task, library: library, widgets: widgets, navigator: navigator)
                            .frame(minWidth: 280, idealWidth: 420, maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .id(task.id)
                .navigationTitle(task.name)
                .toolbar(removing: .title)
                .toolbar { TaskToolbar(task: task, library: library, navigator: navigator, widgets: widgets) }
            } else {
                ContentUnavailableView {
                    Label(String(localized: "No Task Selected", comment: "Detail title when no task is selected."), systemImage: "sidebar.left")
                } description: {
                    Text("Choose a task in the sidebar, or create one with New Task.", comment: "Detail explanation when no task is selected.")
                }
                .navigationTitle("Atelier")
            }
        }
        .sheet(isPresented: $window.isCreatingTask) {
            NewTaskSheet(library: library, settings: settings)
        }
        .sheet(isPresented: $window.isShowingSetup) {
            SetupSheet(settings: settings, agents: agents)
        }
        .confirmationDialog(
            archiveTitle,
            isPresented: isConfirmingArchive,
            titleVisibility: .visible
        ) {
            Button(String(localized: "Archive", comment: "Confirms archiving a task.")) {
                guard let id = window.taskToArchive else { return }
                Task { await library.archive(id) }
            }
            Button(String(localized: "Cancel", comment: "Cancels archiving a task."), role: .cancel) {}
        } message: {
            Text(archiveMessage)
        }
        .alert(
            library.alert?.title ?? "",
            isPresented: isShowingAlert,
            presenting: library.alert
        ) { _ in
            Button(String(localized: "OK", comment: "Dismisses an alert.")) {}
        } message: { problem in
            Text(problem.message)
        }
        .background {
            WindowReader { navigator.window = $0 }
        }
        .onAppear {
            navigator.openWindow = openWindow
        }
        .task {
            await library.load()
            if SetupStep.isNeededAtLaunch(wasCompletedOrSkipped: settings.isSetupDone, taskCount: library.tasks.count) {
                navigator.showSetup()
            }
        }
    }

    @ViewBuilder
    private func agentArea(_ task: AtelierTask) -> some View {
        if task.widgets.placement(of: .agent) == .detached {
            DetachedWidgetPlaceholder(task: task, kind: .agent, widgets: widgets)
        } else {
            AgentWidget(task: task, library: library)
        }
    }

    private var isConfirmingArchive: Binding<Bool> {
        Binding {
            window.taskToArchive != nil
        } set: { isPresented in
            if isPresented == false {
                window.taskToArchive = nil
            }
        }
    }

    private var isShowingAlert: Binding<Bool> {
        Binding {
            library.alert != nil
        } set: { isPresented in
            if isPresented == false {
                library.alert = nil
            }
        }
    }

    private var archiveTitle: String {
        let name = window.taskToArchive.flatMap(library.task)?.name ?? ""
        return String(localized: "Archive “\(name)”?", comment: "Title of the archive confirmation. The argument is the task name.")
    }

    private var archiveMessage: String {
        let isRunning = window.taskToArchive.map { library.conversation(for: $0).isRunning } ?? false
        let hasShell = window.taskToArchive.flatMap { library.terminals.existing($0)?.isRunning } ?? false
        var parts: [String] = []
        if isRunning {
            parts.append(String(localized: "Its agent is running and will be stopped.", comment: "Added to the archive confirmation when the agent runs."))
        }
        if hasShell {
            parts.append(String(localized: "Its terminal will be closed.", comment: "Added to the archive confirmation when the task's terminal runs."))
        }
        parts.append(String(localized: "The task leaves the list. Its branch, worktree and history stay on this Mac.", comment: "Message of the archive confirmation."))
        return parts.joined(separator: " ")
    }
}
