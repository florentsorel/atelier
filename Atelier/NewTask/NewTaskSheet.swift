import AppKit
import AtelierCore
import SwiftUI

/// Asks for what a task needs: a name, the project it works on and its branch.
struct NewTaskSheet: View {
    let library: TaskLibrary
    let settings: AppSettings

    @Environment(\.dismiss) private var dismiss
    @AppStorage("newTask.lastProjectFolder") private var lastProjectPath = ""
    @AppStorage("newTask.launchAtOnce") private var launchAtOnce = true
    @State private var name = ""
    @State private var projectFolder: URL?
    @State private var branch = ""
    @State private var isCreating = false
    @State private var problem: TaskProblem?
    @FocusState private var focusedField: Field?

    private enum Field {
        case name, branch
    }

    var body: some View {
        Form {
            Section {
                TextField(
                    String(localized: "Name", comment: "New Task field: the task's name."),
                    text: $name,
                    prompt: Text("passkeys", comment: "Example task name in the New Task sheet.")
                )
                .focused($focusedField, equals: .name)
                LabeledContent(String(localized: "Project", comment: "New Task field: the project folder.")) {
                    HStack {
                        if projectChoices.isEmpty {
                            Text("None", comment: "No project folder chosen yet.")
                                .foregroundStyle(.secondary)
                        } else {
                            Picker(selection: $projectFolder) {
                                ForEach(projectChoices, id: \.self) { folder in
                                    Text(verbatim: "\(folder.lastPathComponent)  \(folder.path(percentEncoded: false).abbreviatingHomeFolder)")
                                        .tag(Optional(folder))
                                }
                            } label: {
                                Text("Project", comment: "New Task field: the project folder.")
                            }
                            .labelsHidden()
                        }
                        Button(String(localized: "Choose…", comment: "Opens a panel to choose the project folder.")) {
                            chooseFolder()
                        }
                    }
                }
                TextField(
                    text: $branch,
                    prompt: Text("feat/passkeys", comment: "Example branch name in the New Task sheet.")
                ) {
                    Text("Branch", comment: "New Task field: the Git branch.")
                        .font(.body)
                }
                .font(.body.monospaced())
                .autocorrectionDisabled()
                .focused($focusedField, equals: .branch)
            } footer: {
                Text("The branch is checked out in a worktree of its own, created from the project’s current commit if it does not exist yet.", comment: "Explanation under the New Task fields.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Section {
                Toggle(String(localized: "Launch the agent now", comment: "New Task option: launch Claude Code right after creating the task."), isOn: $launchAtOnce)
            }
            if let problem {
                Label(problem.message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Color(.stateErrorText))
                    .textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .disabled(isCreating)
        .navigationTitle(String(localized: "New Task", comment: "Title of the New Task sheet."))
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(String(localized: "Cancel", comment: "Closes the New Task sheet without creating a task.")) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(String(localized: "Create", comment: "Creates the task.")) {
                    Task { await create() }
                }
                .disabled(canCreate == false)
            }
        }
        .onAppear {
            if projectFolder == nil {
                let lastProject = ProjectFolders(paths: lastProjectPath.isEmpty ? [] : [lastProjectPath]).folders
                projectFolder = (lastProject + settings.projectFolders.folders).first { ProjectFolderState(of: $0) == .repository }
            }
            focusedField = .name
        }
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedBranch: String { branch.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canCreate: Bool {
        isCreating == false && trimmedName.isEmpty == false && trimmedBranch.isEmpty == false && projectFolder != nil
    }

    /// The project folders of the settings, and the folder chosen with the panel if it is not
    /// one of them.
    private var projectChoices: [URL] {
        var choices = ProjectFolders(settings.projectFolders.folders)
        if let projectFolder {
            choices.add([projectFolder])
        }
        return choices.folders
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = String(localized: "Choose", comment: "Open panel button that picks the project folder.")
        panel.message = String(localized: "Choose the folder of a Git project.", comment: "Open panel message when picking the project folder.")
        panel.directoryURL = projectFolder
        guard panel.runModal() == .OK, let url = panel.url else { return }
        projectFolder = ProjectFolders([url]).folders.first
        problem = nil
    }

    private func create() async {
        guard canCreate, let projectFolder else { return }
        isCreating = true
        defer { isCreating = false }
        do {
            let id = try await library.createTask(name: trimmedName, projectFolder: projectFolder, branch: trimmedBranch)
            lastProjectPath = projectFolder.path(percentEncoded: false)
            dismiss()
            if launchAtOnce {
                await library.launch(id)
            }
        } catch {
            problem = error
            if case .launch(.invalidBranchName) = error {
                focusedField = .branch
            }
        }
    }
}
