/// Why a push-to-talk attempt produced no transcript.
public enum PushToTalkFailure: Equatable, Sendable {
    /// The user denied the microphone, now or earlier.
    case microphoneDenied
    /// The speech model for the language is not on this Mac yet.
    case modelNotInstalled(languageTag: String)
    /// The language is not supported by on-device recognition.
    case languageUnsupported(languageTag: String)
    /// The key was released before anything was recognized.
    case nothingHeard
    /// The audio or the recognizer failed, with the system's reason.
    case recognitionFailed(reason: String)
}
