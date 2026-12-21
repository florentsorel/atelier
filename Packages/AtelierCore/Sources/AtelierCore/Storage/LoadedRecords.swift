/// What a read found. Rows that cannot be read, for example a state written by a newer
/// Atelier, are skipped and counted, so that one bad row does not hide all the others.
public struct LoadedRecords<Record: Sendable>: Sendable {
    public var records: [Record]
    public var skippedCount: Int

    public init(records: [Record], skippedCount: Int) {
        self.records = records
        self.skippedCount = skippedCount
    }
}

extension LoadedRecords: Equatable where Record: Equatable {}
