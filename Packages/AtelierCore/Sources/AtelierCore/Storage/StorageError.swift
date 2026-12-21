public enum StorageError: Error, Equatable {
    case cannotOpen(path: String, code: Int32, message: String)
    /// SQLite refused a statement. The message is SQLite's own.
    case sqlite(code: Int32, message: String, sql: String)
    /// The file was written by a newer version of Atelier, which this one cannot read safely.
    case unsupportedSchemaVersion(found: Int, newestKnown: Int)
    /// A value could not be written, or a stored value could not be read back.
    case invalidValue(column: String, reason: String)
}
