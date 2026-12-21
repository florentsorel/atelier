/// Who is recording a shortcut. One recorder at a time: a new one takes over, and only the
/// recorder that holds the recording can end it, so that an older one stopping late does not
/// end the newer one's.
public struct RecordingOwnership<Owner: Hashable & Sendable>: Sendable {
    public private(set) var owner: Owner?

    public init() {}

    public var isRecording: Bool {
        owner != nil
    }

    /// Makes `owner` the recorder. Returns the recorder it takes over from, to stop.
    public mutating func begin(_ owner: Owner) -> Owner? {
        let previous = self.owner
        self.owner = owner
        return previous == owner ? nil : previous
    }

    /// Ends the recording if `owner` holds it. Returns whether it did.
    @discardableResult
    public mutating func end(_ owner: Owner) -> Bool {
        guard self.owner == owner else { return false }
        self.owner = nil
        return true
    }
}
