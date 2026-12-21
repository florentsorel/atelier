import Foundation

/// Whether the on-device speech model for a language can be used.
enum SpeechModelStatus: Equatable {
    case checking
    case installed
    case needsDownload
    case downloading(fractionCompleted: Double)
    case unsupported
    case failed(reason: String)

    var title: String {
        switch self {
        case .checking:
            String(localized: "Checking…", comment: "Speech model status while the app asks the system.")
        case .installed:
            String(localized: "Installed", comment: "Speech model status: on this Mac.")
        case .needsDownload:
            String(localized: "Not Downloaded", comment: "Speech model status: the model must be downloaded first.")
        case .downloading(let fraction):
            String(localized: "Downloading \(fraction.formatted(.percent.precision(.fractionLength(0))))", comment: "Speech model status while downloading. The argument is a percentage.")
        case .unsupported:
            String(localized: "Not Supported", comment: "Speech model status: the language has no on-device model.")
        case .failed(let reason):
            String(localized: "Failed: \(reason)", comment: "Speech model status after an error. The argument is the system's reason.")
        }
    }
}
