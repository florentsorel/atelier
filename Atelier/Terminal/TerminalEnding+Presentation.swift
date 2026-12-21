import AtelierCore
import Darwin
import Foundation

extension TerminalEnding {
    var message: String {
        switch self {
        case .exited(status: 0):
            String(localized: "The shell ended.", comment: "Shown under a terminal whose shell exited normally.")
        case .exited(let status):
            String(localized: "The shell ended with status \(status).", comment: "Shown under a terminal whose shell exited with an error. The argument is the exit status.")
        case .signaled(let signal):
            String(localized: "The shell was stopped by signal \(Self.signalName(signal)).", comment: "Shown under a terminal whose shell was killed by a signal. The argument is the signal name, such as SIGKILL.")
        case .lost:
            String(localized: "The shell ended.", comment: "Shown under a terminal whose shell exited normally.")
        }
    }

    private static func signalName(_ signal: Int32) -> String {
        guard signal > 0, signal < NSIG else { return String(signal) }
        let name = withUnsafePointer(to: sys_signame) { table in
            table.withMemoryRebound(to: UnsafePointer<CChar>?.self, capacity: Int(NSIG)) { $0[Int(signal)] }
        }
        guard let name else { return String(signal) }
        return "SIG" + String(cString: name).uppercased()
    }
}

extension TerminalProcessError {
    var message: String {
        switch self {
        case .noPseudoTerminal(let code):
            String(localized: "macOS has no terminal left to give (\(String(cString: strerror(code)))). Close a few terminals and try again.", comment: "Shown when no pseudo-terminal is available. The argument is the system's error message.")
        case .cannotStart(let shell, let directory, let code):
            String(localized: "\(shell) could not start in \(directory): \(String(cString: strerror(code))).", comment: "Shown when the shell could not start. The arguments are the shell, the folder and the system's error message.")
        case .alreadyStarted:
            String(localized: "The shell is already running.", comment: "Shown when a terminal is asked to start a shell twice.")
        }
    }
}

extension ForegroundJob {
    var displayName: String {
        name ?? String(localized: "A command", comment: "Stands for a command running in a terminal whose name is unknown.")
    }
}
