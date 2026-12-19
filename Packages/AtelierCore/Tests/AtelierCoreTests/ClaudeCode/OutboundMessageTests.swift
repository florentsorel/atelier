@testable import AtelierCore
import Foundation
import Testing

struct OutboundMessageTests {
    private let request = PermissionRequest(
        id: "req-1",
        toolName: "Bash",
        input: .object(["command": "echo hello", "timeout": .number(5000)])
    )

    @Test func userTextIsAUserMessageWithOneTextBlock() throws {
        let json = try decodedLine(.userText("Run the tests"))

        #expect(json == .object([
            "type": "user",
            "message": .object([
                "role": "user",
                "content": .array([.object(["type": "text", "text": "Run the tests"])]),
            ]),
            "parent_tool_use_id": .null,
            "session_id": "",
        ]))
    }

    @Test func multilineTextStaysOnOneLine() throws {
        let data = try OutboundMessage.userText("first\nsecond").encodedLine()

        let newlines = data.filter { $0 == 0x0A }
        #expect(newlines.count == 1)
        #expect(data.last == 0x0A)
    }

    @Test func allowSendsTheRequestInputBackUnchanged() throws {
        let json = try decodedLine(.permissionDecision(request, .allow))

        #expect(json == .object([
            "type": "control_response",
            "response": .object([
                "subtype": "success",
                "request_id": "req-1",
                "response": .object(["behavior": "allow", "updatedInput": request.input]),
            ]),
        ]))
    }

    @Test func denyCarriesTheReason() throws {
        let json = try decodedLine(.permissionDecision(request, .deny(reason: "Not now.")))

        #expect(json["response"]?["response"] == .object(["behavior": "deny", "message": "Not now."]))
        #expect(json["response"]?["request_id"] == "req-1")
    }

    @Test(arguments: [
        (OutboundMessage.initialize(requestID: "c-1"), "initialize"),
        (.interrupt(requestID: "c-1"), "interrupt"),
    ])
    func controlRequestsCarryTheirSubtype(message: OutboundMessage, subtype: String) throws {
        let json = try decodedLine(message)

        #expect(json == .object([
            "type": "control_request",
            "request_id": "c-1",
            "request": .object(["subtype": .string(subtype)]),
        ]))
    }

    @Test func unsupportedControlRequestIsAnsweredWithAnError() throws {
        let json = try decodedLine(.unsupportedControlRequest(requestID: "c-2"))

        #expect(json["type"] == "control_response")
        #expect(json["response"]?["subtype"] == "error")
        #expect(json["response"]?["request_id"] == "c-2")
    }

    private func decodedLine(_ message: OutboundMessage) throws -> JSONValue {
        try JSONDecoder().decode(JSONValue.self, from: message.encodedLine())
    }
}
