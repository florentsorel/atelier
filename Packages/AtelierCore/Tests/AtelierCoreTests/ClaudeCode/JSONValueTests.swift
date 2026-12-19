@testable import AtelierCore
import Foundation
import Testing

struct JSONValueTests {
    @Test func roundTripsEveryKindOfValue() throws {
        let value = JSONValue.object([
            "null": .null,
            "flag": .bool(true),
            "count": .number(3),
            "ratio": .number(0.5),
            "name": "Atelier",
            "list": .array([.bool(false), .string("x")]),
        ])

        let data = try JSONEncoder().encode(value)
        let decoded = try JSONDecoder().decode(JSONValue.self, from: data)

        #expect(decoded == value)
    }

    @Test func keepsBooleansApartFromNumbers() throws {
        let decoded = try JSONDecoder().decode(JSONValue.self, from: Data(#"[true, 1, 0]"#.utf8))

        #expect(decoded == .array([.bool(true), .number(1), .number(0)]))
    }

    @Test func wholeNumbersAreWrittenWithoutAFraction() throws {
        let data = try JSONEncoder().encode(JSONValue.object(["timeout": .number(5000)]))

        #expect(String(decoding: data, as: UTF8.self) == #"{"timeout":5000}"#)
    }

    @Test func accessorsReturnNilForOtherKinds() {
        let value: JSONValue = "text"

        #expect(value["key"] == nil)
        #expect(value.boolValue == nil)
        #expect(value.stringValue == "text")
    }
}
