/// What the parser understood from a transcript.
public enum VoiceRouting: Equatable, Sendable {
    case command(VoiceCommand)
    case noTaskUnderstood(NoTaskReason)

    /// Why no task was picked. The parser says so rather than guess, because a command sent to the
    /// wrong agent is worse than a command not sent.
    public enum NoTaskReason: Equatable, Sendable {
        /// The transcript does not start with "on <task>" or its French equivalent.
        case noTaskMentioned
        /// A task was named, but it is not close enough to any known task.
        case unknownTask(heard: String)
        /// Two or more tasks are equally close to what was heard.
        case ambiguousTask(heard: String, candidates: [String])
        /// The task was understood, but nothing follows it.
        case noInstruction(taskName: String)
    }
}
