@testable import AtelierCore
import Foundation
import Testing

struct WorktreeLayoutTests {
    private let layout = WorktreeLayout(root: URL(filePath: "/Worktrees", directoryHint: .isDirectory))
    private let repository = URL(filePath: "/Users/me/Code/api", directoryHint: .isDirectory)
    private let taskID = TaskID(UUID(uuidString: "8F14E45F-CEEA-467A-9575-A1B2C3D4E5F6")!)

    @Test func putsTheBranchUnderItsProject() {
        let folder = layout.folder(repository: repository, branch: "fix-login", taskID: taskID) { _ in false }

        #expect(folder.path(percentEncoded: false) == "/Worktrees/api/fix-login/")
    }

    @Test func turnsSlashesIntoDashes() {
        let folder = layout.folder(repository: repository, branch: "feat/auth/passkeys", taskID: taskID) { _ in false }

        #expect(folder.path(percentEncoded: false) == "/Worktrees/api/feat-auth-passkeys/")
    }

    @Test func addsTheTaskIDWhenTheFolderIsTaken() {
        let folder = layout.folder(repository: repository, branch: "feat/passkeys", taskID: taskID) { url in
            url.lastPathComponent == "feat-passkeys"
        }

        #expect(folder.path(percentEncoded: false) == "/Worktrees/api/feat-passkeys-8f14e45f/")
    }

    @Test func containsTheFoldersUnderItsRoot() {
        let layout = WorktreeLayout(root: URL(filePath: "/tmp/Atelier/Worktrees", directoryHint: .isDirectory))

        #expect(layout.contains(URL(filePath: "/tmp/Atelier/Worktrees/project/feat-x")))
        #expect(layout.contains(URL(filePath: "/tmp/Atelier/WorktreesOld/project/feat-x")) == false)
        #expect(layout.contains(URL(filePath: "/tmp/Atelier/Worktrees")) == false)
        #expect(layout.contains(URL(filePath: "/tmp/Atelier/Worktrees/../elsewhere")) == false)
    }
}

