import AppKit
import AtelierCore
import SwiftUI

/// The project folders as a form section: add them with the standard open panel, remove them.
struct ProjectFoldersSection: View {
    @Bindable var settings: AppSettings

    @State private var states: [URL: ProjectFolderState] = [:]

    var body: some View {
        Section {
            if settings.projectFolders.folders.isEmpty {
                Text("No project yet.", comment: "Shown in the project list when it is empty.")
                    .foregroundStyle(.secondary)
            }
            ForEach(settings.projectFolders.folders, id: \.self) { folder in
                row(folder)
            }
        } header: {
            Text("Project Folders", comment: "Section listing the user's project folders.")
        } footer: {
            HStack(alignment: .firstTextBaseline) {
                Text("A task works on one of these projects, in a worktree of its own. New Task offers them first.", comment: "Footer of the project folders section.")
                    .settingsFooter()
                Spacer()
                Button(String(localized: "Add Folders…", comment: "Button that opens a panel to add project folders.")) {
                    addFolders()
                }
            }
        }
        .task(id: settings.projectFolders) {
            states = Dictionary(uniqueKeysWithValues: settings.projectFolders.folders.map { ($0, ProjectFolderState(of: $0)) })
        }
    }

    private func row(_ folder: URL) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: "folder")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: folder.lastPathComponent)
                Text(verbatim: folder.path(percentEncoded: false).abbreviatingHomeFolder)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let warning = warning(for: states[folder]) {
                    Label {
                        Text(warning)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }
                    .font(.callout)
                    .foregroundStyle(Color(.stateErrorText))
                }
            }
            Spacer()
            Button {
                settings.projectFolders.remove(folder)
            } label: {
                Label {
                    Text("Remove \(folder.lastPathComponent)", comment: "Button that removes a project folder from the list. The argument is the folder's name.")
                } icon: {
                    Image(systemName: "minus.circle")
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
            .help(String(localized: "Remove from the List", comment: "Tooltip of the button that removes a project folder. The folder itself stays on disk."))
        }
        .accessibilityElement(children: .contain)
    }

    private func warning(for state: ProjectFolderState?) -> String? {
        switch state {
        case .notARepository:
            String(localized: "Not a Git repository: a task needs one to make its worktree.", comment: "Warning under a project folder that is not a Git repository.")
        case .missing:
            String(localized: "This folder is no longer there. It may have been moved or deleted.", comment: "Warning under a project folder that no longer exists.")
        case .repository, nil:
            nil
        }
    }

    private func addFolders() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.prompt = String(localized: "Add", comment: "Open panel button that adds the chosen project folders.")
        panel.message = String(localized: "Choose the folders of your Git projects.", comment: "Open panel message when adding project folders.")
        guard panel.runModal() == .OK else { return }
        settings.projectFolders.add(panel.urls)
    }
}
