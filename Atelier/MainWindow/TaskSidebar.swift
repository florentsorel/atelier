import AtelierCore
import SwiftUI

/// The tasks, grouped by what they need from the user.
struct TaskSidebar: View {
    @Bindable var library: TaskLibrary
    @Bindable var window: MainWindowState

    var body: some View {
        List(selection: $library.selection) {
            ForEach(TaskListGroup.grouped(library.visibleTasks)) { section in
                Section {
                    ForEach(section.tasks) { task in
                        TaskRow(task: task)
                            .tag(task.id)
                            .contextMenu { TaskActions(library: library, window: window, taskID: task.id) }
                    }
                } header: {
                    Text(section.group.title)
                }
            }
        }
        .overlay {
            if library.visibleTasks.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "No Tasks", comment: "Empty task list title."), systemImage: "tray")
                } description: {
                    Text("A task runs an agent on a branch of its own.", comment: "Empty task list explanation.")
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                Button {
                    window.isCreatingTask = true
                } label: {
                    Label(String(localized: "New Task", comment: "Sidebar button that opens the New Task sheet."), systemImage: "plus")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .buttonStyle(.borderless)
                .disabled(library.isStoreAvailable == false)
                .padding(.horizontal, 16)
                .frame(height: 44)
            }
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 232, max: 320)
    }
}
