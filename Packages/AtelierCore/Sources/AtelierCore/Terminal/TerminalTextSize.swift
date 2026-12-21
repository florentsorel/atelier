/// The size of a terminal's text, in points, which Bigger and Smaller change one step at a time.
public struct TerminalTextSize: Sendable, Equatable, Comparable {
    public let points: Double

    /// The design system's `code` style: 12 points.
    public static let standard = TerminalTextSize(points: 12)
    public static let range: ClosedRange<Double> = 9...36

    /// A size out of `range`, such as one saved by hand, is brought into it.
    public init(points: Double) {
        self.points = points.isFinite ? min(max(points, Self.range.lowerBound), Self.range.upperBound) : Self.standard.points
    }

    public var bigger: TerminalTextSize { TerminalTextSize(points: points.rounded(.down) + 1) }
    public var smaller: TerminalTextSize { TerminalTextSize(points: points.rounded(.up) - 1) }
    public var canGrow: Bool { points < Self.range.upperBound }
    public var canShrink: Bool { points > Self.range.lowerBound }

    public static func < (lhs: TerminalTextSize, rhs: TerminalTextSize) -> Bool {
        lhs.points < rhs.points
    }
}
