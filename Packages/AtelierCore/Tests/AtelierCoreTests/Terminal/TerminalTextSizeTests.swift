import AtelierCore
import Testing

struct TerminalTextSizeTests {
    @Test func theStandardSizeIsTheDesignSystemCodeStyle() {
        #expect(TerminalTextSize.standard.points == 12)
    }

    @Test func biggerAndSmallerMoveOnePoint() {
        #expect(TerminalTextSize.standard.bigger.points == 13)
        #expect(TerminalTextSize.standard.smaller.points == 11)
        #expect(TerminalTextSize(points: 12.5).bigger.points == 13)
        #expect(TerminalTextSize(points: 12.5).smaller.points == 12)
    }

    @Test func theSizeStaysInItsRange() {
        let largest = TerminalTextSize(points: 36)
        let smallest = TerminalTextSize(points: 9)

        #expect(largest.bigger == largest)
        #expect(largest.canGrow == false)
        #expect(smallest.smaller == smallest)
        #expect(smallest.canShrink == false)
        #expect(TerminalTextSize(points: 200).points == 36)
        #expect(TerminalTextSize(points: 0).points == 9)
        #expect(TerminalTextSize(points: .nan) == .standard)
    }
}
