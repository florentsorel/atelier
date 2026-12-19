@testable import AtelierCore
import Foundation
import Testing

struct LineBufferTests {
    @Test func returnsEveryCompleteLine() {
        var buffer = LineBuffer()

        let lines = buffer.append(Data("first\nsecond\n".utf8))

        #expect(lines == ["first", "second"])
        #expect(buffer.finish() == nil)
    }

    @Test func keepsAPartialLineUntilItEnds() {
        var buffer = LineBuffer()

        let before = buffer.append(Data(#"{"type":"res"#.utf8))
        let after = buffer.append(Data("ult\"}\n".utf8))

        #expect(before.isEmpty)
        #expect(after == [#"{"type":"result"}"#])
    }

    @Test func keepsAMultibyteCharacterSplitAcrossChunks() {
        var buffer = LineBuffer()
        let bytes = Array("Tâche\n".utf8)
        let split = bytes.firstIndex(of: 0xC3).map { $0 + 1 } ?? 0

        _ = buffer.append(Data(bytes[..<split]))
        let lines = buffer.append(Data(bytes[split...]))

        #expect(lines == ["Tâche"])
    }

    @Test(arguments: [("a\r\nb\r\n", ["a", "b"]), ("\n\n", ["", ""])])
    func handlesCarriageReturnsAndEmptyLines(input: String, expected: [String]) {
        var buffer = LineBuffer()

        #expect(buffer.append(Data(input.utf8)) == expected)
    }

    @Test func finishReturnsTheLastLineWithoutLineFeed() {
        var buffer = LineBuffer()
        _ = buffer.append(Data("done\nlast".utf8))

        #expect(buffer.finish() == "last")
        #expect(buffer.finish() == nil)
    }
}
