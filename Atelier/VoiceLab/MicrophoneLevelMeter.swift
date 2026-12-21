import SwiftUI

/// Bars for the latest microphone levels, so that the user sees the app hears them.
struct MicrophoneLevelMeter: View {
    let levels: [Float]

    var body: some View {
        HStack(alignment: .center, spacing: 3) {
            ForEach(levels.indices, id: \.self) { index in
                Capsule()
                    .fill(.primary)
                    .frame(width: 3, height: 4 + CGFloat(levels[index]) * 20)
            }
        }
        .frame(height: 24)
        .accessibilityElement()
        .accessibilityLabel(Text("Microphone level", comment: "Accessibility label of the voice panel's level meter."))
        .accessibilityValue(Text((levels.last ?? 0), format: .percent.precision(.fractionLength(0))))
    }
}

#Preview {
    MicrophoneLevelMeter(levels: (0..<24).map { _ in Float.random(in: 0...1) })
        .padding()
}
