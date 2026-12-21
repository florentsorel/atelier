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

    /// Created on first use. The objects observe themselves, so the cache does not need to.
    @ObservationIgnored private var conversations: [TaskID: AgentConversation] = [:]
    @ObservationIgnored private var store: TaskStore?
    /// Writes run one after the other, in the order they were asked for.
    @ObservationIgnored private var pendingWrite: Task<Void, Never>?
    @ObservationIgnored private var environment: [String: String]?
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

    var hasRunningSessions: Bool {
        conversations.values.contains { $0.isRunning }
    }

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
        self.store = store
        isStoreAvailable = true

        let loaded: LoadedRecords<AtelierTask>
        do {
            loaded = try await store.loadTasks()
        } catch {
            alert = .storeUnavailable(error)
            return
        }
        tasks = loaded.records
        for index in tasks.indices {
            if let entry = tasks[index].settleLostSession(at: .now) {
                persist(tasks[index], entries: [entry])
            }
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
        guard let task = task(id), task.isArchived == false else { return false }
        let conversation = conversation(for: id)
        return conversation.isRunning == false && conversation.isLaunching == false
    }

    /// Gives the task its worktree if it has none, then starts Claude Code in it.
    func launch(_ id: TaskID) async {
        guard canLaunch(id), let task = task(id) else { return }
        let conversation = conversation(for: id)
        conversation.beginLaunch()
        do throws(TaskProblem) {
            let launcher = try await makeLauncher()
            let prepared: AtelierTask
            do {
                prepared = try await launcher.prepareWorktree(for: task)
            } catch {
                throw .launch(error)
            }
            if prepared != task {
                replace(prepared)
                persist(prepared, entries: [])
            }
            guard let claude = locate("claude", fallbackDirectories: ClaudeCodeConfiguration.installDirectories(home: .homeDirectory)) else {
                throw .launch(.claudeNotFound)
            }
            let configuration: ClaudeCodeConfiguration
            do {
                configuration = try launcher.sessionConfiguration(for: prepared, executable: claude, environment: environment)
            } catch {
                throw .launch(error)
            }
            await conversation.start(
                ClaudeCodeSession(configuration: configuration),
                from: prepared.state,
                resuming: configuration.resumeSessionID != nil
            )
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
        task(id).map { $0.isArchived == false } ?? false
    }

    /// Stops the task's agent if it runs, then archives the task: it leaves the list and keeps
    /// its journal and its worktree.
    func archive(_ id: TaskID) async {
        guard canArchive(id) else { return }
        let conversation = conversation(for: id)
        if conversation.isRunning {
            await conversation.stop()
            await conversation.waitUntilEnded(timeout: .seconds(5))
        }
        guard var task = task(id), let entry = task.move(to: .done, at: .now) else { return }
        replace(task)
        persist(task, entries: [entry])
        if selection == id {
            selection = AttentionQueue(from: tasks).next?.id ?? visibleTasks.first?.id
        }
    }

    /// Stops every running agent and waits for their tasks to be saved. Quitting asks for it:
    /// a session the user ends this way is a requested stop, not a failure.
    func stopAllSessions() async {
        let running = conversations.values.filter(\.isRunning)
        for conversation in running {
            await conversation.stop()
        }
        for conversation in running {
            await conversation.waitUntilEnded(timeout: .seconds(5))
        }
        await pendingWrite?.value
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

    /// The user's terminal environment, read once: agents and Git need its `PATH`, keys and
    /// settings, which an app opened from the Finder does not get.
    private func loginEnvironment() async -> [String: String] {
        if let environment {
            return environment
        }
        let shell = URL(filePath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh")
        let loaded = await LoginShellEnvironment.load(shell: shell) ?? ProcessInfo.processInfo.environment
        environment = loaded
        return loaded
    }

    private func locate(_ name: String, fallbackDirectories: [String]) -> URL? {
        ExecutableLocator().locate(name, searchPath: environment?["PATH"], fallbackDirectories: fallbackDirectories)
    }
}
