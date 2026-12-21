/// An instruction heard by voice, with the task it is meant for. Nothing is sent until the user
/// confirms it on screen.
public struct VoiceCommand: Equatable, Sendable {
    /// The task name exactly as the app knows it, not as it was heard.
    public let taskName: String
    /// The rest of the transcript, as it was heard.
    public let instruction: String

    public init(taskName: String, instruction: String) {
        self.taskName = taskName
        self.instruction = instruction
    }
}
