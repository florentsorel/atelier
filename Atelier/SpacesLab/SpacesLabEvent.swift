import Foundation

/// One line of the Spaces Lab journal: what the app saw, and when.
struct SpacesLabEvent: Identifiable {
    let id = UUID()
    let date: Date
    let message: String
}
