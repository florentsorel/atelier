import AVFoundation
import Foundation
import Speech

/// On-device speech recognition for one push-to-talk attempt at a time: records the microphone,
/// feeds `SpeechAnalyzer`, and reports partial text while the user speaks.
actor VoiceTranscriber {
    enum Update: Sendable {
        case partial(String)
        case level(Float)
    }

    nonisolated let updates: AsyncStream<Update>
    private let updatesContinuation: AsyncStream<Update>.Continuation

    private var analyzer: SpeechAnalyzer?
    private var capture: MicrophoneCapture?
    private var results: Task<String, any Error>?
    private var levels: Task<Void, Never>?
    /// Counts the attempts, so that a finishing attempt does not clear the state of the next one.
    private var attempt = 0

    init() {
        (updates, updatesContinuation) = AsyncStream.makeStream(of: Update.self, bufferingPolicy: .bufferingNewest(64))
    }

    /// Loads the model for the language and starts recording. Returns once audio flows.
    func start(locale: Locale, contextualStrings: [String], fastResults: Bool, device: AudioInputDevice?, savingTo fileURL: URL? = nil) async throws(VoiceCaptureError) {
        await cancel()
        attempt += 1
        let tag = locale.identifier(.bcp47)
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else {
            throw .languageUnsupported(languageTag: tag)
        }
        guard await SpeechModelCatalog.isInstalled(supported) else {
            throw .modelNotInstalled(languageTag: supported.identifier(.bcp47))
        }

        var reporting: Set<SpeechTranscriber.ReportingOption> = [.volatileResults]
        if fastResults {
            reporting.insert(.fastResults)
        }
        let transcriber = SpeechTranscriber(locale: supported, transcriptionOptions: [], reportingOptions: reporting, attributeOptions: [])
        let analyzer = SpeechAnalyzer(modules: [transcriber], options: .init(priority: .userInitiated, modelRetention: .processLifetime))
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            throw .modelNotInstalled(languageTag: supported.identifier(.bcp47))
        }
        do {
            try await analyzer.prepareToAnalyze(in: format)
            if contextualStrings.isEmpty == false {
                let context = AnalysisContext()
                context.contextualStrings[.general] = contextualStrings
                try await analyzer.setContext(context)
            }
        } catch {
            throw .recognizerFailed(reason: error.localizedDescription)
        }

        let capture = MicrophoneCapture()
        let (inputs, levels) = try capture.start(from: device, convertingTo: format, savingTo: fileURL) { AnalyzerInput(buffer: $0) }
        self.capture = capture
        self.analyzer = analyzer

        let updates = updatesContinuation
        self.levels = Task {
            for await level in levels {
                updates.yield(.level(level))
            }
            updates.yield(.level(0))
        }
        results = Task {
            var finalized = ""
            for try await result in transcriber.results {
                let text = String(result.text.characters)
                if result.isFinal {
                    finalized += text
                    updates.yield(.partial(finalized))
                } else {
                    updates.yield(.partial(finalized + text))
                }
            }
            return finalized
        }

        do {
            try await analyzer.start(inputSequence: inputs)
        } catch {
            await cancel()
            throw .recognizerFailed(reason: error.localizedDescription)
        }
    }

    /// Stops recording and waits for the recognizer to finalize the words already heard.
    func finish() async throws(VoiceCaptureError) -> String {
        guard let analyzer, let results else { return "" }
        let current = attempt
        capture?.stop()
        capture = nil
        defer {
            if attempt == current {
                reset()
            }
        }
        do {
            try await analyzer.finalizeAndFinishThroughEndOfInput()
            return try await results.value.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            throw .recognizerFailed(reason: error.localizedDescription)
        }
    }

    /// Stops recording and drops what was heard.
    func cancel() async {
        capture?.stop()
        results?.cancel()
        if let analyzer {
            await analyzer.cancelAndFinishNow()
        }
        reset()
    }

    private func reset() {
        capture = nil
        analyzer = nil
        results = nil
        levels = nil
    }
}
