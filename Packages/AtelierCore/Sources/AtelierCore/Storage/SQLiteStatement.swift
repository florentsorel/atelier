import SQLite3

/// A prepared statement. It belongs to the connection that prepared it and shares its
/// isolation.
final class SQLiteStatement {
    private let handle: OpaquePointer
    private let connection: OpaquePointer
    private let sql: String

    init(handle: OpaquePointer, connection: OpaquePointer, sql: String) {
        self.handle = handle
        self.connection = connection
        self.sql = sql
    }

    deinit {
        sqlite3_finalize(handle)
    }

    func bind(_ values: [SQLiteValue]) throws(StorageError) {
        try check(sqlite3_reset(handle))
        try check(sqlite3_clear_bindings(handle))
        // SQLITE_TRANSIENT is a C macro that casts -1 to a destructor, which Swift does not
        // import. It tells SQLite to copy the text before the call returns, since the Swift
        // string's buffer does not outlive the call.
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (offset, value) in values.enumerated() {
            let index = Int32(offset + 1)
            let status = switch value {
            case .integer(let integer): sqlite3_bind_int64(handle, index, integer)
            case .real(let real): sqlite3_bind_double(handle, index, real)
            case .text(let text): sqlite3_bind_text(handle, index, text, -1, transient)
            case .null: sqlite3_bind_null(handle, index)
            }
            try check(status)
        }
    }

    /// Moves to the next row. Returns `false` once there are no more rows.
    func step() throws(StorageError) -> Bool {
        let status = sqlite3_step(handle)
        switch status {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        default: throw error(status)
        }
    }

    /// Runs a statement that returns no rows.
    func run(_ values: [SQLiteValue] = []) throws(StorageError) {
        try bind(values)
        while try step() {}
    }

    func isNull(at column: Int32) -> Bool {
        sqlite3_column_type(handle, column) == SQLITE_NULL
    }

    func integer(at column: Int32) -> Int64 {
        sqlite3_column_int64(handle, column)
    }

    func real(at column: Int32) -> Double {
        sqlite3_column_double(handle, column)
    }

    func text(at column: Int32) -> String? {
        sqlite3_column_text(handle, column).map { String(cString: $0) }
    }

    private func check(_ status: Int32) throws(StorageError) {
        guard status == SQLITE_OK else { throw error(status) }
    }

    private func error(_ status: Int32) -> StorageError {
        .sqlite(code: status, message: String(cString: sqlite3_errmsg(connection)), sql: sql)
    }
}
