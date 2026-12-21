/// A language the voice command parser understands, with the words that introduce a task.
public enum VoiceCommandLanguage: String, Sendable, CaseIterable {
    case english = "en"
    case french = "fr"

    /// The language of a BCP 47 identifier such as "fr-FR", if the parser knows it.
    public init?(languageTag: String) {
        let code = languageTag.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map { $0.lowercased() }
        guard let code, let language = Self(rawValue: code) else { return nil }
        self = language
    }

    /// Words that put a task name right after them: "on toto, …", "sur toto, …". Written without
    /// accents and in lowercase, like the transcript once it is normalized.
    var taskIntroducers: Set<String> {
        switch self {
        case .english: ["on", "for", "in"]
        case .french: ["sur", "pour", "dans", "a"]
        }
    }

    /// The introducer people use most, to show the recognizer how a command starts.
    var usualTaskIntroducer: String {
        switch self {
        case .english: "on"
        case .french: "sur"
        }
    }

    /// Words people say before the command without meaning anything by them.
    var fillers: Set<String> {
        switch self {
        case .english: ["ok", "okay", "so", "um", "uh", "hey"]
        case .french: ["ok", "okay", "alors", "euh", "bon", "hey"]
        }
    }
}
