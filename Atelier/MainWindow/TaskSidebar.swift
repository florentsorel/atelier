import AtelierCore
import SwiftUI

/// The tasks, grouped by what they need from the user.
struct TaskSidebar: View {
    @Bindable var library: TaskLibrary
    @Bindable var window: MainWindowState
    let shortcuts: GlobalShortcuts
    let widgets: WidgetWindows
    let navigator: TaskNavigator

    var body: some View {
        let numbers = TaskNumbers(library.visibleTasks)
        List(selection: $library.selection) {
            ForEach(TaskListGroup.grouped(library.visibleTasks)) { section in
                Section {
                    ForEach(section.tasks) { task in
                        TaskRow(task: task, shortcutSymbols: shortcutSymbols(of: task, in: numbers))
                            .tag(task.id)
                            .contextMenu {
                                TaskActions(library: library, navigator: navigator, taskID: task.id)
                                Divider()
                                WidgetActions(library: library, widgets: widgets, taskID: task.id)
                            }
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

    private func shortcutSymbols(of task: AtelierTask, in numbers: TaskNumbers) -> String? {
        guard let number = numbers.number(of: task.id),
              let shortcut = AppShortcuts.global(.task(number: number)),
              shortcuts.problem(for: shortcut.action) == nil
        else { return nil }
        return shortcut.symbols
    }
}
