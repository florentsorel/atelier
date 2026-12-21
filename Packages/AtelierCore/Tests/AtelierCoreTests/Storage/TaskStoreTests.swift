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
        #expect(try await reopened.loadTasks() == [launched, upcoming])
        #expect(try await reopened.journal(for: launched.id) == entries)
        #expect(try await reopened.journal(for: upcoming.id).isEmpty)
    }

    @Test func savingAgainUpdatesTheTask() async throws {
        defer { removeFile() }
        let store = try TaskStore(fileURL: fileURL)
        var task = launchedTask()
        try await store.save(task)

        task.name = "renamed"
        task.isArchived = true
        task.worktree = nil
        task.enter(.done, at: created.addingTimeInterval(100))
        try await store.save(task)

        #expect(try await store.loadTasks() == [task])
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

        #expect(try await store.journal(for: first.id).map(\.event) == [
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

    @Test func migratesAnEmptyFileToTheCurrentSchema() async throws {
        defer { removeFile() }
        #expect(FileManager.default.createFile(atPath: fileURL.path(percentEncoded: false), contents: Data()))

        let store = try TaskStore(fileURL: fileURL)

        #expect(try await store.schemaVersion() == 1)
        #expect(try await store.loadTasks().isEmpty)
        let task = launchedTask()
        try await store.save(task)
        try await store.append(JournalEntry(taskID: task.id, event: .messageSent(text: "hello")))
        #expect(try await store.journal(for: task.id).count == 1)
    }

    @Test func reopeningAMigratedFileRunsNoMigration() async throws {
        defer { removeFile() }
        _ = try TaskStore(fileURL: fileURL)

        let database = try SQLiteDatabase(fileURL: fileURL)
        #expect(try TaskStoreSchema.migrate(database) == 1)
    }

    @Test func refusesAFileFromANewerVersion() throws {
        defer { removeFile() }
        try SQLiteDatabase(fileURL: fileURL).setUserVersion(2)

        #expect(throws: StorageError.unsupportedSchemaVersion(found: 2, newestKnown: 1)) {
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
