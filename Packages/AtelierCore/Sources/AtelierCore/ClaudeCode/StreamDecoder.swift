import Foundation

/// Reads the lines Claude Code writes with `--output-format stream-json`.
///
/// Only the fields the app uses are read. Unknown message types are returned as
/// `.ignored`, because Claude Code adds new ones between versions.
public enum StreamDecoder {
    public static func decode(_ line: String) throws(StreamDecodingError) -> StreamMessage {
        let json: JSONValue
        do {
            json = try JSONDecoder().decode(JSONValue.self, from: Data(line.utf8))
        } catch {
            throw .invalidJSON
        }
        guard let type = json["type"]?.stringValue else {
            throw .missingField("type")
        }
        let subtype = json["subtype"]?.stringValue

        switch (type, subtype) {
        case ("system", "init"):
            return .sessionStarted(try sessionInfo(from: json))
        case ("system", "post_turn_summary"):
            return .turnSummary(turnSummary(from: json))
        case ("assistant", _):
            return .assistant(assistantBlocks(from: json))
        case ("user", _):
            return userMessage(from: json)
        case ("result", let subtype?):
            return .turnEnded(turnResult(from: json, subtype: subtype))
        case ("control_request", _):
            return try controlRequest(from: json)
        case ("control_response", _):
            return try controlResponse(from: json)
        default:
            return .ignored(type: type, subtype: subtype)
        }
    }

    private static func sessionInfo(from json: JSONValue) throws(StreamDecodingError) -> SessionInfo {
        guard let sessionID = json["session_id"]?.stringValue else {
            throw .missingField("session_id")
        }
        return SessionInfo(
            sessionID: sessionID,
            model: json["model"]?.stringValue,
            workingDirectory: json["cwd"]?.stringValue,
            permissionMode: json["permissionMode"]?.stringValue,
            claudeCodeVersion: json["claude_code_version"]?.stringValue
        )
    }

    private static func turnSummary(from json: JSONValue) -> TurnSummary {
        let category: TurnSummary.Category = switch json["status_category"]?.stringValue {
        case "blocked": .blocked
        case "review_ready": .reviewReady
        case let other: .other(other ?? "")
        }
        return TurnSummary(
            category: category,
            detail: json["status_detail"]?.stringValue ?? "",
            needsAction: json["needs_action"]?.stringValue ?? ""
        )
    }

    private static func assistantBlocks(from json: JSONValue) -> [AssistantBlock] {
        let content = json["message"]?["content"]?.arrayValue ?? []
        return content.compactMap { block in
            switch block["type"]?.stringValue {
            case "text":
                block["text"]?.stringValue.map(AssistantBlock.text)
            case "tool_use":
                if let id = block["id"]?.stringValue, let name = block["name"]?.stringValue {
                    .toolUse(ToolUse(id: id, name: name, input: block["input"] ?? .object([:])))
                } else {
                    nil
                }
            default:
                nil
            }
        }
    }

    private static func userMessage(from json: JSONValue) -> StreamMessage {
        let content = json["message"]?["content"]
        if let text = content?.stringValue {
            return .userText(text)
        }
        let blocks = content?.arrayValue ?? []
        let results = blocks.compactMap { block -> ToolResult? in
            guard block["type"]?.stringValue == "tool_result",
                  let toolUseID = block["tool_use_id"]?.stringValue
            else { return nil }
            return ToolResult(
                toolUseID: toolUseID,
                text: text(of: block["content"]),
                isError: block["is_error"]?.boolValue ?? false
            )
        }
        if results.isEmpty {
            return .userText(blocks.compactMap { $0["text"]?.stringValue }.joined(separator: "\n"))
        }
        return .toolResults(results)
    }

    private static func text(of content: JSONValue?) -> String {
        if let text = content?.stringValue {
            return text
        }
        return (content?.arrayValue ?? [])
            .compactMap { $0["text"]?.stringValue }
            .joined(separator: "\n")
    }

    private static func turnResult(from json: JSONValue, subtype: String) -> TurnResult {
        TurnResult(
            outcome: subtype == "success" ? .success : .error(subtype: subtype),
            text: json["result"]?.stringValue,
            stopReason: json["stop_reason"]?.stringValue,
            costUSD: json["total_cost_usd"]?.numberValue,
            durationMilliseconds: json["duration_ms"]?.numberValue.map { Int($0) }
        )
    }

    private static func controlRequest(from json: JSONValue) throws(StreamDecodingError) -> StreamMessage {
        guard let requestID = json["request_id"]?.stringValue else {
            throw .missingField("request_id")
        }
        guard let request = json["request"], let subtype = request["subtype"]?.stringValue else {
            throw .missingField("request.subtype")
        }
        guard subtype == "can_use_tool" else {
            return .unsupportedControlRequest(requestID: requestID, subtype: subtype)
        }
        guard let toolName = request["tool_name"]?.stringValue else {
            throw .missingField("request.tool_name")
        }
        return .permissionRequest(PermissionRequest(
            id: requestID,
            toolName: toolName,
            input: request["input"] ?? .object([:]),
            description: request["description"]?.stringValue
        ))
    }

    private static func controlResponse(from json: JSONValue) throws(StreamDecodingError) -> StreamMessage {
        guard let response = json["response"], let requestID = response["request_id"]?.stringValue else {
            throw .missingField("response.request_id")
        }
        let error = response["subtype"]?.stringValue == "error"
            ? response["error"]?.stringValue ?? ""
            : nil
        return .controlResponse(requestID: requestID, error: error)
    }
}
