import AtelierCore
import Foundation

/// Something that went wrong with a task, with what the user can do about it.
enum TaskProblem: Error, Equatable, Identifiable {
    case storeUnavailable(StorageError)
    case saveFailed(StorageError)
    /// Tasks the store could not read, for example tasks written by a newer Atelier.
    case skippedTasks(count: Int)
    case launch(TaskLaunchError)
    case session(ClaudeCodeSessionError)
    /// Claude Code no longer has the conversation the task asked it to continue.
    case resumeFailed
    /// The agent was still running after it was stopped, then killed.
    case agentDidNotStop(taskName: String)

    var id: String { String(describing: self) }

    var title: String {
        switch self {
        case .storeUnavailable:
            String(localized: "Tasks Could Not Be Opened", comment: "Alert title when the task database cannot be opened.")
        case .saveFailed:
            String(localized: "The Task Was Not Saved", comment: "Alert title when saving a task fails.")
        case .skippedTasks:
            String(localized: "Some Tasks Are Missing", comment: "Alert title when some stored tasks cannot be read.")
        case .launch:
            String(localized: "The Task Could Not Be Launched", comment: "Title of a launch failure.")
        case .session:
            String(localized: "The Agent Did Not Get It", comment: "Title when writing to the agent session fails.")
        case .resumeFailed:
            String(localized: "The Conversation Could Not Be Continued", comment: "Title when Claude Code cannot resume a task's previous conversation.")
        case .agentDidNotStop:
            String(localized: "The Agent Did Not Stop", comment: "Alert title when an agent is still running after being stopped.")
        }
    }

    var message: String {
        switch self {
        case .storeUnavailable(let error), .saveFailed(let error):
            Self.message(for: error)
        case .skippedTasks(let count):
            String(localized: "\(count) tasks could not be read and are not shown. A newer version of Atelier may have written them. They stay in the file.", comment: "Alert message when stored tasks are skipped. The argument is how many.")
        case .launch(let error):
            Self.message(for: error)
        case .session(let error):
            Self.message(for: error)
        case .resumeFailed:
            String(localized: "Claude Code no longer has this task’s previous conversation. Start a new one in the same worktree: the agent will not remember what was said before.", comment: "Shown when Claude Code cannot resume a task's previous conversation.")
        case .agentDidNotStop(let taskName):
            String(localized: "The agent of “\(taskName)” is still running, so the task was not archived. Try again in a moment.", comment: "Alert message when an agent does not stop. The argument is the task name.")
        }
    }

    private static func message(for error: StorageError) -> String {
        switch error {
        case .unsupportedSchemaVersion:
            String(localized: "The task list was written by a newer version of Atelier. Update Atelier to open it.", comment: "Shown when the task database comes from a newer app.")
        case .cannotOpen(let path, _, let message):
            String(localized: "\(path) could not be opened: \(message)", comment: "Shown when the task database cannot be opened. Arguments: the file path and SQLite's message.")
        case .sqlite(_, let message, _):
            String(localized: "The task database refused the change: \(message)", comment: "Shown when SQLite refuses a statement. The argument is SQLite's message.")
        case .invalidValue(let column, let reason):
            String(localized: "A value could not be stored (\(column): \(reason)).", comment: "Shown when a task value cannot be written. Arguments: the column and the reason.")
        }
    }

    private static func message(for error: TaskLaunchError) -> String {
        switch error {
        case .gitNotFound:
            String(localized: "Git was not found. Install the Xcode Command Line Tools, then try again.", comment: "Shown when the git command cannot be found.")
        case .claudeNotFound:
            String(localized: "Claude Code was not found. Install it, then check that the claude command works in Terminal.", comment: "Shown when the claude command cannot be found on this Mac.")
        case .notARepository(let folder, _):
            String(localized: "\(folder) is not in a Git repository. Choose the folder of a Git project.", comment: "Shown when the chosen project folder is not a Git repository. The argument is the folder.")
        case .invalidBranchName(let branch):
            String(localized: "“\(branch)” is not a valid branch name. Use letters, digits, dashes and slashes, without spaces.", comment: "Shown when the branch name is refused by Git. The argument is the name.")
        case .noBranch:
            String(localized: "This task has no branch, so it has no worktree to run in.", comment: "Shown when a task without branch is launched.")
        case .cannotCreateFolder(let path, let reason):
            String(localized: "The folder for the task’s worktree could not be created (\(path)): \(reason)", comment: "Shown when the worktree's parent folder cannot be created. Arguments: the path and the system's reason.")
        case .worktreeMissing(let path):
            String(localized: "The task’s worktree was removed outside Atelier: \(path)", comment: "Shown when a task's worktree folder is gone. The argument is its path.")
        case .git(.launchFailed(_, let reason)):
            String(localized: "Git could not be launched: \(reason)", comment: "Shown when running git fails. The argument is the system's reason.")
        case .git(.failed(let command, _, let message)):
            String(localized: "\(command) failed: \(message)", comment: "Shown when a git command fails. Arguments: the command and Git's message.")
        case .session(let error):
            message(for: error)
        }
    }

    private static func message(for error: ClaudeCodeSessionError) -> String {
        switch error {
        case .launchFailed(_, let reason):
            String(localized: "Claude Code could not be launched: \(reason)", comment: "Shown when launching Claude Code fails. The argument is the system's reason.")
        case .alreadyStarted, .notRunning:
            String(localized: "The session is not running.", comment: "Shown when a message is sent to a session that has exited.")
        case .encodingFailed(let reason), .writeFailed(let reason):
            String(localized: "The message could not be sent: \(reason)", comment: "Shown when writing to the Claude Code session fails. The argument is the reason.")
        }
    }
}
