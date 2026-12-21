/// The push-to-talk state machine: press to listen, release to recognize, then confirm or cancel
/// on screen. Voice alone never confirms a command.
public struct PushToTalkSession: Equatable, Sendable {
    public private(set) var phase: PushToTalkPhase = .idle

    public init() {}

    /// Applies an event and returns what the app must do with the microphone, if anything.
    @discardableResult
    public mutating func apply(_ event: PushToTalkEvent) -> PushToTalkEffect? {
        switch (phase, event) {
        // A held key repeats its press. Only the first one counts, and a press while the last words
        // are recognized waits for the result.
        case (.listening, .keyPressed), (.recognizing, .keyPressed):
            return nil
        // A new press drops a result the user did not confirm.
        case (_, .keyPressed):
            phase = .listening(partial: "")
            return .startCapture

        case (.listening(let partial), .keyReleased):
            phase = .recognizing(partial: partial)
            return .finishCapture

        case (.listening, .heard(let partial)):
            phase = .listening(partial: partial)
            return nil
        case (.recognizing, .heard(let partial)):
            phase = .recognizing(partial: partial)
            return nil

        case (.listening, .finished(let transcript, let routing)):
            phase = Self.result(transcript: transcript, routing: routing)
            return .cancelCapture
        case (.recognizing, .finished(let transcript, let routing)):
            phase = Self.result(transcript: transcript, routing: routing)
            return nil

        case (.listening, .failed(let failure)):
            phase = .failed(failure)
            return .cancelCapture
        case (.recognizing, .failed(let failure)):
            phase = .failed(failure)
            return nil

        case (.understood(let command, _), .confirmed):
            phase = .confirmed(command)
            return nil

        case (.listening, .cancelled), (.recognizing, .cancelled):
            phase = .idle
            return .cancelCapture
        case (.understood, .cancelled), (.notUnderstood, .cancelled), (.confirmed, .cancelled), (.failed, .cancelled):
            phase = .idle
            return nil

        default:
            return nil
        }
    }

    private static func result(transcript: String, routing: VoiceRouting) -> PushToTalkPhase {
        guard transcript.allSatisfy(\.isWhitespace) == false else {
            return .failed(.nothingHeard)
        }
        switch routing {
        case .command(let command): return .understood(command, transcript: transcript)
        case .noTaskUnderstood(let reason): return .notUnderstood(reason, transcript: transcript)
        }
    }
}
