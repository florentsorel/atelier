/// What the app must do with the microphone after an event.
public enum PushToTalkEffect: Equatable, Sendable {
    case startCapture
    /// Stop recording and let the recognizer finish the words already heard.
    case finishCapture
    /// Stop recording and drop what was heard.
    case cancelCapture
}
