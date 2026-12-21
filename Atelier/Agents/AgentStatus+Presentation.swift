import AtelierCore
import Foundation

extension AgentStatus {
    /// One line on what the app found, such as “Signed in with a Claude account”.
    var summary: String {
        guard isInstalled else {
            return String(localized: "Not installed", comment: "Agent status: the command was not found.")
        }
        switch signIn {
        case .signedIn(.claudeAccount?):
            return String(localized: "Signed in with a Claude account", comment: "Agent status.")
        case .signedIn(.googleAccount?):
            return String(localized: "Signed in with a Google account", comment: "Agent status.")
        case .signedIn(.apiKey?):
            return String(localized: "Signed in with an API key", comment: "Agent status.")
        case .signedIn(.other(let method)?):
            return String(localized: "Signed in (\(method))", comment: "Agent status. The argument is the sign-in method the agent reports.")
        case .signedIn(nil):
            return String(localized: "Signed in", comment: "Agent status.")
        case .signedOut:
            return String(localized: "Not signed in", comment: "Agent status.")
        case .unknown:
            return String(localized: "Installed, sign-in not known", comment: "Agent status: installed, but the app could not tell whether it is signed in.")
        }
    }

    var symbolName: String {
        guard isInstalled else { return "xmark.circle" }
        switch signIn {
        case .signedIn: return "checkmark.circle"
        case .signedOut: return "exclamationmark.circle"
        case .unknown: return "questionmark.circle"
        }
    }

    /// What the user can do next, if anything. The app never signs in for them.
    var advice: String? {
        let command = kind.command
        guard isInstalled else {
            return String(localized: "Atelier looks for the `\(command)` command in your login shell’s PATH. Install \(kind.name), open a new terminal window to check that `\(command)` runs, then click Check Again.", comment: "Advice for an agent that is not installed. The first and third arguments are its command, the second its name.")
        }
        switch signIn {
        case .signedIn:
            return nil
        case .signedOut:
            return String(localized: "To sign in, run `\(command)` in Terminal and follow its steps, then click Check Again. Atelier never signs in for you and never sees your account or key.", comment: "Advice for an agent that is not signed in. The argument is its command.")
        case .unknown:
            return String(localized: "If it is not signed in yet, run `\(command)` in Terminal and follow its steps.", comment: "Advice for an agent whose sign-in state is not known. The argument is its command.")
        }
    }
}
