/// Something that moves a push-to-talk attempt forward.
public enum PushToTalkEvent: Equatable, Sendable {
    case keyPressed
    case keyReleased
    case heard(partial: String)
    case finished(transcript: String, routing: VoiceRouting)
    case failed(PushToTalkFailure)
    /// The user confirmed the understood command with a click or the Return key.
    case confirmed
    /// The user dismissed the panel, or cancelled while speaking.
    case cancelled
}
