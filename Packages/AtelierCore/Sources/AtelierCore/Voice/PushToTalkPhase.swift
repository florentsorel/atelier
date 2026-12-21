/// Where a push-to-talk attempt is, from the key press to the user's decision.
public enum PushToTalkPhase: Equatable, Sendable {
    case idle
    /// The key is held and audio is recorded. `partial` is the text recognized so far.
    case listening(partial: String)
    /// The key was released and the recognizer finishes the last words.
    case recognizing(partial: String)
    /// A task and an instruction were understood. They wait for a confirmation on screen.
    case understood(VoiceCommand, transcript: String)
    case notUnderstood(VoiceRouting.NoTaskReason, transcript: String)
    /// The user confirmed the command on screen.
    case confirmed(VoiceCommand)
    case failed(PushToTalkFailure)

    /// Whether audio is being recorded or recognized.
    public var isCapturing: Bool {
        switch self {
        case .listening, .recognizing: true
        default: false
        }
    }
}
