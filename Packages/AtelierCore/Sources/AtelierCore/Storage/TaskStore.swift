import Foundation
import os

/// Tasks and their journals, kept in one SQLite file.
public actor TaskStore {
    private static let logger = Logger(subsystem: "local.atelier.AtelierCore", category: "TaskStore")

    private let database: SQLiteDatabase

    /// Opens the file, creating it if needed, and migrates it to the current schema.
    public init(fileURL: URL) throws(StorageError) {
        let database = try SQLiteDatabase(fileURL: fileURL)
        try database.execute("PRAGMA foreign_keys = ON")
        let found = try TaskStoreSchema.migrate(database)
        if found < TaskStoreSchema.currentVersion {
            Self.logger.info("Migrated the store from schema \(found) to \(TaskStoreSchema.currentVersion)")
        }
        self.database = database
    }

    /// Inserts the task, or replaces the stored one with the same id.
    public func save(_ task: AtelierTask) throws(StorageError) {
        let statement = try database.prepare("""
            INSERT INTO tasks (
                id, name, project_folder, worktree, branch, agent_session_ids, widgets,
                state, state_entered_at, created_at, archived
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT (id) DO UPDATE SET
                name = excluded.name,
                project_folder = excluded.project_folder,
                worktree = excluded.worktree,
                branch = excluded.branch,
                agent_session_ids = excluded.agent_session_ids,
                widgets = excluded.widgets,
                state = excluded.state,
                state_entered_at = excluded.state_entered_at,
                created_at = excluded.created_at,
                archived = excluded.archived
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
            .integer(task.isArchived ? 1 : 0),
        ])
    }

    /// Every task, archived ones included, oldest first.
    public func loadTasks() throws(StorageError) -> [AtelierTask] {
        let statement = try database.prepare("""
            SELECT id, name, project_folder, worktree, branch, agent_session_ids, widgets,
                state, state_entered_at, created_at, archived
            FROM tasks
            ORDER BY created_at, id
            """)
        var tasks: [AtelierTask] = []
        while try statement.step() {
            tasks.append(try Self.task(from: statement))
        }
        return tasks
    }

    /// Adds an entry at the end of its task's journal. The task must already be saved.
    public func append(_ entry: JournalEntry) throws(StorageError) {
        let statement = try database.prepare("INSERT INTO journal (task_id, date, event) VALUES (?, ?, ?)")
        try statement.run([
            .text(entry.taskID.description),
            .real(entry.date.timeIntervalSinceReferenceDate),
            .text(try Self.json(entry.event, column: "event")),
        ])
    }

    /// The task's journal, in the order it was written.
    public func journal(for taskID: TaskID) throws(StorageError) -> [JournalEntry] {
        let statement = try database.prepare("SELECT date, event FROM journal WHERE task_id = ? ORDER BY id")
        try statement.bind([.text(taskID.description)])
        var entries: [JournalEntry] = []
        while try statement.step() {
            let date = Date(timeIntervalSinceReferenceDate: statement.real(at: 0))
            let event = try Self.decode(JournalEvent.self, from: statement.text(at: 1), column: "event")
            entries.append(JournalEntry(taskID: taskID, date: date, event: event))
        }
        return entries
    }

    func schemaVersion() throws(StorageError) -> Int {
        try database.userVersion()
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
            isArchived: row.integer(at: 10) != 0,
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
