import AtelierCore
import Observation
import SwiftUI

/// What the main window shows besides the tasks: its sidebar, its sheet and its confirmation.
@Observable
final class MainWindowState {
    var columnVisibility = NavigationSplitViewVisibility.automatic
    var isCreatingTask = false
    /// The first-launch setup, also opened again from Settings.
    var isShowingSetup = false
    /// The task the user asked to archive, until they confirm.
    var taskToArchive: TaskID?
}
