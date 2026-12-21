/// The layout of the store's file, versioned with `PRAGMA user_version`.
enum TaskStoreSchema {
    /// `migrations[n]` moves a file from version `n` to version `n + 1`. A new version adds a
    /// migration at the end; an existing one is never edited, since files already ran it.
    static let migrations: [String] = [
        """
        CREATE TABLE tasks (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            project_folder TEXT NOT NULL,
            worktree TEXT,
            branch TEXT,
            agent_session_ids TEXT NOT NULL,
            widgets TEXT NOT NULL,
            state TEXT NOT NULL,
            state_entered_at REAL NOT NULL,
            created_at REAL NOT NULL
        );
        CREATE TABLE journal (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            task_id TEXT NOT NULL REFERENCES tasks (id),
            date REAL NOT NULL,
            event TEXT NOT NULL
        );
        CREATE INDEX journal_by_task ON journal (task_id, id);
        """,
    ]

    static var currentVersion: Int {
        migrations.count
    }

    /// Brings the file to the newest version `migrations` know. Each migration runs in its own
    /// transaction, with the version it reaches. Returns the version it found.
    @discardableResult
    static func migrate(
        _ database: SQLiteDatabase,
        with migrations: [String] = migrations
    ) throws(StorageError) -> Int {
        let found = try database.userVersion()
        guard (0...migrations.count).contains(found) else {
            throw .unsupportedSchemaVersion(found: found, newestKnown: migrations.count)
        }
        for version in found..<migrations.count {
            try database.transaction { () throws(StorageError) in
                try database.execute(migrations[version])
                try database.setUserVersion(version + 1)
            }
        }
        return found
    }
}
