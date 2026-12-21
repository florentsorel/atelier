import Foundation

/// When a permission request shown in place of another can be answered. Answering one request
/// can bring the next one into the same spot: a second click meant for the first, or a double
/// click, would then approve a command the user never read. A request that just came into view
/// stays unanswerable for a moment, long enough to notice that the command changed.
public struct PermissionReveal: Sendable, Equatable {
    public static let delay: Duration = .milliseconds(750)

    public let shownAt: Date

    public init(shownAt: Date) {
        self.shownAt = shownAt
    }

    public func isAnswerable(at date: Date) -> Bool {
        remaining(at: date) == .zero
    }

    /// How long until the request can be answered, zero once it can.
    public func remaining(at date: Date) -> Duration {
        let elapsed = Duration.seconds(date.timeIntervalSince(shownAt))
        return elapsed >= Self.delay ? .zero : Self.delay - elapsed
    }
}
