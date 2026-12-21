import Foundation
import Speech

/// Asks the system which on-device speech models are installed, and downloads them.
enum SpeechModelCatalog {
    /// `AssetInventory.status(forModules:)` answers "supported" even for an installed model on
    /// macOS 27.2, so the list of installed locales and the need for an installation request are
    /// used instead. Go back to `status(forModules:)` once it reports installed models.
    static func status(for locale: Locale) async -> SpeechModelStatus {
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else {
            return .unsupported
        }
        if await isInstalled(supported) {
            return .installed
        }
        let module = SpeechTranscriber(locale: supported, preset: .transcription)
        if await AssetInventory.status(forModules: [module]) == .downloading {
            return .downloading(fractionCompleted: 0)
        }
        do {
            return try await AssetInventory.assetInstallationRequest(supporting: [module]) == nil ? .installed : .needsDownload
        } catch {
            return .failed(reason: error.localizedDescription)
        }
    }

    static func isInstalled(_ locale: Locale) async -> Bool {
        let tag = locale.identifier(.bcp47)
        return await SpeechTranscriber.installedLocales.contains { $0.identifier(.bcp47) == tag }
    }

    /// Downloads the model from Apple and installs it. Recognition itself stays on the Mac.
    static func download(for locale: Locale, progress: @escaping @MainActor (Double) -> Void) async throws {
        guard let supported = await SpeechTranscriber.supportedLocale(equivalentTo: locale) else { return }
        let module = SpeechTranscriber(locale: supported, preset: .transcription)
        guard let request = try await AssetInventory.assetInstallationRequest(supporting: [module]) else { return }
        let watcher = Task { @MainActor in
            while Task.isCancelled == false {
                progress(request.progress.fractionCompleted)
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
        defer { watcher.cancel() }
        try await request.downloadAndInstall()
    }
}
