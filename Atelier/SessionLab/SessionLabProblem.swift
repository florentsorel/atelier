import AtelierCore
import Foundation

/// Something that stops the session lab, with what the user can do about it.
enum SessionLabProblem: Equatable {
    case claudeNotFound
    case launchFailed(reason: String)
    case sendFailed(reason: String)

    init(_ error: ClaudeCodeSessionError) {
        switch error {
        case .launchFailed(_, let reason):
            self = .launchFailed(reason: reason)
        case .alreadyStarted, .notRunning:
            self = .sendFailed(reason: String(localized: "The session is not running.", comment: "Shown when a message is sent to a session that has exited."))
        case .encodingFailed(let reason), .writeFailed(let reason):
            self = .sendFailed(reason: reason)
        }
    }

    var message: String {
        switch self {
        case .claudeNotFound:
            String(localized: "Claude Code was not found. Install it, then check that the claude command works in Terminal.", comment: "Shown when the claude command cannot be found on this Mac.")
        case .launchFailed(let reason):
            String(localized: "Claude Code could not be launched: \(reason)", comment: "Shown when launching Claude Code fails. The argument is the system's reason.")
        case .sendFailed(let reason):
            String(localized: "The message could not be sent: \(reason)", comment: "Shown when writing to the Claude Code session fails. The argument is the reason.")
        }
    }
}
