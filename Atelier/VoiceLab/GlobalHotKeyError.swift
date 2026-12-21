import Carbon.HIToolbox
import Foundation

/// Why a global shortcut could not be registered.
enum GlobalHotKeyError: Error, Equatable {
    /// Another app, or the system, already registered the same shortcut.
    case alreadyTaken
    case registrationFailed(status: OSStatus)

    var message: String {
        switch self {
        case .alreadyTaken:
            String(localized: "Another app already uses this shortcut. Choose another one, or change it in that app.", comment: "Shown when a global shortcut is already registered by another app.")
        case .registrationFailed(let status):
            String(localized: "The shortcut could not be registered (error \(status)).", comment: "Shown when registering a global shortcut fails. The argument is a system error code.")
        }
    }
}
