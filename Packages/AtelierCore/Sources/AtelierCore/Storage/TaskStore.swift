import Foundation
import os

/// Tasks and their journals, kept in one SQLite file.
public actor TaskStore {
    private static let logger = Logger(subsystem: "local.atelier.AtelierCore", category: "TaskStore")

    private let database: SQLiteDatabase

    /// Opens the file, creating it if needed, and migrates it to the current schema.
    public init(fileURL: URL) throws(StorageError) {
        let database = try SQLiteDatabase(fileURL: fileURL)
        // The app is not the only writer: the `atelier` CLI and the MCP server will open the
        // same file. WAL lets them read while another connection writes, and the timeout makes
        // a writer wait for the lock instead of failing at once.
        try database.setBusyTimeout(milliseconds: 5_000)
        try database.execute("PRAGMA journal_mode = WAL")
        try database.execute("PRAGMA foreign_keys = ON")
        let found = try TaskStoreSchema.migrate(database)
        if found < TaskStoreSchema.currentVersion {
            Self.logger.info("Migrated the store from schema \(found) to \(TaskStoreSchema.currentVersion)")
        }
        self.database = database
    }

    /// Inserts the task, or replaces the stored one with the same id.
    public func save(_ task: AtelierTask) throws(StorageError) {
        try upsert(task)
    }

    /// Saves the task and appends the entries to the journal, all or nothing: the journal never
    /// tells a change the stored task does not show.
    public func record(_ task: AtelierTask, entries: [JournalEntry]) throws(StorageError) {
        try database.transaction { () throws(StorageError) in
            try upsert(task)
            for entry in entries {
                try insert(entry)
            }
        }
    }

    /// Every task, archived ones included, oldest first.
    public func loadTasks() throws(StorageError) -> LoadedRecords<AtelierTask> {
        let statement = try database.prepare("""
            SELECT id, name, project_folder, worktree, branch, agent_session_ids, widgets,
                state, state_entered_at, created_at
            FROM tasks
            ORDER BY created_at, id
            """)
        var tasks: [AtelierTask] = []
        var skipped = 0
        while try statement.step() {
            do throws(StorageError) {
                tasks.append(try Self.task(from: statement))
            } catch .invalidValue(let column, let reason) {
                skipped += 1
                let id = statement.text(at: 0) ?? "NULL"
                Self.logger.error("Skipped task \(id, privacy: .public): \(column, privacy: .public) \(reason, privacy: .public)")
            }
        }
        return LoadedRecords(records: tasks, skippedCount: skipped)
    }

    /// Adds an entry at the end of its task's journal. The task must already be saved.
    public func append(_ entry: JournalEntry) throws(StorageError) {
        try insert(entry)
    }

    /// The task's journal, in the order it was written.
    public func journal(for taskID: TaskID) throws(StorageError) -> LoadedRecords<JournalEntry> {
        let statement = try database.prepare("SELECT id, date, event FROM journal WHERE task_id = ? ORDER BY id")
        try statement.bind([.text(taskID.description)])
        var entries: [JournalEntry] = []
        var skipped = 0
        while try statement.step() {
            do throws(StorageError) {
                let event = try Self.decode(JournalEvent.self, from: statement.text(at: 2), column: "event")
                let date = Date(timeIntervalSinceReferenceDate: statement.real(at: 1))
                entries.append(JournalEntry(taskID: taskID, date: date, event: event))
            } catch .invalidValue(let column, let reason) {
                skipped += 1
                let id = statement.integer(at: 0)
                Self.logger.error("Skipped journal entry \(id): \(column, privacy: .public) \(reason, privacy: .public)")
            }
        }
        return LoadedRecords(records: entries, skippedCount: skipped)
    }

    func schemaVersion() throws(StorageError) -> Int {
        try database.userVersion()
    }

    private func upsert(_ task: AtelierTask) throws(StorageError) {
        let statement = try database.prepare("""
            INSERT INTO tasks (
                id, name, project_folder, worktree, branch, agent_session_ids, widgets,
                state, state_entered_at, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT (id) DO UPDATE SET
                name = excluded.name,
                project_folder = excluded.project_folder,
                worktree = excluded.worktree,
                branch = excluded.branch,
                agent_session_ids = excluded.agent_session_ids,
                widgets = excluded.widgets,
                state = excluded.state,
                state_entered_at = excluded.state_entered_at,
                created_at = excluded.created_at
            """)
        try statement.run([
            .text(task.id.description),
            .text(task.name),
            .text(task.projectFolder.absoluteString),
            .text(task.worktree?.absoluteString),
            .text(task.branch),
            .text(try Self.json(task.agentSessionIDs, column: "agent_session_ids")),
            .text(try Self.json(task.widgets, column: "widgets")),
            .text(task.state.rawValue),
            .real(task.stateEnteredAt.timeIntervalSinceReferenceDate),
            .real(task.createdAt.timeIntervalSinceReferenceDate),
        ])
    }

    private func insert(_ entry: JournalEntry) throws(StorageError) {
        let statement = try database.prepare("INSERT INTO journal (task_id, date, event) VALUES (?, ?, ?)")
        try statement.run([
            .text(entry.taskID.description),
            .real(entry.date.timeIntervalSinceReferenceDate),
            .text(try Self.json(entry.event, column: "event")),
        ])
    }

    private static func task(from row: SQLiteStatement) throws(StorageError) -> AtelierTask {
        guard let id = row.text(at: 0).flatMap(UUID.init(uuidString:)) else {
            throw .invalidValue(column: "id", reason: "not a UUID")
        }
        guard let name = row.text(at: 1) else {
            throw .invalidValue(column: "name", reason: "missing")
        }
        guard let stateValue = row.text(at: 7), let state = TaskState(rawValue: stateValue) else {
            throw .invalidValue(column: "state", reason: "unknown state \(row.text(at: 7) ?? "NULL")")
        }
        return AtelierTask(
            id: TaskID(id),
            name: name,
            projectFolder: try url(from: row.text(at: 2), column: "project_folder"),
            worktree: row.isNull(at: 3) ? nil : try url(from: row.text(at: 3), column: "worktree"),
            branch: row.text(at: 4),
            agentSessionIDs: try decode([String].self, from: row.text(at: 5), column: "agent_session_ids"),
            widgets: try decode(WidgetBoard.self, from: row.text(at: 6), column: "widgets"),
            createdAt: Date(timeIntervalSinceReferenceDate: row.real(at: 9)),
            state: state,
            stateEnteredAt: Date(timeIntervalSinceReferenceDate: row.real(at: 8))
        )
    }

    private static func url(from text: String?, column: String) throws(StorageError) -> URL {
        guard let text, let url = URL(string: text) else {
            throw .invalidValue(column: column, reason: "not a URL")
        }
        return url
    }

    private static func json(_ value: some Encodable, column: String) throws(StorageError) -> String {
        do {
            return String(decoding: try JSONEncoder().encode(value), as: UTF8.self)
        } catch {
            throw .invalidValue(column: column, reason: String(describing: error))
        }
    }

    private static func decode<Value: Decodable>(
        _ type: Value.Type,
        from text: String?,
        column: String
    ) throws(StorageError) -> Value {
        guard let text else {
            throw .invalidValue(column: column, reason: "missing")
        }
        do {
            return try JSONDecoder().decode(type, from: Data(text.utf8))
        } catch {
            throw .invalidValue(column: column, reason: String(describing: error))
        }
    }
}
