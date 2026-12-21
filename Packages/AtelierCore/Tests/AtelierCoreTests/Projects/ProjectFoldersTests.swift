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
        let repository = URL(filePath: "/Code/api")
        #expect(ProjectFolders.isGitRepository(repository) { $0.path(percentEncoded: false) == "/Code/api/.git" })
        #expect(ProjectFolders.isGitRepository(repository) { _ in false } == false)
    }
}
