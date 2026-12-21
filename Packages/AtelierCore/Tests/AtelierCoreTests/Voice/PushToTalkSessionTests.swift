import AtelierCore
import Testing

struct PushToTalkSessionTests {
    private let command = VoiceCommand(taskName: "toto", instruction: "relance les tests")
    private let transcript = "Sur toto, relance les tests."

    private func session(after events: [PushToTalkEvent]) -> PushToTalkSession {
        var session = PushToTalkSession()
        for event in events {
            session.apply(event)
        }
        return session
    }

    @Test func pressStartsListening() {
        var session = PushToTalkSession()

        #expect(session.apply(.keyPressed) == .startCapture)
        #expect(session.phase == .listening(partial: ""))
        #expect(session.phase.isCapturing)
    }

    @Test func repeatedPressesWhileHeldAreIgnored() {
        var session = session(after: [.keyPressed, .heard(partial: "Sur toto")])

        #expect(session.apply(.keyPressed) == nil)
        #expect(session.phase == .listening(partial: "Sur toto"))
    }

    @Test func releaseFinishesTheCaptureAndKeepsThePartialText() {
        var session = session(after: [.keyPressed, .heard(partial: "Sur toto")])

        #expect(session.apply(.keyReleased) == .finishCapture)
        #expect(session.phase == .recognizing(partial: "Sur toto"))
    }

    @Test func anUnderstoodCommandWaitsForConfirmation() {
        let session = session(after: [.keyPressed, .keyReleased, .finished(transcript: transcript, routing: .command(command))])

        #expect(session.phase == .understood(command, transcript: transcript))
        #expect(session.phase.isCapturing == false)
    }

    @Test func confirmationComesFromTheScreen() {
        var session = session(after: [.keyPressed, .keyReleased, .finished(transcript: transcript, routing: .command(command))])

        session.apply(.confirmed)

        #expect(session.phase == .confirmed(command))
    }

    @Test func confirmingWithoutAnUnderstoodCommandDoesNothing() {
        var session = session(after: [.keyPressed, .keyReleased, .finished(
            transcript: "relance les tests",
            routing: .noTaskUnderstood(.noTaskMentioned)
        )])

        session.apply(.confirmed)

        #expect(session.phase == .notUnderstood(.noTaskMentioned, transcript: "relance les tests"))
    }

    @Test func anEmptyTranscriptMeansNothingWasHeard() {
        let session = session(after: [.keyPressed, .keyReleased, .finished(transcript: " ", routing: .noTaskUnderstood(.noTaskMentioned))])

        #expect(session.phase == .failed(.nothingHeard))
    }

    @Test func aFailureWhileListeningStopsTheMicrophone() {
        var session = session(after: [.keyPressed])

        #expect(session.apply(.failed(.microphoneDenied)) == .cancelCapture)
        #expect(session.phase == .failed(.microphoneDenied))
    }

    @Test func cancellingWhileListeningDropsTheAudio() {
        var session = session(after: [.keyPressed])

        #expect(session.apply(.cancelled) == .cancelCapture)
        #expect(session.phase == .idle)
    }

    @Test func cancellingAResultClosesIt() {
        var session = session(after: [.keyPressed, .keyReleased, .finished(transcript: transcript, routing: .command(command))])

        #expect(session.apply(.cancelled) == nil)
        #expect(session.phase == .idle)
    }

    @Test func aNewPressReplacesAnUnconfirmedCommand() {
        var session = session(after: [.keyPressed, .keyReleased, .finished(transcript: transcript, routing: .command(command))])

        #expect(session.apply(.keyPressed) == .startCapture)
        #expect(session.phase == .listening(partial: ""))
    }

    @Test func aPressWhileRecognizingWaitsForTheResult() {
        var session = session(after: [.keyPressed, .keyReleased])

        #expect(session.apply(.keyPressed) == nil)
        #expect(session.phase == .recognizing(partial: ""))
    }

    @Test func aReleaseWithoutPressIsIgnored() {
        var session = PushToTalkSession()

        #expect(session.apply(.keyReleased) == nil)
        #expect(session.phase == .idle)
    }

    @Test func resultsAfterCancelAreIgnored() {
        var session = session(after: [.keyPressed, .cancelled])

        session.apply(.finished(transcript: transcript, routing: .command(command)))
        session.apply(.heard(partial: "Sur"))

        #expect(session.phase == .idle)
    }
}
