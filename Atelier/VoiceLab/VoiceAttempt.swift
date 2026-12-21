import AtelierCore
import Foundation

/// One push-to-talk attempt, measured.
struct VoiceAttempt: Identifiable {
    let id = UUID()
    let date: Date
    let engine: RecognitionEngine
    let language: VoiceCommandLanguage
    let usesFastResults: Bool
    let transcript: String
    let routing: VoiceRouting
    /// From the key press to the microphone recording, model loading included.
    let pressToRecording: Duration?
    /// From the key release to the final text.
    let releaseToFinalText: Duration
}
