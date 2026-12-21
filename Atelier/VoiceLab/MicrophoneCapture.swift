import AVFoundation
import os

/// Records an input device and hands its audio to a recognizer, converted to the format the
/// recognizer asks for and wrapped the way it takes it, along with a level for the panel's meter.
///
/// It is `nonisolated` on purpose: AVAudioEngine calls the tap block on its own audio thread, so
/// the block must not inherit the main actor from the app's default isolation.
nonisolated final class MicrophoneCapture {
    private let engine = AVAudioEngine()
    private var finishInputs: (@Sendable () -> Void)?
    private var levelsContinuation: AsyncStream<Float>.Continuation?

    /// Starts recording. The streams end when `stop()` is called. With a file URL, the converted
    /// audio is also written there, to compare recognizers on the same recording.
    func start<Input: Sendable>(
        from device: AudioInputDevice?,
        convertingTo analyzerFormat: AVAudioFormat,
        savingTo fileURL: URL? = nil,
        wrap: @escaping @Sendable (AVAudioPCMBuffer) -> Input
    ) throws(VoiceCaptureError) -> (inputs: AsyncStream<Input>, levels: AsyncStream<Float>) {
        let input = engine.inputNode
        if let device {
            do {
                try input.auAudioUnit.setDeviceID(device.id)
            } catch {
                throw .microphoneUnavailable(reason: error.localizedDescription)
            }
        }
        let inputFormat = input.outputFormat(forBus: 0)
        guard inputFormat.channelCount > 0, inputFormat.sampleRate > 0 else {
            throw .microphoneUnavailable(reason: String(localized: "No microphone was found.", comment: "Shown when the Mac has no audio input device."))
        }
        guard let converter = AVAudioConverter(from: inputFormat, to: analyzerFormat) else {
            throw .microphoneUnavailable(reason: String(localized: "The microphone's audio format cannot be converted for speech recognition.", comment: "Shown when the input format cannot be converted."))
        }

        let (inputs, inputsContinuation) = AsyncStream.makeStream(of: Input.self)
        let (levels, levelsContinuation) = AsyncStream.makeStream(of: Float.self, bufferingPolicy: .bufferingNewest(1))
        finishInputs = { inputsContinuation.finish() }
        self.levelsContinuation = levelsContinuation

        let file = fileURL.flatMap { Self.recording(at: $0, format: analyzerFormat) }
        let ratio = analyzerFormat.sampleRate / inputFormat.sampleRate
        input.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { buffer, _ in
            levelsContinuation.yield(Self.level(of: buffer))
            let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 32
            guard let converted = AVAudioPCMBuffer(pcmFormat: analyzerFormat, frameCapacity: capacity) else { return }
            var isConsumed = false
            var conversionError: NSError?
            let status = converter.convert(to: converted, error: &conversionError) { _, inputStatus in
                if isConsumed {
                    inputStatus.pointee = .noDataNow
                    return nil
                }
                isConsumed = true
                inputStatus.pointee = .haveData
                return buffer
            }
            if status != .error, converted.frameLength > 0 {
                inputsContinuation.yield(wrap(converted))
                try? file?.write(from: converted)
            }
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            stop()
            throw .microphoneUnavailable(reason: error.localizedDescription)
        }
        return (inputs, levels)
    }

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "Microphone")

    private static func recording(at url: URL, format: AVAudioFormat) -> AVAudioFile? {
        do {
            return try AVAudioFile(forWriting: url, settings: format.settings, commonFormat: format.commonFormat, interleaved: format.isInterleaved)
        } catch {
            logger.error("Could not create the recording: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        finishInputs?()
        levelsContinuation?.finish()
        finishInputs = nil
        levelsContinuation = nil
    }

    /// The loudness of a buffer between 0 (silence, -50 dB and below) and 1 (0 dB).
    private static func level(of buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        var sum: Float = 0
        for index in 0..<Int(buffer.frameLength) {
            sum += samples[index] * samples[index]
        }
        let rms = (sum / Float(buffer.frameLength)).squareRoot()
        let decibels = 20 * log10(max(rms, 1e-6))
        return min(max((decibels + 50) / 50, 0), 1)
    }
}
