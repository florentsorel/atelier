import AVFoundation
import AtelierCore
import FluidAudio
import Foundation
import os

/// On-device recognition with NVIDIA's Parakeet (the Ultra post-training of TDT 0.6B v3), run by
/// FluidAudio on the Neural Engine. It records while the key is held and transcribes the whole
/// recording at the release, which takes tens of milliseconds; partial text comes from
/// transcribing the recording so far, twice a second.
actor ParakeetTranscriber {
    nonisolated let updates: AsyncStream<VoiceTranscriber.Update>
    private let updatesContinuation: AsyncStream<VoiceTranscriber.Update>.Continuation

    private var manager: AsrManager?
    private var loading: Task<AsrManager, any Error>?
    /// Counts the attempts, so that a finishing attempt does not clear the state of the next one.
    private var attempt = 0
    private var capture: MicrophoneCapture?
    private var samples: [Float] = []
    private var collecting: Task<Void, Never>?
    private var levels: Task<Void, Never>?
    private var partials: Task<Void, Never>?
    private var language: Language = .french

    private static let version = AsrModelVersion.ultra
    private static let sampleRate = 16_000.0
    private static let partialInterval = Duration.milliseconds(500)
    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "Parakeet")

    init() {
        (updates, updatesContinuation) = AsyncStream.makeStream(of: VoiceTranscriber.Update.self, bufferingPolicy: .bufferingNewest(64))
    }

    // MARK: Model

    nonisolated static var isDownloaded: Bool {
        AsrModels.modelsExist(at: AsrModels.defaultCacheDirectory(for: version), version: version)
    }

    /// Downloads the model from Hugging Face into FluidAudio's cache, reporting a fraction done.
    nonisolated static func download(progress: @escaping @Sendable (Double) -> Void) async throws(VoiceCaptureError) {
        do {
            _ = try await AsrModels.download(version: version) { update in
                progress(update.fractionCompleted)
            }
        } catch {
            throw .recognizerFailed(reason: error.localizedDescription)
        }
    }

    /// Loads the model into memory. The first load compiles it for the Neural Engine and takes
    /// seconds, so the lab calls this when Parakeet is chosen, not at the first press.
    func prepare() async throws(VoiceCaptureError) {
        guard manager == nil else { return }
        guard Self.isDownloaded else {
            throw .modelNotInstalled(languageTag: "Parakeet")
        }
        let loading = self.loading ?? Task {
            let models = try await AsrModels.load(from: AsrModels.defaultCacheDirectory(for: Self.version), version: Self.version)
            let manager = AsrManager(config: .default)
            try await manager.loadModels(models)
            return manager
        }
        self.loading = loading
        do {
            manager = try await loading.value
        } catch {
            self.loading = nil
            throw .recognizerFailed(reason: error.localizedDescription)
        }
    }

    // MARK: One attempt

    func start(language: VoiceCommandLanguage, vocabulary: [String], device: AudioInputDevice?, savingTo fileURL: URL?) async throws(VoiceCaptureError) {
        await cancel()
        attempt += 1
        try await prepare()
        guard let manager else { return }
        await manager.setCustomVocabulary(vocabulary.map { CustomVocabularyTerm(text: $0) })
        self.language = language == .french ? .french : .english

        guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: Self.sampleRate, channels: 1, interleaved: false) else {
            throw .recognizerFailed(reason: String(localized: "The audio format for Parakeet could not be made.", comment: "Shown when the 16 kHz audio format cannot be created."))
        }
        let capture = MicrophoneCapture()
        let (inputs, levels) = try capture.start(from: device, convertingTo: format, savingTo: fileURL) { buffer in
            buffer.floatChannelData.map { Array(UnsafeBufferPointer(start: $0[0], count: Int(buffer.frameLength))) } ?? []
        }
        self.capture = capture
        samples = []

        collecting = Task {
            for await chunk in inputs {
                append(chunk)
            }
        }
        let updates = updatesContinuation
        self.levels = Task {
            for await level in levels {
                updates.yield(.level(level))
            }
            updates.yield(.level(0))
        }
        partials = Task {
            while Task.isCancelled == false {
                try? await Task.sleep(for: Self.partialInterval)
                guard Task.isCancelled == false, let text = await transcribeSoFar(), Task.isCancelled == false else { continue }
                updates.yield(.partial(text))
            }
        }
    }

    /// Stops recording and transcribes everything that was said.
    func finish() async throws(VoiceCaptureError) -> String {
        guard let manager, capture != nil else { return "" }
        let current = attempt
        capture?.stop()
        capture = nil
        partials?.cancel()
        await partials?.value
        await collecting?.value
        let recorded = samples
        let language = language
        if attempt == current {
            reset()
        }
        guard recorded.isEmpty == false else { return "" }
        do {
            var state = TdtDecoderState.make()
            let result = try await manager.transcribe(recorded, decoderState: &state, language: language)
            return result.text.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            throw .recognizerFailed(reason: error.localizedDescription)
        }
    }

    /// Stops recording and drops what was heard.
    func cancel() async {
        capture?.stop()
        partials?.cancel()
        await partials?.value
        await collecting?.value
        reset()
    }

    private func append(_ chunk: [Float]) {
        samples.append(contentsOf: chunk)
    }

    /// Parakeet needs about a second of audio before its text means anything.
    private func transcribeSoFar() async -> String? {
        guard let manager, Double(samples.count) >= Self.sampleRate else { return nil }
        var state = TdtDecoderState.make()
        do {
            let result = try await manager.transcribe(samples, decoderState: &state, language: language)
            return result.text
        } catch {
            Self.logger.error("Partial transcription failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    private func reset() {
        capture = nil
        collecting = nil
        levels = nil
        partials = nil
        samples = []
    }
}
