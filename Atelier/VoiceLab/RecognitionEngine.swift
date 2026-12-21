import Foundation

/// The recognizer the Voice Lab turns speech into text with. Both run on this Mac.
enum RecognitionEngine: String, CaseIterable {
    case apple
    case parakeet

    var title: String {
        switch self {
        case .apple:
            String(localized: "Apple Speech", comment: "Voice Lab engine: Apple's SpeechAnalyzer.")
        case .parakeet:
            String(localized: "Parakeet", comment: "Voice Lab engine: NVIDIA's Parakeet model run by FluidAudio. A product name, not translated.")
        }
    }

    var detail: String {
        switch self {
        case .apple:
            String(localized: "Built into macOS. Fast, but misses English jargon inside French.", comment: "Explanation under the engine picker when Apple Speech is chosen.")
        case .parakeet:
            String(localized: "NVIDIA Parakeet Ultra, run by FluidAudio on the Neural Engine. Best on mixed French and English.", comment: "Explanation under the engine picker when Parakeet is chosen.")
        }
    }
}
