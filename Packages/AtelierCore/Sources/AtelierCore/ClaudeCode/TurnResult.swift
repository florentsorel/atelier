/// The last message of a turn.
public struct TurnResult: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        case success
        /// The turn stopped early. The subtype comes from Claude Code, for example
        /// `error_during_execution` after an interruption or `error_max_turns`.
        case error(subtype: String)
    }

    public var outcome: Outcome
    public var text: String?
    public var stopReason: String?
    public var costUSD: Double?
    public var durationMilliseconds: Int?

    public init(
        outcome: Outcome,
        text: String? = nil,
        stopReason: String? = nil,
        costUSD: Double? = nil,
        durationMilliseconds: Int? = nil
    ) {
        self.outcome = outcome
        self.text = text
        self.stopReason = stopReason
        self.costUSD = costUSD
        self.durationMilliseconds = durationMilliseconds
    }
}
