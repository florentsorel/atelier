import Foundation
import SQLite3

/// One connection to a SQLite file. It is not safe to share: its owner makes the calls one
/// at a time.
final class SQLiteDatabase {
    private let connection: OpaquePointer

    init(fileURL: URL) throws(StorageError) {
        let path = fileURL.path(percentEncoded: false)
        var handle: OpaquePointer?
        let status = sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil)
        guard status == SQLITE_OK, let handle else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? String(cString: sqlite3_errstr(status))
            sqlite3_close_v2(handle)
            throw .cannotOpen(path: path, code: status, message: message)
        }
        connection = handle
    }

    deinit {
        sqlite3_close_v2(connection)
    }

    /// How long a statement waits for another connection to release the file before it fails
    /// with `SQLITE_BUSY`.
    func setBusyTimeout(milliseconds: Int32) throws(StorageError) {
        let status = sqlite3_busy_timeout(connection, milliseconds)
        guard status == SQLITE_OK else {
            throw .sqlite(code: status, message: String(cString: sqlite3_errmsg(connection)), sql: "sqlite3_busy_timeout")
        }
    }

    /// Runs one or more statements that take no parameters.
    func execute(_ sql: String) throws(StorageError) {
        var message: UnsafeMutablePointer<CChar>?
        let status = sqlite3_exec(connection, sql, nil, nil, &message)
        defer { sqlite3_free(message) }
        guard status == SQLITE_OK else {
            let text = message.map { String(cString: $0) } ?? String(cString: sqlite3_errmsg(connection))
            throw .sqlite(code: status, message: text, sql: sql)
        }
    }

    func prepare(_ sql: String) throws(StorageError) -> SQLiteStatement {
        var handle: OpaquePointer?
        let status = sqlite3_prepare_v2(connection, sql, -1, &handle, nil)
        guard status == SQLITE_OK, let handle else {
            sqlite3_finalize(handle)
            throw .sqlite(code: status, message: String(cString: sqlite3_errmsg(connection)), sql: sql)
        }
        return SQLiteStatement(handle: handle, connection: connection, sql: sql)
    }

    /// Runs `body` in a transaction, rolled back if it throws.
    func transaction<Result>(_ body: () throws(StorageError) -> Result) throws(StorageError) -> Result {
        try execute("BEGIN IMMEDIATE")
        do throws(StorageError) {
            let result = try body()
            try execute("COMMIT")
            return result
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
    }

    func userVersion() throws(StorageError) -> Int {
        let statement = try prepare("PRAGMA user_version")
        guard try statement.step() else { return 0 }
        return Int(statement.integer(at: 0))
    }

    func setUserVersion(_ version: Int) throws(StorageError) {
        // PRAGMA takes no bound parameters. The value is an integer, so it cannot inject SQL.
        try execute("PRAGMA user_version = \(version)")
    }
}
