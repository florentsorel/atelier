import Foundation

/// Why listening could not start or finish, with what the user can do about it.
enum VoiceCaptureError: Error, Equatable {
    case microphoneUnavailable(reason: String)
    case languageUnsupported(languageTag: String)
    case modelNotInstalled(languageTag: String)
    case recognizerFailed(reason: String)
}
