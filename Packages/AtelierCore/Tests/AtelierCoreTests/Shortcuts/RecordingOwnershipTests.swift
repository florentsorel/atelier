import AtelierCore
import Testing

struct RecordingOwnershipTests {
    @Test func aNewRecorderTakesOverAndNamesTheOneToStop() {
        var ownership = RecordingOwnership<Int>()
        let first = ownership.begin(1)
        let second = ownership.begin(2)
        #expect(first == nil)
        #expect(second == 1)
        #expect(ownership.owner == 2)
    }

    @Test func onlyTheRecorderThatHoldsTheRecordingCanEndIt() {
        var ownership = RecordingOwnership<Int>()
        _ = ownership.begin(1)
        _ = ownership.begin(2)
        let endedByTheOlder = ownership.end(1)
        #expect(endedByTheOlder == false)
        #expect(ownership.isRecording)
        let endedByTheOwner = ownership.end(2)
        #expect(endedByTheOwner)
        #expect(ownership.isRecording == false)
    }

    @Test func beginningAgainIsNoTakeOver() {
        var ownership = RecordingOwnership<Int>()
        _ = ownership.begin(1)
        let again = ownership.begin(1)
        #expect(again == nil)
    }
}
