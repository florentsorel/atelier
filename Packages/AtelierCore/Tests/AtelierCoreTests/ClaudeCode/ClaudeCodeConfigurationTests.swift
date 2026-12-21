@testable import AtelierCore
import Foundation
import Testing

struct ClaudeCodeConfigurationTests {
    private let workingDirectory = URL(filePath: "/work", directoryHint: .isDirectory)

    @Test func streamsJSONBothWaysAndRoutesPermissionsToTheApp() {
        let configuration = ClaudeCodeConfiguration(executable: URL(filePath: "/bin/claude"), workingDirectory: workingDirectory)

        #expect(configuration.arguments == [
            "--print",
            "--input-format", "stream-json",
            "--output-format", "stream-json",
            "--verbose",
            "--permission-prompt-tool", "stdio",
        ])
    }

    @Test func addsTheModelAndKeepsLeadingArgumentsFirst() {
        let configuration = ClaudeCodeConfiguration(
            executable: URL(filePath: "/bin/sh"),
            leadingArguments: ["wrapper.sh"],
            workingDirectory: workingDirectory,
            model: "claude-haiku-5-5"
        )

        #expect(configuration.arguments.first == "wrapper.sh")
        #expect(configuration.arguments.suffix(2) == ["--model", "claude-haiku-5-5"])
    }

    @Test func resumesTheGivenSession() {
        let configuration = ClaudeCodeConfiguration(
            executable: URL(filePath: "/bin/claude"),
            workingDirectory: workingDirectory,
            resumeSessionID: "session-1"
        )

        #expect(configuration.arguments.suffix(2) == ["--resume", "session-1"])
    }
}
