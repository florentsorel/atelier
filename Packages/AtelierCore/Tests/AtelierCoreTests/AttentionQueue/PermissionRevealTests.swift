import AtelierCore
import Foundation
import Testing

struct PermissionRevealTests {
    private let shownAt = Date(timeIntervalSinceReferenceDate: 1_000)

    @Test func aRequestThatJustAppearedCannotBeAnswered() {
        let reveal = PermissionReveal(shownAt: shownAt)

        #expect(reveal.isAnswerable(at: shownAt) == false)
        #expect(reveal.isAnswerable(at: shownAt.addingTimeInterval(0.2)) == false)
        #expect(reveal.isAnswerable(at: shownAt.addingTimeInterval(0.74)) == false)
    }

    @Test func aRequestCanBeAnsweredOnceTheDelayHasPassed() {
        let reveal = PermissionReveal(shownAt: shownAt)

        #expect(reveal.isAnswerable(at: shownAt.addingTimeInterval(0.75)))
        #expect(reveal.isAnswerable(at: shownAt.addingTimeInterval(60)))
    }

    @Test func remainingTimeCountsDownToZero() {
        let reveal = PermissionReveal(shownAt: shownAt)

        #expect(reveal.remaining(at: shownAt) == PermissionReveal.delay)
        #expect(reveal.remaining(at: shownAt.addingTimeInterval(0.5)) == .milliseconds(250))
        #expect(reveal.remaining(at: shownAt.addingTimeInterval(2)) == .zero)
    }

    @Test func aClockSetBackDoesNotShortenTheDelay() {
        let reveal = PermissionReveal(shownAt: shownAt)

        #expect(reveal.remaining(at: shownAt.addingTimeInterval(-5)) > PermissionReveal.delay)
        #expect(reveal.isAnswerable(at: shownAt.addingTimeInterval(-5)) == false)
    }
}
