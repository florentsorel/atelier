import AtelierCore
import Testing

struct VoiceCommandParserTests {
    private let tasks = ["toto", "atelier", "atelier-core", "billing-api", "docs"]

    private func route(_ transcript: String, _ language: VoiceCommandLanguage) -> VoiceRouting {
        VoiceCommandParser(taskNames: tasks, language: language).route(transcript)
    }

    private func command(_ task: String, _ instruction: String) -> VoiceRouting {
        .command(VoiceCommand(taskName: task, instruction: instruction))
    }

    // MARK: French

    @Test func frenchCommandWithComma() {
        #expect(route("sur toto, relance les tests", .french) == command("toto", "relance les tests"))
    }

    @Test(arguments: [
        "Sur toto, relance les tests.",
        "sur toto relance les tests",
        "Sur Toto : relance les tests",
        "Euh, sur toto, relance les tests.",
    ])
    func frenchCommandAsTheRecognizerWritesIt(transcript: String) {
        #expect(route(transcript, .french) == command("toto", "relance les tests"))
    }

    @Test(arguments: ["pour", "dans", "à", "Pour"])
    func frenchIntroducers(introducer: String) {
        #expect(route("\(introducer) docs, mets à jour le README", .french) == command("docs", "mets à jour le README"))
    }

    @Test func frenchInstructionKeepsItsAccentsAndApostrophes() {
        #expect(route("Sur atelier, vérifie l’état de la PR.", .french) == command("atelier", "vérifie l’état de la PR"))
    }

    // MARK: English

    @Test func englishCommandWithComma() {
        #expect(route("on toto, rerun the tests", .english) == command("toto", "rerun the tests"))
    }

    @Test(arguments: [
        "On Toto, rerun the tests.",
        "on toto rerun the tests",
        "OK, on toto, rerun the tests",
        "for toto: rerun the tests",
    ])
    func englishCommandAsTheRecognizerWritesIt(transcript: String) {
        #expect(route(transcript, .english) == command("toto", "rerun the tests"))
    }

    @Test func englishIntroducersAreNotFrench() {
        #expect(route("on toto, rerun the tests", .french) == .noTaskUnderstood(.noTaskMentioned))
    }

    // MARK: Recognition errors

    @Test(arguments: ["totto", "toti", "to to", "tot"])
    func aNameHeardSlightlyWrongStillMatches(heard: String) {
        #expect(route("sur \(heard), relance les tests", .french) == command("toto", "relance les tests"))
    }

    @Test func aLongNameToleratesTwoErrors() {
        let parser = VoiceCommandParser(taskNames: ["atelier-core", "toto"], language: .french)

        #expect(parser.route("sur atelieur cor, lance le build") == command("atelier-core", "lance le build"))
    }

    @Test func twoInexactMatchesAreAmbiguous() {
        #expect(route("sur atelieur cor, lance le build", .french) == .noTaskUnderstood(.ambiguousTask(heard: "atelieur", candidates: ["atelier", "atelier-core"])))
    }

    @Test func twoTasksWithTheSameSpokenNameAreAmbiguous() {
        let parser = VoiceCommandParser(taskNames: ["billing-api", "billing api"], language: .english)

        #expect(parser.route("on billing api, add a test") == .noTaskUnderstood(.ambiguousTask(heard: "billing", candidates: ["billing-api", "billing api"])))
    }

    @Test(arguments: ["billing API", "Billing-API", "billing a p i", "billing api"])
    func aNameWithAHyphenMatchesSeparateWords(heard: String) {
        #expect(route("on \(heard), add a test", .english) == command("billing-api", "add a test"))
    }

    @Test func theLongerNameWinsWhenBothMatchExactly() {
        #expect(route("sur atelier core, relance les tests", .french) == command("atelier-core", "relance les tests"))
        #expect(route("sur atelier, relance les tests", .french) == command("atelier", "relance les tests"))
    }

    @Test func aShortNameToleratesNoError() {
        let parser = VoiceCommandParser(taskNames: ["api"], language: .english)

        #expect(parser.route("on app, rerun the tests") == .noTaskUnderstood(.unknownTask(heard: "app")))
    }

    // MARK: No task understood

    @Test func anUnknownTaskIsNotGuessed() {
        #expect(route("sur tata, relance les tests", .french) == .noTaskUnderstood(.unknownTask(heard: "tata")))
    }

    @Test func twoTasksEquallyCloseAreAmbiguous() {
        let parser = VoiceCommandParser(taskNames: ["toto", "tutu"], language: .french)

        #expect(parser.route("sur tuto, relance les tests") == .noTaskUnderstood(.ambiguousTask(heard: "tuto", candidates: ["toto", "tutu"])))
    }

    @Test func theCloserTaskWinsOverAFartherOne() {
        let parser = VoiceCommandParser(taskNames: ["toto", "tutu"], language: .french)

        #expect(parser.route("sur toto, relance les tests") == command("toto", "relance les tests"))
    }

    @Test(arguments: ["relance les tests", "", "   ", "sur", "toto, relance les tests"])
    func aTranscriptWithoutIntroducerNamesNoTask(transcript: String) {
        #expect(route(transcript, .french) == .noTaskUnderstood(.noTaskMentioned))
    }

    @Test(arguments: ["sur toto", "Sur toto.", "sur toto, "])
    func aTaskWithoutInstructionIsNotACommand(transcript: String) {
        #expect(route(transcript, .french) == .noTaskUnderstood(.noInstruction(taskName: "toto")))
    }

    @Test func noKnownTaskMeansNoCommand() {
        let parser = VoiceCommandParser(taskNames: [], language: .french)

        #expect(parser.route("sur toto, relance les tests") == .noTaskUnderstood(.unknownTask(heard: "toto")))
    }

    // MARK: Language

    @Test(arguments: [("fr-FR", VoiceCommandLanguage.french), ("fr_CA", .french), ("en-US", .english), ("EN", .english)])
    func languageFromATag(tag: String, language: VoiceCommandLanguage) {
        #expect(VoiceCommandLanguage(languageTag: tag) == language)
    }

    @Test func unknownLanguageTag() {
        #expect(VoiceCommandLanguage(languageTag: "de-DE") == nil)
    }

    @Test func recognitionHintsPutEachTaskAfterTheUsualIntroducer() {
        #expect(VoiceCommandParser(taskNames: ["toto", "billing-api"], language: .french).recognitionHints == ["toto", "sur toto", "billing-api", "sur billing-api"])
        #expect(VoiceCommandParser(taskNames: ["toto"], language: .english).recognitionHints == ["toto", "on toto"])
    }

    @Test func exactShortNameDoesNotWinOverALongerMisheardName() {
        let parser = VoiceCommandParser(taskNames: ["atelier", "atelier-core"], language: .french)
        #expect(parser.route("Sur atelier corps, relance les tests.") == .noTaskUnderstood(.ambiguousTask(heard: "atelier", candidates: ["atelier", "atelier-core"])))
        #expect(parser.route("Sur atelier, relance les tests.") == .command(VoiceCommand(taskName: "atelier", instruction: "relance les tests")))
    }

    @Test(arguments: [
        ("on atelier, core tests fail", "atelier", "core tests fail"),
        ("sur atelier, core data plante", "atelier", "core data plante"),
        ("on atelier core, rerun the tests", "atelier-core", "rerun the tests"),
    ])
    func taskNameStopsAtSentencePunctuation(transcript: String, task: String, instruction: String) {
        let language: VoiceCommandLanguage = transcript.hasPrefix("sur") ? .french : .english
        #expect(route(transcript, language) == command(task, instruction))
    }

    @Test func longerNameIsNotJoinedAcrossAComma() {
        let english = VoiceCommandParser(taskNames: ["docs", "docs-site", "front", "frontend"], language: .english)
        #expect(english.route("on docs, site is down") == .command(VoiceCommand(taskName: "docs", instruction: "site is down")))
        #expect(english.route("on front, end the build") == .command(VoiceCommand(taskName: "front", instruction: "end the build")))
        #expect(english.route("on docs site, it is down") == .command(VoiceCommand(taskName: "docs-site", instruction: "it is down")))
    }
}
