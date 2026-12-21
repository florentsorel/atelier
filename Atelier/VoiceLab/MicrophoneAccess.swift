import AVFoundation

/// The user's answer to the microphone permission prompt.
enum MicrophoneAccess: Equatable {
    case notDetermined
    case granted
    case denied

    static var current: MicrophoneAccess {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: .granted
        case .denied: .denied
        default: .notDetermined
        }
    }

    /// Shows the system prompt the first time, with the app's usage description.
    static func request() async -> MicrophoneAccess {
        await AVAudioApplication.requestRecordPermission() ? .granted : .denied
    }

    var title: String {
        switch self {
        case .notDetermined:
            String(localized: "Not Asked Yet", comment: "Microphone permission status before the first prompt.")
        case .granted:
            String(localized: "Allowed", comment: "Microphone permission status.")
        case .denied:
            String(localized: "Denied", comment: "Microphone permission status.")
        }
    }

    static let privacySettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")
}
