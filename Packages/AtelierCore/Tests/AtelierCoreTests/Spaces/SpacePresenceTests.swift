import AtelierCore
import Testing

struct SpacePresenceTests {
    @Test func aVisibleWindowOnTheActiveSpaceIsInView() {
        let presence = SpacePresence(isVisible: true, isMiniaturized: false, isOnActiveSpace: true, joinsAllSpaces: false)

        #expect(presence == .activeSpace)
        #expect(presence.isInView)
    }

    @Test func aVisibleWindowElsewhereIsOnAnotherSpace() {
        let presence = SpacePresence(isVisible: true, isMiniaturized: false, isOnActiveSpace: false, joinsAllSpaces: false)

        #expect(presence == .otherSpace)
        #expect(presence.isInView == false)
    }

    @Test(arguments: [true, false])
    func aWindowOnEverySpaceIsAlwaysInView(isOnActiveSpace: Bool) {
        let presence = SpacePresence(isVisible: true, isMiniaturized: false, isOnActiveSpace: isOnActiveSpace, joinsAllSpaces: true)

        #expect(presence == .allSpaces)
        #expect(presence.isInView)
    }

    @Test(arguments: [true, false])
    func aMinimizedWindowIsMinimizedWhateverItsSpace(isOnActiveSpace: Bool) {
        let presence = SpacePresence(isVisible: false, isMiniaturized: true, isOnActiveSpace: isOnActiveSpace, joinsAllSpaces: false)

        #expect(presence == .minimized)
        #expect(presence.isInView == false)
    }

    @Test func aWindowThatIsNotVisibleIsHidden() {
        let presence = SpacePresence(isVisible: false, isMiniaturized: false, isOnActiveSpace: true, joinsAllSpaces: true)

        #expect(presence == .hidden)
    }
}
