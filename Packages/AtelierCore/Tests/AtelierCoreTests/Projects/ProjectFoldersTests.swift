import AtelierCore
import Foundation
import Testing

struct ProjectFoldersTests {
    @Test func foldersKeepTheOrderTheyWereAddedIn() {
        var projects = ProjectFolders()
        projects.add([URL(filePath: "/Code/api"), URL(filePath: "/Code/site")])
        projects.add([URL(filePath: "/Code/amm")])
        #expect(projects.paths == ["/Code/api", "/Code/site", "/Code/amm"])
    }

    @Test func theSameFolderWrittenAnotherWayIsAddedOnce() {
        var projects = ProjectFolders([URL(filePath: "/Code/api")])
        projects.add([
            URL(filePath: "/Code/api/", directoryHint: .isDirectory),
            URL(filePath: "/Code/site/../api"),
        ])
        #expect(projects.paths == ["/Code/api"])
    }

    @Test func removingAFolderKeepsTheOthers() {
        var projects = ProjectFolders(paths: ["/Code/api", "/Code/site"])
        projects.remove(URL(filePath: "/Code/api/", directoryHint: .isDirectory))
        #expect(projects.paths == ["/Code/site"])
    }

    @Test func savedPathsComeBackAsTheSameFolders() {
        let projects = ProjectFolders(paths: ["/Code/api", "/Code/site"])
        #expect(ProjectFolders(paths: projects.paths) == projects)
    }

    @Test func aGitRepositoryHasAGitEntry() {
        let folder = URL(filePath: "/Code/api")
        let existing: Set<String> = ["/Code/api", "/Code/api/.git"]
        #expect(ProjectFolderState(of: folder) { existing.contains($0.path(percentEncoded: false)) } == .repository)
    }

    @Test func aFolderWithoutGitIsNotARepository() {
        let folder = URL(filePath: "/Code/notes")
        #expect(ProjectFolderState(of: folder) { $0.path(percentEncoded: false) == "/Code/notes" } == .notARepository)
    }

    @Test func aFolderThatIsGoneIsMissing() {
        #expect(ProjectFolderState(of: URL(filePath: "/Code/old")) { _ in false } == .missing)
    }
}
