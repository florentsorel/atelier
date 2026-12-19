public enum ClaudeCodeSessionError: Error, Equatable {
    case alreadyStarted
    case notRunning
    case launchFailed(executable: String, reason: String)
    case encodingFailed(reason: String)
    case writeFailed(reason: String)
}
