@testable import AtelierCore
import Foundation
import Testing

struct TranscriptTests {
    private let listing = ToolUse(id: "t-1", name: "Bash", input: .object(["command": "ls"]))
    private let reading = ToolUse(id: "t-2", name: "Read", input: .object(["file_path": "/a.txt"]))

    private func kinds(_ transcript: Transcript) -> [TranscriptEntry.Kind] {
        transcript.entries.map(\.kind)
    }

    @Test func keepsTextAndToolCallsInTheOrderTheAgentSentThem() {
        var transcript = Transcript()
        transcript.appendUser("List the files")

        transcript.append(.assistant([.text("Looking."), .toolUse(listing)]))

        #expect(kinds(transcript) == [.user("List the files"), .assistant("Looking."), .tool(listing, result: nil)])
    }

    @Test func attachesEachResultToItsCall() {
        var transcript = Transcript()
        transcript.append(.assistant([.toolUse(listing), .toolUse(reading)]))
        let read = ToolResult(toolUseID: "t-2", text: "hello", isError: false)
        let listed = ToolResult(toolUseID: "t-1", text: "a.txt", isError: false)

        transcript.append(.toolResults([read, listed]))

        #expect(kinds(transcript) == [.tool(listing, result: listed), .tool(reading, result: read)])
    }

    @Test func aResultForAnUnknownCallIsDropped() {
        var transcript = Transcript()
        transcript.append(.assistant([.toolUse(listing)]))

        transcript.append(.toolResults([ToolResult(toolUseID: "other", text: "x", isError: true)]))

        #expect(kinds(transcript) == [.tool(listing, result: nil)])
    }

    @Test func aReusedCallIDGoesToTheCallStillWaiting() {
        var transcript = Transcript()
        let first = ToolResult(toolUseID: "t-1", text: "first", isError: false)
        let second = ToolResult(toolUseID: "t-1", text: "second", isError: false)
        transcript.append(.assistant([.toolUse(listing)]))
        transcript.append(.toolResults([first]))
        transcript.append(.assistant([.toolUse(listing)]))

        transcript.append(.toolResults([second]))

        #expect(kinds(transcript) == [.tool(listing, result: first), .tool(listing, result: second)])
    }

    @Test func otherMessagesAddNothing() {
        var transcript = Transcript()

        transcript.append(.sessionStarted(SessionInfo(sessionID: "s-1")))
        transcript.append(.turnEnded(TurnResult(outcome: .success, text: "Done.")))

        #expect(transcript.isEmpty)
    }

    @Test func recordsDecisionsAndNotices() {
        var transcript = Transcript()
        let request = PermissionRequest(id: "p-1", toolName: "Bash", input: .object(["command": "rm a"]))

        transcript.appendDecision(on: request, allowed: false)
        transcript.appendNotice("The session ended.")

        #expect(kinds(transcript) == [.permissionAnswered(request, allowed: false), .notice("The session ended.")])
    }

    @Test func theAgentsLastTextIsItsQuestionUntilTheUserWrites() {
        var transcript = Transcript()
        #expect(transcript.lastAgentText == nil)

        transcript.appendUser("Clean up the login")
        #expect(transcript.lastAgentText == nil)

        transcript.append(.assistant([.text("Looking."), .toolUse(listing)]))
        transcript.append(.assistant([.text("Keep the old /login route?")]))
        transcript.appendNotice("Turn ended")
        #expect(transcript.lastAgentText == "Keep the old /login route?")

        transcript.appendUser("Remove it")
        #expect(transcript.lastAgentText == nil)
    }

    @Test func toolCallsAfterTheTextDoNotHideIt() {
        var transcript = Transcript()

        transcript.append(.assistant([.text("Running the tests."), .toolUse(listing)]))

        #expect(transcript.lastAgentText == "Running the tests.")
    }
}
