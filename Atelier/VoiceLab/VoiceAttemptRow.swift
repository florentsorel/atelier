import AtelierCore
import SwiftUI

/// One measured attempt: what was heard, what was understood, and how long it took.
struct VoiceAttemptRow: View {
    let attempt: VoiceAttempt

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("“\(attempt.transcript)”", comment: "Voice Lab: a transcript, in quotation marks.")
                .textSelection(.enabled)
            Text(attempt.routing.summary)
                .foregroundStyle(.secondary)
            Text(timings)
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var timings: String {
        let release = attempt.releaseToFinalText.formatted(.units(allowed: [.milliseconds]))
        let press = attempt.pressToRecording?.formatted(.units(allowed: [.milliseconds])) ?? "?"
        switch attempt.engine {
        case .apple:
            let fast = attempt.usesFastResults
                ? String(localized: "fast results", comment: "Voice Lab: the attempt used fast results.")
                : String(localized: "standard results", comment: "Voice Lab: the attempt did not use fast results.")
            return String(
                localized: "\(attempt.language.title), \(fast). Press to recording: \(press). Release to text: \(release).",
                comment: "Voice Lab: timings of an attempt. Arguments: language, results mode, two durations."
            )
        case .parakeet:
            return String(
                localized: "Parakeet, \(attempt.language.title). Press to recording: \(press). Release to text: \(release).",
                comment: "Voice Lab: timings of an attempt made with Parakeet. Arguments: language, two durations."
            )
        }
    }
}
