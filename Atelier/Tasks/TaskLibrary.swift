import AtelierCore
import Foundation
import Observation
import os

/// The user's tasks, their conversations with agents, and the store that keeps them.
@Observable
final class TaskLibrary {
    private(set) var tasks: [AtelierTask] = []
    var selection: TaskID?
    /// A problem that is not tied to one conversation, shown as an alert.
    var alert: TaskProblem?
    private(set) var isStoreAvailable = false
    let terminals = TerminalSessions(settings: .shared)

    /// Created on first use. The objects observe themselves, so the cache does not need to.
    @ObservationIgnored private var conversations: [TaskID: AgentConversation] = [:]
    @ObservationIgnored private var store: TaskStore?
    /// Writes run one after the other, in the order they were asked for.
    @ObservationIgnored private var pendingWrite: Task<Void, Never>?
    @ObservationIgnored private var environment: [String: String]?
    /// Launches in progress, so that archiving and quitting can wait for them.
    @ObservationIgnored private var launches: [TaskID: Task<Void, Never>] = [:]
    @ObservationIgnored private var hasLoaded = false

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "TaskLibrary")

    /// The tasks the list shows: archived ones leave it.
    var visibleTasks: [AtelierTask] {
        tasks.filter { $0.isArchived == false }
    }

    var selectedTask: AtelierTask? {
        selection.flatMap(task(_:))
    }

    func task(_ id: TaskID) -> AtelierTask? {
        tasks.first { $0.id == id }
    }

    func conversation(for id: TaskID) -> AgentConversation {
        if let conversation = conversations[id] {
            return conversation
        }
        let conversation = AgentConversation(state: task(id)?.state ?? .upcoming)
        conversation.onReport = { [weak self] report in
            self?.handle(report, from: id)
        }
        conversations[id] = conversation
        return conversation
    }

    /// How long a stopped agent gets to exit before it is killed.
    private static let stopGrace = Duration.seconds(5)

    // MARK: - Loading

    /// Opens the store and reads the tasks, once.
    func load() async {
        guard hasLoaded == false else { return }
        hasLoaded = true
        let store: TaskStore
        do {
            try FileManager.default.createDirectory(at: AppFolders.data, withIntermediateDirectories: true)
            store = try TaskStore(fileURL: AppFolders.store)
        } catch let error as StorageError {
            alert = .storeUnavailable(error)
            return
        } catch {
            alert = .storeUnavailable(.cannotOpen(path: AppFolders.store.path(percentEncoded: false), code: 0, message: error.localizedDescription))
            return
        }
        let loaded: LoadedRecords<AtelierTask>
        do {
            loaded = try await store.loadTasks()
        } catch {
            alert = .storeUnavailable(error)
            return
        }
        // Only a store whose tasks could be read takes new ones: otherwise they would go
        // into a file the app cannot show.
        self.store = store
        isStoreAvailable = true
        tasks = loaded.records
        for index in tasks.indices {
            let entry = tasks[index].settleLostSession(at: .now)
            let widgetsChanged = tasks[index].settleWidgets()
            if entry != nil || widgetsChanged {
                persist(tasks[index], entries: entry.map { [$0] } ?? [])
            }
        }
        for task in tasks where task.canShowTerminal && task.widgets.placement(of: .terminal) != nil {
            _ = terminals.session(for: task)
        }
        if loaded.skippedCount > 0 {
            alert = .skippedTasks(count: loaded.skippedCount)
        }
        selection = AttentionQueue(from: tasks).next?.id ?? visibleTasks.first?.id
    }

    // MARK: - Actions

    /// Checks the project and the branch with Git, then saves a new upcoming task.
    func createTask(name: String, projectFolder: URL, branch: String) async throws(TaskProblem) -> TaskID {
        guard isStoreAvailable else {
            throw .storeUnavailable(.cannotOpen(path: AppFolders.store.path(percentEncoded: false), code: 0, message: ""))
        }
        let launcher = try await makeLauncher()
        let repository: URL
        do {
            repository = try await launcher.check(projectFolder: projectFolder, branch: branch)
        } catch {
            throw .launch(error)
        }
        let task = AtelierTask(name: name, projectFolder: repository, branch: branch)
        tasks.append(task)
        persist(task, entries: [])
        selection = task.id
        return task.id
    }

    func canLaunch(_ id: TaskID) -> Bool {
        guard let task = task(id), task.isLaunchable else { return false }
        let conversation = conversation(for: id)
        return conversation.isRunning == false && conversation.isLaunching == false
    }

    /// Gives the task its worktree if it has none, then starts Claude Code in it. A new
    /// conversation starts the agent afresh instead of continuing the task's last one.
    func launch(_ id: TaskID, newConversation: Bool = false) async {
        guard canLaunch(id) else { return }
        conversation(for: id).beginLaunch()
        let launching = Task { await performLaunch(id, newConversation: newConversation) }
        launches[id] = launching
        await launching.value
        launches[id] = nil
    }

    /// Each step waits on Git or a process, and the user may archive the task meanwhile, so
    /// the task is read again after each one.
    private func performLaunch(_ id: TaskID, newConversation: Bool) async {
        let conversation = conversation(for: id)
        do throws(TaskProblem) {
            let launcher = try await makeLauncher()
            guard let snapshot = task(id), snapshot.isLaunchable else {
                return conversation.cancelLaunch()
            }
            let prepared: AtelierTask
            do {
                prepared = try await launcher.prepareWorktree(for: snapshot)
            } catch {
                throw .launch(error)
            }
            guard let current = task(id)?.adoptingWorktree(of: prepared) else {
                return conversation.cancelLaunch()
            }
            if current != task(id) {
                replace(current)
                persist(current, entries: [])
            }
            guard let claude = locate("claude", fallbackDirectories: ClaudeCodeConfiguration.installDirectories(home: .homeDirectory)) else {
                throw .launch(.claudeNotFound)
            }
            let configuration: ClaudeCodeConfiguration
            do {
                configuration = try launcher.sessionConfiguration(
                    for: current,
                    executable: claude,
                    environment: environment,
                    continuesConversation: newConversation == false
                )
            } catch {
                throw .launch(error)
            }
            await conversation.start(
                ClaudeCodeSession(configuration: configuration),
                from: current.state,
                resuming: configuration.resumeSessionID != nil
            )
            if task(id)?.isLaunchable != true {
                _ = await conversation.end(grace: Self.stopGrace)
            }
        } catch {
            conversation.failLaunch(error)
        }
    }

    func canInterrupt(_ id: TaskID) -> Bool {
        conversation(for: id).canInterrupt
    }

    func interrupt(_ id: TaskID) async {
        await conversation(for: id).interrupt()
    }

    func canStop(_ id: TaskID) -> Bool {
        conversation(for: id).isRunning
    }

    func stop(_ id: TaskID) async {
        await conversation(for: id).stop()
    }

    func canArchive(_ id: TaskID) -> Bool {
        guard let task = task(id), task.isArchived == false else { return false }
        return conversation(for: id).isLaunching == false
    }

    /// Stops the task's agent if it runs, then archives the task: it leaves the list and keeps
    /// its journal and its worktree. The task stays if its agent could not be stopped.
    func archive(_ id: TaskID) async {
        await launches[id]?.value
        guard canArchive(id) else { return }
        let conversation = conversation(for: id)
        guard await conversation.end(grace: Self.stopGrace) else {
            alert = .agentDidNotStop(taskName: task(id)?.name ?? "")
            return
        }
        // The widget goes first, so that no view shows the terminal while its shell ends.
        updateWidgets(of: id) { $0.remove(.terminal) }
        await terminals.end(id)
        guard var task = task(id), let entry = task.move(to: .done, at: .now) else { return }
        replace(task)
        persist(task, entries: [entry])
        if selection == id {
            selection = AttentionQueue(from: tasks).next?.id ?? visibleTasks.first?.id
        }
    }

    /// Lets launches in progress finish, stops every agent, and waits until every task is
    /// saved. Quitting asks for it: an agent the user ends this way is a requested stop, so
    /// its task goes to review rather than failing.
    func prepareForQuit() async {
        for launching in launches.values {
            await launching.value
        }
        await withTaskGroup(of: Void.self) { group in
            for conversation in conversations.values where conversation.isRunning {
                group.addTask { _ = await conversation.end(grace: Self.stopGrace) }
            }
            group.addTask { await self.terminals.endAll() }
        }
        await pendingWrite?.value
    }

    // MARK: - Widgets

    func canDetach(_ id: TaskID, _ widget: WidgetKind) -> Bool {
        task(id)?.canDetach(widget) == true
    }

    func isDetached(_ id: TaskID, _ widget: WidgetKind) -> Bool {
        task(id)?.widgets.placement(of: widget) == .detached
    }

    /// Moves the widget into a window of its own. `WidgetWindows` opens the window.
    func detach(_ id: TaskID, _ widget: WidgetKind) {
        guard canDetach(id, widget) else { return }
        updateWidgets(of: id) { $0.detach(widget) }
    }

    /// Puts the widget back in the main window. `WidgetWindows` closes its window.
    func attach(_ id: TaskID, _ widget: WidgetKind) {
        updateWidgets(of: id) { $0.attach(widget) }
    }

    /// Remembers where the widget's window is, per task and per widget.
    func setFrame(_ frame: WidgetFrame, of widget: WidgetKind, for id: TaskID) {
        updateWidgets(of: id) { $0.setFrame(frame, of: widget) }
    }

    // MARK: - Terminal

    func canShowTerminal(_ id: TaskID) -> Bool {
        task(id)?.canShowTerminal == true
    }

    func hasTerminal(_ id: TaskID) -> Bool {
        canShowTerminal(id) && task(id)?.widgets.placement(of: .terminal) != nil
    }

    /// The task's terminal, if it has one. Views only look it up: a terminal is made by
    /// `openTerminal(for:)`, or at launch for the terminals the tasks had.
    func terminal(for id: TaskID) -> TerminalSession? {
        guard canShowTerminal(id) else { return nil }
        return terminals.existing(id)
    }

    /// The task's terminal, made if needed. Its shell starts when it is first shown.
    func openTerminal(for id: TaskID) -> TerminalSession? {
        guard let task = task(id), task.canShowTerminal else { return nil }
        return terminals.session(for: task)
    }

    /// Gives the task its terminal widget, docked, if it has none.
    func addTerminal(_ id: TaskID) {
        guard canShowTerminal(id) else { return }
        updateWidgets(of: id) { $0.add(.terminal) }
    }

    /// Ends the task's shell and takes its terminal widget away. The widget keeps its frame
    /// for the next time.
    func closeTerminal(_ id: TaskID) async {
        updateWidgets(of: id) { $0.remove(.terminal) }
        await terminals.end(id)
    }

    private func updateWidgets(of id: TaskID, _ change: (inout WidgetBoard) -> Bool) {
        guard var task = task(id), change(&task.widgets) else { return }
        replace(task)
        persist(task, entries: [])
    }

    // MARK: - Permissions

    /// The requests a task's agent waits on and that the app can answer, oldest first.
    func answerablePermissions(_ id: TaskID) -> [PermissionRequest] {
        let conversation = conversation(for: id)
        return conversation.pendingPermissions.filter(conversation.canAnswer)
    }

    /// The request the Task menu answers: the oldest one the selected task's agent waits on.
    func oldestAnswerablePermission(_ id: TaskID) -> PermissionRequest? {
        answerablePermissions(id).first
    }

    func answerOldestPermission(_ id: TaskID, allow: Bool) async {
        guard let request = oldestAnswerablePermission(id) else { return }
        await conversation(for: id).answer(request, allow: allow)
    }

    // MARK: - Private

    private func handle(_ report: AgentConversation.Report, from id: TaskID) {
        guard var task = task(id) else { return }
        switch report {
        case .stateChanged(let state):
            guard let entry = task.move(to: state, at: .now) else { return }
            replace(task)
            persist(task, entries: [entry])
        case .sessionStarted(let sessionID):
            guard task.agentSessionIDs.last != sessionID else { return }
            task.agentSessionIDs.append(sessionID)
            replace(task)
            persist(task, entries: [])
        case .journal(let event):
            persist(task, entries: [JournalEntry(taskID: id, event: event)])
        }
    }

    private func replace(_ task: AtelierTask) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[index] = task
    }

    private func persist(_ task: AtelierTask, entries: [JournalEntry]) {
        guard let store else { return }
        let previous = pendingWrite
        pendingWrite = Task {
            await previous?.value
            do throws(StorageError) {
                try await store.record(task, entries: entries)
            } catch {
                Self.logger.error("Saving task \(task.id, privacy: .public) failed: \(String(describing: error), privacy: .public)")
                alert = .saveFailed(error)
            }
        }
    }

    private func makeLauncher() async throws(TaskProblem) -> TaskLauncher {
        let environment = await loginEnvironment()
        guard let git = locate("git", fallbackDirectories: ["/usr/bin"]) else {
            throw .launch(.gitNotFound)
        }
        return TaskLauncher(
            git: GitClient(executable: git, environment: environment),
            layout: WorktreeLayout(root: AppFolders.worktrees)
        )
    }

    /// The user's terminal environment: agents and Git need its `PATH`, keys and settings,
    /// which an app opened from the Finder does not get. Shared with the agent detection, which
    /// reads it again when the user asks to check the agents again.
    private func loginEnvironment() async -> [String: String] {
        let loaded = await LoginEnvironment.shared.load()
        environment = loaded
        return loaded
    }

    private func locate(_ name: String, fallbackDirectories: [String]) -> URL? {
        ExecutableLocator().locate(name, searchPath: environment?["PATH"], fallbackDirectories: fallbackDirectories)
    }
}
