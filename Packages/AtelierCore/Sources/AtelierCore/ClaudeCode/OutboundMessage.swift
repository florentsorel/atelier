import Foundation

/// A line the app writes to Claude Code with `--input-format stream-json`.
public enum OutboundMessage: Sendable, Equatable {
    /// A message from the user. Sent during a turn, it joins that turn.
    case userText(String)
    case initialize(requestID: String)
    case interrupt(requestID: String)
    case permissionDecision(PermissionRequest, PermissionDecision)
    case unsupportedControlRequest(requestID: String)

    public var json: JSONValue {
        switch self {
        case .userText(let text):
            .object([
                "type": "user",
                "message": .object([
                    "role": "user",
                    "content": .array([.object(["type": "text", "text": .string(text)])]),
                ]),
                "parent_tool_use_id": .null,
                "session_id": "",
            ])
        case .initialize(let requestID):
            Self.controlRequest(requestID: requestID, subtype: "initialize")
        case .interrupt(let requestID):
            Self.controlRequest(requestID: requestID, subtype: "interrupt")
        case .permissionDecision(let request, .allow):
            Self.controlSuccess(
                requestID: request.id,
                response: .object(["behavior": "allow", "updatedInput": request.input])
            )
        case .permissionDecision(let request, .deny(let reason)):
            Self.controlSuccess(
                requestID: request.id,
                response: .object(["behavior": "deny", "message": .string(reason)])
            )
        case .unsupportedControlRequest(let requestID):
            .object([
                "type": "control_response",
                "response": .object([
                    "subtype": "error",
                    "request_id": .string(requestID),
                    "error": "Atelier does not handle this request.",
                ]),
            ])
        }
    }

    /// The message as one line of JSON, newline included.
    public func encodedLine() throws(StreamEncodingError) -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var data: Data
        do {
            data = try encoder.encode(json)
        } catch {
            throw StreamEncodingError(reason: String(describing: error))
        }
        data.append(0x0A)
        return data
    }

    private static func controlRequest(requestID: String, subtype: String) -> JSONValue {
        .object([
            "type": "control_request",
            "request_id": .string(requestID),
            "request": .object(["subtype": .string(subtype)]),
        ])
    }

    private static func controlSuccess(requestID: String, response: JSONValue) -> JSONValue {
        .object([
            "type": "control_response",
            "response": .object([
                "subtype": "success",
                "request_id": .string(requestID),
                "response": response,
            ]),
        ])
    }
}
