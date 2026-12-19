/// Claude Code's own reading of a finished turn.
///
/// It tells a question to the user apart from finished work, so the app does not have
/// to guess it from the last message.
public struct TurnSummary: Sendable, Equatable {
    public enum Category: Sendable, Equatable {
        /// The agent cannot go on without the user, usually because it asked a question.
        case blocked
        /// The agent finished and its work can be reviewed.
        case reviewReady
        case other(String)
    }

    public var category: Category
    public var detail: String
    /// What the user is asked to do. Empty when nothing is asked.
    public var needsAction: String

    public init(category: Category, detail: String, needsAction: String) {
        self.category = category
        self.detail = detail
        self.needsAction = needsAction
    }
}
