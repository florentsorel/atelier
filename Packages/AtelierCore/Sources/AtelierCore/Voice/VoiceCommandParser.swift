import Foundation

/// Turns a transcript such as "sur toto, relance les tests" into the task it names and the
/// instruction for it. It only reads text: sending the instruction is left to the caller, after
/// the user confirms it on screen.
public struct VoiceCommandParser: Sendable {
    public let taskNames: [String]
    public let language: VoiceCommandLanguage

    public init(taskNames: [String], language: VoiceCommandLanguage) {
        self.taskNames = taskNames
        self.language = language
    }

    /// Phrases for the speech recognizer's custom vocabulary: each task name, alone and after the
    /// usual introducer ("sur toto"), so that a short or invented name is heard as a name.
    public var recognitionHints: [String] {
        taskNames.flatMap { [$0, "\(language.usualTaskIntroducer) \($0)"] }
    }

    public func route(_ transcript: String) -> VoiceRouting {
        let words = SpokenWord.words(in: transcript)
        guard let introducer = words.firstIndex(where: { language.fillers.contains($0.folded) == false }),
              language.taskIntroducers.contains(words[introducer].folded),
              introducer + 1 < words.count
        else {
            return .noTaskUnderstood(.noTaskMentioned)
        }
        let spoken = Array(words[(introducer + 1)...])
        let heard = String(transcript[spoken[0].range])

        let matches = taskNames.compactMap { bestMatch(for: $0, in: spoken, of: transcript) }
        guard let best = matches.min(by: { $0.ranks(before: $1) }) else {
            return .noTaskUnderstood(.unknownTask(heard: heard))
        }
        // Only an exact name settles between several close tasks, and only when no other name
        // reaches further into the sentence. Otherwise "atelié cor" could be "atelier" heard with
        // one error or "atelier-core" heard with two, and "atelier corps" could be the exact
        // "atelier" followed by a word or "atelier-core" misheard: picking one is a guess.
        let rivals = best.distance == 0
            ? matches.filter { $0.distance == 0 ? $0.wordCount == best.wordCount : $0.wordCount > best.wordCount }
            : matches
        if rivals.count > 1 {
            let candidates = rivals.sorted { $0.ranks(before: $1) }.map(\.taskName)
            return .noTaskUnderstood(.ambiguousTask(heard: heard, candidates: candidates))
        }

        let instruction = Self.instruction(in: transcript, after: spoken[best.wordCount - 1].range.upperBound)
        guard instruction.isEmpty == false else {
            return .noTaskUnderstood(.noInstruction(taskName: best.taskName))
        }
        return .command(VoiceCommand(taskName: best.taskName, instruction: instruction))
    }

    // MARK: Matching

    private struct Match {
        let taskName: String
        let distance: Int
        let wordCount: Int

        /// A closer match wins. At the same distance, the match that uses more words wins, so that
        /// "atelier core" picks the task "atelier-core" over the task "atelier".
        func ranks(before other: Match) -> Bool {
            (distance, -wordCount) < (other.distance, -other.wordCount)
        }
    }

    /// Compares the task name with the first one, two, three… spoken words joined together, which
    /// also catches a name heard as two words ("to to") or spelled out ("billing a p i"). A name
    /// never runs over sentence punctuation: in "on atelier, core tests fail" the task is "atelier".
    private func bestMatch(for taskName: String, in spoken: [SpokenWord], of transcript: String) -> Match? {
        let nameWords = SpokenWord.words(in: taskName).map(\.folded)
        let key = nameWords.joined()
        guard key.isEmpty == false else { return nil }
        let tolerance = Self.tolerance(forNameOfLength: key.count)
        var best: Match?
        var joined = ""
        for count in 1...min(spoken.count, nameWords.count + Self.extraWords) {
            if count > 1, Self.isSentenceBreak(in: transcript, between: spoken[count - 2], and: spoken[count - 1]) {
                break
            }
            joined += spoken[count - 1].folded
            let distance = EditDistance.between(joined, key)
            guard distance <= tolerance else { continue }
            let match = Match(taskName: taskName, distance: distance, wordCount: count)
            if best.map({ match.ranks(before: $0) }) ?? true {
                best = match
            }
        }
        return best
    }

    private static let sentencePunctuation = CharacterSet(charactersIn: ",.;:?!…")

    private static func isSentenceBreak(in transcript: String, between previous: SpokenWord, and next: SpokenWord) -> Bool {
        transcript[previous.range.upperBound..<next.range.lowerBound].unicodeScalars.contains { sentencePunctuation.contains($0) }
    }

    /// How many more spoken words than the name has words can make up the name.
    private static let extraWords = 3

    /// How many recognition errors a name of this length tolerates. Short names tolerate none:
    /// one wrong letter in a three-letter name is already another name.
    static func tolerance(forNameOfLength length: Int) -> Int {
        switch length {
        case ..<4: 0
        case 4..<8: 1
        default: 2
        }
    }

    // MARK: Instruction

    private static let leadingSeparators = CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ",:;.-–—"))

    private static func instruction(in transcript: String, after index: String.Index) -> String {
        var rest = Substring(transcript[index...])
        while let first = rest.unicodeScalars.first, leadingSeparators.contains(first) {
            rest = rest.dropFirst()
        }
        var instruction = rest.trimmingCharacters(in: .whitespacesAndNewlines)
        if instruction.hasSuffix("."), instruction.hasSuffix("...") == false {
            instruction.removeLast()
        }
        return instruction
    }
}
