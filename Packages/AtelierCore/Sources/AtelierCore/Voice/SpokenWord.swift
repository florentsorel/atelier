import Foundation

/// A word of a transcript: its text folded for comparison, and where it sits in the transcript.
struct SpokenWord: Equatable {
    let folded: String
    let range: Range<String.Index>

    /// Splits a transcript into words of letters and digits. Punctuation, spaces, hyphens and
    /// apostrophes separate words.
    static func words(in text: String) -> [SpokenWord] {
        var words: [SpokenWord] = []
        var start: String.Index?
        var index = text.startIndex
        while index < text.endIndex {
            let isWordCharacter = text[index].isLetter || text[index].isNumber
            if isWordCharacter, start == nil {
                start = index
            } else if isWordCharacter == false, let wordStart = start {
                words.append(SpokenWord(text: text, range: wordStart..<index))
                start = nil
            }
            index = text.index(after: index)
        }
        if let wordStart = start {
            words.append(SpokenWord(text: text, range: wordStart..<text.endIndex))
        }
        return words
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    private init(text: String, range: Range<String.Index>) {
        self.folded = Self.fold(String(text[range]))
        self.range = range
    }
}
