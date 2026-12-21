@testable import AtelierCore
import Foundation
import Testing

struct TaskStoreTests {
    private let fileURL = URL.temporaryDirectory.appending(path: "atelier-store-\(UUID().uuidString).sqlite")
    private let created = Date(timeIntervalSinceReferenceDate: 800_000_000.123_456)

    private func removeFile() {
        for suffix in ["", "-journal", "-wal", "-shm"] {
            try? FileManager.default.removeItem(at: URL(filePath: fileURL.path(percentEncoded: false) + suffix))
        }
    }

    private func launchedTask() -> AtelierTask {
        var widgets = WidgetBoard(widgets: [.agent, .terminal])
        widgets.detach(.agent)
        widgets.setFrame(WidgetFrame(x: 120.5, y: -40, width: 640, height: 480), of: .agent)
        widgets.setFrame(WidgetFrame(x: 10, y: 10, width: 300, height: 200), of: .terminal)
        var task = AtelierTask(
            name: "toto",
            projectFolder: URL(filePath: "/Users/me/Code/my project", directoryHint: .isDirectory),
            worktree: URL(filePath: "/Users/me/Code/my project/.worktrees/toto", directoryHint: .isDirectory),
            branch: "feat/toto",
            agentSessionIDs: ["s-1", "s-2"],
            widgets: widgets,
            createdAt: created
        )
        task.enter(.permission, at: created.addingTimeInterval(42.5))
        return task
    }

    private func count(_ table: String, in database: SQLiteDatabase) throws -> Int64 {
        let statement = try database.prepare("SELECT count(*) FROM \(table)")
        #expect(try statement.step())
        return statement.integer(at: 0)
    }

    @Test func roundTripsTasksAndJournalsAcrossReopening() async throws {
        defer { removeFile() }
        let launched = launchedTask()
        let upcoming = AtelierTask(
            name: "later",
            projectFolder: URL(filePath: "/Users/me/Code/other", directoryHint: .isDirectory),
            createdAt: created.addingTimeInterval(1)
        )
        let entries = [
            JournalEntry(taskID: launched.id, date: created.addingTimeInterval(1), event: .messageSent(text: "Rename the file")),
            JournalEntry(taskID: launched.id, date: created.addingTimeInterval(2), event: .stateChanged(from: .upcoming, to: .running)),
            JournalEntry(taskID: launched.id, date: created.addingTimeInterval(3), event: .permissionDecided(
                toolName: "Bash", command: "rm -rf build", decision: .deny(reason: "Not now")
            )),
            JournalEntry(taskID: launched.id, date: created.addingTimeInterval(4), event: .permissionDecided(
                toolName: "Write", command: nil, decision: .allow
            )),
        ]

        do {
            let store = try TaskStore(fileURL: fileURL)
            try await store.save(launched)
            try await store.save(upcoming)
            for entry in entries {
                try await store.append(entry)
            }
        }

        let reopened = try TaskStore(fileURL: fileURL)
        #expect(try await reopened.loadTasks() == LoadedRecords(records: [launched, upcoming], skippedCount: 0))
        #expect(try await reopened.journal(for: launched.id) == LoadedRecords(records: entries, skippedCount: 0))
        #expect(try await reopened.journal(for: upcoming.id).records.isEmpty)
    }

    @Test func savingAgainUpdatesTheTask() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        var task = launchedTask()
        try await store.save(task)

        task.name = "renamed"
        task.worktree = nil
        task.archive(at: created.addingTimeInterval(100))
        try await store.save(task)

        let loaded = try await store.loadTasks().records
        #expect(loaded == [task])
        #expect(loaded.first?.isArchived == true)
    }

    @Test func recordSavesTheTaskAndItsEntriesTogether() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        var task = launchedTask()
        let date = created.addingTimeInterval(60)
        let entered = task.enter(.running, at: date)
        let previous = try #require(entered)

        try await store.record(task, entries: [
            JournalEntry(taskID: task.id, date: date, event: .stateChanged(from: previous, to: .running)),
        ])

        #expect(try await store.loadTasks().records == [task])
        #expect(try await store.journal(for: task.id).records.map(\.event) == [.stateChanged(from: .permission, to: .running)])
    }

    @Test func recordWritesNothingWhenAnEntryFails() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        let task = launchedTask()

        await #expect(throws: StorageError.self) {
            try await store.record(task, entries: [
                JournalEntry(taskID: task.id, event: .messageSent(text: "kept only if all is kept")),
                JournalEntry(taskID: TaskID(), event: .messageSent(text: "no such task")),
            ])
        }

        #expect(try await store.loadTasks().records.isEmpty)
        #expect(try await store.journal(for: task.id).records.isEmpty)
    }

    @Test func journalKeepsTheWritingOrderPerTask() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        let first = launchedTask()
        let second = AtelierTask(name: "other", projectFolder: URL(filePath: "/tmp/other"), createdAt: created)
        try await store.save(first)
        try await store.save(second)

        try await store.append(JournalEntry(taskID: first.id, date: created, event: .messageSent(text: "one")))
        try await store.append(JournalEntry(taskID: second.id, date: created, event: .messageSent(text: "elsewhere")))
        try await store.append(JournalEntry(taskID: first.id, date: created, event: .messageSent(text: "two")))

        #expect(try await store.journal(for: first.id).records.map(\.event) == [
            .messageSent(text: "one"), .messageSent(text: "two"),
        ])
    }

    @Test func journalNeedsASavedTask() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)

        await #expect(throws: StorageError.self) {
            try await store.append(JournalEntry(taskID: TaskID(), event: .messageSent(text: "lost")))
        }
    }

    @Test func skipsAndCountsRowsItCannotRead() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        let task = launchedTask()
        try await store.save(task)
        try await store.append(JournalEntry(taskID: task.id, date: created, event: .messageSent(text: "readable")))

        let other = try SQLiteDatabase(fileURL: fileURL)
        try other.execute("""
            INSERT INTO tasks VALUES
                ('\(UUID().uuidString)', 'paused', 'file:///tmp/a/', NULL, NULL, '[]',
                 '{"widgets":[],"detached":[]}', 'paused', 0, 1),
                ('\(UUID().uuidString)', 'canvas', 'file:///tmp/b/', NULL, NULL, '[]',
                 '{"widgets":["canvas"],"detached":[]}', 'running', 0, 2);
            INSERT INTO journal (task_id, date, event) VALUES
                ('\(task.id)', 1, '{"voiceCommand":{"text":"rerun"}}');
            """)

        let tasks = try await store.loadTasks()
        #expect(tasks.records == [task])
        #expect(tasks.skippedCount == 2)
        let journal = try await store.journal(for: task.id)
        #expect(journal.records.map(\.event) == [.messageSent(text: "readable")])
        #expect(journal.skippedCount == 1)
    }

    @Test func readsABoardSavedWithoutFrames() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        let id = UUID()

        let other = try SQLiteDatabase(fileURL: fileURL)
        try other.execute("""
            INSERT INTO tasks VALUES
                ('\(id.uuidString)', 'older', 'file:///tmp/a/', 'file:///tmp/w/', 'feat/a', '[]',
                 '{"widgets":["agent"],"detached":["agent"]}', 'review', 0, 1);
            """)

        let task = try #require(try await store.loadTasks().records.first)
        #expect(task.widgets.placement(of: .agent) == .detached)
        #expect(task.widgets.frame(of: .agent) == nil)
    }

    @Test func usesWriteAheadLogging() async throws {
        defer { removeFile() }
        _ = try TaskStore(fileURL: fileURL)

        let statement = try SQLiteDatabase(fileURL: fileURL).prepare("PRAGMA journal_mode")
        #expect(try statement.step())
        #expect(statement.text(at: 0) == "wal")
    }

    @Test func migratesAnEmptyFileToTheCurrentSchema() async throws {
        defer { removeFile() }
        #expect(FileManager.default.createFile(atPath: fileURL.path(percentEncoded: false), contents: Data()))

        let store = try TaskStore(fileURL: fileURL)

        #expect(try await store.schemaVersion() == 1)
        #expect(try await store.loadTasks().records.isEmpty)
        let task = launchedTask()
        try await store.save(task)
        try await store.append(JournalEntry(taskID: task.id, event: .messageSent(text: "hello")))
        #expect(try await store.journal(for: task.id).records.count == 1)
    }

    @Test func reopeningAMigratedFileRunsNoMigration() async throws {
        defer { removeFile() }
        _ = try TaskStore(fileURL: fileURL)

        let database = try SQLiteDatabase(fileURL: fileURL)
        #expect(try TaskStoreSchema.migrate(database) == 1)
    }

    @Test func failingMigrationRollsBack() throws {
        defer { removeFile() }
        let database = try SQLiteDatabase(fileURL: fileURL)

        #expect(throws: StorageError.self) {
            try TaskStoreSchema.migrate(database, with: ["CREATE TABLE half (x); THIS IS NOT SQL;"])
        }

        #expect(try database.userVersion() == 0)
        let statement = try database.prepare("SELECT count(*) FROM sqlite_master WHERE name = 'half'")
        #expect(try statement.step())
        #expect(statement.integer(at: 0) == 0)
    }

    @Test(arguments: [2, -1])
    func refusesAnUnknownSchemaVersion(version: Int) throws {
        defer { removeFile() }
        try SQLiteDatabase(fileURL: fileURL).setUserVersion(version)

        #expect(throws: StorageError.unsupportedSchemaVersion(found: version, newestKnown: 1)) {
            try TaskStore(fileURL: fileURL)
        }
    }

    @Test func reportsSQLiteMessageWhenTheFileCannotBeOpened() {
        let missing = URL(filePath: "/nonexistent-\(UUID().uuidString)/store.sqlite")

        #expect {
            try TaskStore(fileURL: missing)
        } throws: { error in
            guard case StorageError.cannotOpen(let path, _, let message) = error else { return false }
            return path == missing.path(percentEncoded: false) && message.isEmpty == false
        }
    }
}
