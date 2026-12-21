import Foundation

/// How long a task has been in its state, written plainly: "6 min", never a time of day.
struct ElapsedTime {
    let from: Date
    let to: Date

    var text: String {
        let seconds = to.timeIntervalSince(from)
        guard seconds >= 60 else {
            return String(localized: "< 1 min", comment: "Time in a state, shorter than a minute.")
        }
        return Duration.seconds(seconds).formatted(.units(
            allowed: [.days, .hours, .minutes],
            width: .abbreviated,
            maximumUnitCount: 1
        ))
    }
}
