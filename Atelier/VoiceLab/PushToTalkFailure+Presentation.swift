import AtelierCore
import Foundation

extension PushToTalkFailure {
    var message: String {
        switch self {
        case .microphoneDenied:
            String(localized: "Atelier cannot use the microphone. Allow it in System Settings, Privacy & Security, Microphone.", comment: "Voice panel: the microphone permission was denied.")
        case .modelNotInstalled(let tag):
            String(localized: "The speech model for \(tag) is not on this Mac yet. Download it in the Voice Lab.", comment: "Voice panel: the speech model is missing. The argument is a language tag such as fr-FR.")
        case .languageUnsupported(let tag):
            String(localized: "On-device recognition does not support \(tag).", comment: "Voice panel: the language is not supported. The argument is a language tag.")
        case .nothingHeard:
            String(localized: "Nothing was heard. Hold the shortcut while you speak.", comment: "Voice panel: the transcript is empty.")
        case .recognitionFailed(let reason):
            String(localized: "Recognition failed: \(reason)", comment: "Voice panel: the recognizer or the audio failed. The argument is the system's reason.")
        }
    }

    init(_ error: VoiceCaptureError) {
        switch error {
        case .microphoneUnavailable(let reason), .recognizerFailed(let reason):
            self = .recognitionFailed(reason: reason)
        case .languageUnsupported(let tag):
            self = .languageUnsupported(languageTag: tag)
        case .modelNotInstalled(let tag):
            self = .modelNotInstalled(languageTag: tag)
        }
    }
}
