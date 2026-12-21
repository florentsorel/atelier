import AtelierCore
import Observation

/// What the main window shows besides the tasks: its sheet and its confirmation.
@Observable
final class MainWindowState {
    var isCreatingTask = false
    /// The task the user asked to archive, until they confirm.
    var taskToArchive: TaskID?
}
