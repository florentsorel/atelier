import AtelierCore
import Darwin
import Foundation
import Observation

/// The terminals of the tasks, one per task, made the first time a task's terminal is shown.
@Observable
final class TerminalSessions {
    @ObservationIgnored private var sessions: [TaskID: TerminalSession] = [:]
    @ObservationIgnored private let settings: AppSettings

    init(settings: AppSettings) {
        self.settings = settings
    }

    /// The task's terminal, made if needed. `nil` for a task that has no worktree to run in.
    func session(for task: AtelierTask) -> TerminalSession? {
        if let session = sessions[task.id] {
            return session
        }
        guard let worktree = task.worktree else { return nil }
        let session = TerminalSession(taskID: task.id, taskName: task.name, textSize: settings.terminalTextSize) {
            let environment = await LoginEnvironment.shared.load()
            return TerminalLaunch.loginShell(
                in: worktree,
                loginEnvironment: environment,
                accountShell: Self.accountShell,
                localeIdentifier: Self.localeIdentifier
            )
        }
        sessions[task.id] = session
        return session
    }

    func existing(_ id: TaskID) -> TerminalSession? {
        sessions[id]
    }

    /// Ends the task's terminal and forgets it: showing it again starts a new shell.
    func end(_ id: TaskID) async {
        guard let session = sessions.removeValue(forKey: id) else { return }
        await session.end()
    }

    func endAll() async {
        let ending = sessions.values
        sessions.removeAll()
        await withTaskGroup(of: Void.self) { group in
            for session in ending {
                group.addTask { await session.end() }
            }
        }
    }

    /// The commands that run in front of a shell, by task: quitting would stop them.
    func runningCommands() async -> [(TaskID, ForegroundJob)] {
        var running: [(TaskID, ForegroundJob)] = []
        for (id, session) in sessions {
            if let job = await session.foregroundJob() {
                running.append((id, job))
            }
        }
        return running
    }

    var textSize: TerminalTextSize {
        settings.terminalTextSize
    }

    /// Every terminal shows its text at the same size.
    func setTextSize(_ size: TerminalTextSize) {
        settings.terminalTextSize = size
        for session in sessions.values {
            session.apply(size)
        }
    }

    /// The shell of the user's account, for a login environment that names none.
    private static var accountShell: String? {
        guard let entry = getpwuid(getuid()), let shell = entry.pointee.pw_shell else { return nil }
        return String(cString: shell)
    }

    /// The user's language and region, such as `fr_FR`, or nothing when macOS gives no region:
    /// a locale needs both.
    private static var localeIdentifier: String {
        let locale = Locale.current
        guard let language = locale.language.languageCode?.identifier, let region = locale.region?.identifier else { return "" }
        return "\(language)_\(region)"
    }
}
