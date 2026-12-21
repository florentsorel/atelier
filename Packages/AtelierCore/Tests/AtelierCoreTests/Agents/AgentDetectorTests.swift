import AtelierCore
import Foundation
import Testing

@Suite(.tags(.process))
struct AgentDetectorTests {
    /// A folder with fake `claude` and `gemini` commands that answer like the real ones.
    private func makeBin() throws -> URL {
        let bin = FileManager.default.temporaryDirectory.appending(path: "agent-detector-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        try write("""
        #!/bin/sh
        case "$1" in
          --version) echo "2.1.346 (Claude Code)" ;;
          auth) echo '{"loggedIn": true, "authMethod": "claude.ai"}' ;;
          *) exit 2 ;;
        esac
        """, to: bin.appending(path: "claude"))
        try write("""
        #!/bin/sh
        echo "0.60.0"
        """, to: bin.appending(path: "gemini"))
        return bin
    }

    private func write(_ script: String, to url: URL) throws {
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path(percentEncoded: false))
    }

    private func detector(path: String, home: URL = URL(filePath: "/nonexistent-home")) -> AgentDetector {
        AgentDetector(
            environment: ["PATH": path],
            home: home,
            locator: ExecutableLocator(),
            fileExists: { _ in false }
        )
    }

    @Test func findsTheAgentsInThePathWithTheirVersionAndSignIn() async throws {
        let bin = try makeBin()
        defer { try? FileManager.default.removeItem(at: bin) }

        let statuses = await detector(path: "/usr/bin:\(bin.path(percentEncoded: false))").detectAll()

        #expect(statuses.map(\.kind) == [.claudeCode, .geminiCLI])
        #expect(statuses[0].executable?.lastPathComponent == "claude")
        #expect(statuses[0].version == "2.1.346")
        #expect(statuses[0].signIn == .signedIn(.claudeAccount))
        #expect(statuses[1].version == "0.60.0")
        #expect(statuses[1].signIn == .signedOut)
    }

    @Test func anAgentOutsideThePathIsNotInstalled() async {
        let status = await AgentDetector(
            environment: ["PATH": "/nonexistent"],
            home: URL(filePath: "/nonexistent-home"),
            locator: ExecutableLocator(isExecutable: { _ in false })
        ).detect(.claudeCode)

        #expect(status.isInstalled == false)
        #expect(status.version == nil)
    }
}
