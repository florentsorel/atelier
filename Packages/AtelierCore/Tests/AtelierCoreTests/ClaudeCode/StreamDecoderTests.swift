@testable import AtelierCore
import Testing

struct StreamDecoderTests {
    @Test func decodesSessionStart() throws {
        let line = #"{"type":"system","subtype":"init","session_id":"s-1","model":"claude-haiku-5-5","cwd":"/work","permissionMode":"default","claude_code_version":"2.1.346","tools":["Bash"]}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .sessionStarted(SessionInfo(
            sessionID: "s-1",
            model: "claude-haiku-5-5",
            workingDirectory: "/work",
            permissionMode: "default",
            claudeCodeVersion: "2.1.346"
        )))
    }

    @Test func sessionStartWithoutSessionIDThrows() {
        #expect(throws: StreamDecodingError.missingField("session_id")) {
            try StreamDecoder.decode(#"{"type":"system","subtype":"init"}"#)
        }
    }

    @Test func decodesAssistantTextAndToolUseAndDropsThinking() throws {
        let line = #"{"type":"assistant","message":{"role":"assistant","content":[{"type":"thinking","thinking":"","signature":"x"},{"type":"text","text":"Running it."},{"type":"tool_use","id":"toolu_1","name":"Bash","input":{"command":"echo hello > out.txt","description":"Write hello"}}]}}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .assistant([
            .text("Running it."),
            .toolUse(ToolUse(
                id: "toolu_1",
                name: "Bash",
                input: .object(["command": "echo hello > out.txt", "description": "Write hello"])
            )),
        ]))
    }

    @Test(arguments: [
        #"{"type":"user","message":{"role":"user","content":[{"tool_use_id":"toolu_1","type":"tool_result","content":"hello","is_error":false}]}}"#,
        #"{"type":"user","message":{"role":"user","content":[{"tool_use_id":"toolu_1","type":"tool_result","content":[{"type":"text","text":"hello"}]}]}}"#,
    ])
    func decodesToolResultWithStringOrBlockContent(line: String) throws {
        let message = try StreamDecoder.decode(line)

        #expect(message == .toolResults([ToolResult(toolUseID: "toolu_1", text: "hello", isError: false)]))
    }

    @Test func decodesFailedToolResult() throws {
        let line = #"{"type":"user","message":{"role":"user","content":[{"type":"tool_result","content":"The user declined this command.","is_error":true,"tool_use_id":"toolu_2"}]}}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .toolResults([
            ToolResult(toolUseID: "toolu_2", text: "The user declined this command.", isError: true),
        ]))
    }

    @Test func decodesInterruptionNoticeAsUserText() throws {
        let line = #"{"type":"user","message":{"role":"user","content":[{"type":"text","text":"[Request interrupted by user for tool use]"}]}}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .userText("[Request interrupted by user for tool use]"))
    }

    @Test func decodesQuestionSummaryAsBlocked() throws {
        let line = #"{"type":"system","subtype":"post_turn_summary","status_category":"blocked","status_detail":"Do you prefer red or blue?","needs_action":"Do you prefer red or blue?"}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .turnSummary(TurnSummary(
            category: .blocked,
            detail: "Do you prefer red or blue?",
            needsAction: "Do you prefer red or blue?"
        )))
    }

    @Test(arguments: [
        ("review_ready", TurnSummary.Category.reviewReady),
        ("something_new", .other("something_new")),
    ])
    func decodesOtherSummaryCategories(rawCategory: String, category: TurnSummary.Category) throws {
        let line = #"{"type":"system","subtype":"post_turn_summary","status_category":"\#(rawCategory)","status_detail":"Done.","needs_action":""}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .turnSummary(TurnSummary(category: category, detail: "Done.", needsAction: "")))
    }

    @Test func decodesSuccessfulResult() throws {
        let line = #"{"type":"result","subtype":"success","is_error":false,"duration_ms":1910,"result":"Done.","stop_reason":"end_turn","total_cost_usd":0.0084}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .turnEnded(TurnResult(
            outcome: .success,
            text: "Done.",
            stopReason: "end_turn",
            costUSD: 0.0084,
            durationMilliseconds: 1910
        )))
    }

    @Test func decodesInterruptedResultAsError() throws {
        let line = #"{"type":"result","subtype":"error_during_execution","stop_reason":"tool_use"}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .turnEnded(TurnResult(
            outcome: .error(subtype: "error_during_execution"),
            stopReason: "tool_use"
        )))
    }

    @Test func decodesPermissionRequestWithExactCommand() throws {
        let line = #"{"type":"control_request","request_id":"req-1","request":{"subtype":"can_use_tool","tool_name":"Bash","display_name":"Bash","input":{"command":"rm out.txt","description":"Remove out.txt"},"description":"Remove out.txt","permission_suggestions":[]}}"#

        let message = try StreamDecoder.decode(line)

        let expected = PermissionRequest(
            id: "req-1",
            toolName: "Bash",
            input: .object(["command": "rm out.txt", "description": "Remove out.txt"]),
            description: "Remove out.txt"
        )
        #expect(message == .permissionRequest(expected))
        #expect(expected.command == "rm out.txt")
    }

    @Test func keepsOtherControlRequestsSoTheyCanBeDeclined() throws {
        let line = #"{"type":"control_request","request_id":"req-2","request":{"subtype":"hook_callback","callback_id":"x"}}"#

        let message = try StreamDecoder.decode(line)

        #expect(message == .unsupportedControlRequest(requestID: "req-2", subtype: "hook_callback"))
    }

    @Test func decodesControlResponses() throws {
        let success = try StreamDecoder.decode(#"{"type":"control_response","response":{"subtype":"success","request_id":"int-1","response":{"still_queued":[]}}}"#)
        let failure = try StreamDecoder.decode(#"{"type":"control_response","response":{"subtype":"error","request_id":"int-2","error":"No turn to interrupt"}}"#)

        #expect(success == .controlResponse(requestID: "int-1", error: nil))
        #expect(failure == .controlResponse(requestID: "int-2", error: "No turn to interrupt"))
    }

    @Test(arguments: [
        (#"{"type":"rate_limit_event","rate_limit_info":{}}"#, "rate_limit_event", String?.none),
        (#"{"type":"system","subtype":"hook_started","hook_id":"h"}"#, "system", "hook_started"),
        (#"{"type":"system","subtype":"task_summary","detail":null}"#, "system", "task_summary"),
    ])
    func ignoresMessagesTheAppDoesNotUse(line: String, type: String, subtype: String?) throws {
        let message = try StreamDecoder.decode(line)

        #expect(message == .ignored(type: type, subtype: subtype))
    }

    @Test(arguments: ["", "not json", "{\"type\":"])
    func rejectsInvalidJSON(line: String) {
        #expect(throws: StreamDecodingError.invalidJSON) {
            try StreamDecoder.decode(line)
        }
    }

    @Test func rejectsMessageWithoutType() {
        #expect(throws: StreamDecodingError.missingField("type")) {
            try StreamDecoder.decode(#"{"subtype":"init"}"#)
        }
    }
}
