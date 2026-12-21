import Carbon.HIToolbox
import Foundation

/// Why a global shortcut could not be registered.
enum GlobalHotKeyError: Error, Hashable {
    /// Another app, or the system, already registered the same shortcut.
    case alreadyTaken
    case registrationFailed(status: OSStatus)

    /// For a shortcut the user picks, such as the Voice Lab's.
    var message: String {
        switch self {
        case .alreadyTaken:
            String(localized: "Another app already uses this shortcut. Choose another one, or change it in that app.", comment: "Shown when a global shortcut the user picked is already registered by another app.")
        case .registrationFailed:
            registrationFailedMessage
        }
    }

    /// Under one of the app's own shortcuts in Settings, where the user can already pick other keys.
    var settingsMessage: String {
        switch self {
        case .alreadyTaken:
            String(localized: "Another app already uses these keys. Atelier takes them as soon as that app quits or lets them go.", comment: "Shown in Settings under a shortcut that another app has already registered.")
        case .registrationFailed:
            registrationFailedMessage
        }
    }

    /// For the app's own shortcuts. The app tries them again when another app quits and when it
    /// becomes active.
    var appShortcutMessage: String {
        switch self {
        case .alreadyTaken:
            String(localized: "Another app already uses these keys. Atelier takes them as soon as that app quits or lets them go, or you can choose other keys in Settings.", comment: "Shown when Atelier's global shortcuts are already registered by another app.")
        case .registrationFailed:
            registrationFailedMessage
        }
    }

    private var registrationFailedMessage: String {
        guard case .registrationFailed(let status) = self else { return "" }
        return String(localized: "The shortcut could not be registered (error \(status)).", comment: "Shown when registering a global shortcut fails. The argument is a system error code.")
    }
}
