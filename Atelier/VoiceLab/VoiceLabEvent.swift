import Foundation

/// One line of the Voice Lab journal: what the app saw, and when.
struct VoiceLabEvent: Identifiable {
    let id = UUID()
    let date: Date
    let message: String
}
