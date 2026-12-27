//
//  SpeechListener.swift
//  saga
//

import AVFoundation
import Speech

/// Écoute une question et l'écrit, sur l'appareil. S'arrête seule quand le lecteur se tait.
@Observable
final class SpeechListener {
    enum Phase: Equatable {
        case preparing
        /// La première fois, iOS doit télécharger la dictée en français.
        case downloading
        case listening
    }

    enum Failure: Error {
        case microphoneDenied
        case dictationUnavailable
    }

    private(set) var phase = Phase.preparing
    /// Ce qu'iOS comprend, au fur et à mesure.
    private(set) var transcript = ""

    private static let locale = Locale(identifier: "fr_CA")
    private static let silenceAfterSpeech = Duration.seconds(1.3)
    private static let silenceBeforeSpeech = Duration.seconds(7)

    /// La question au complet, vide si le lecteur n'a rien dit. Annuler la tâche ferme le micro.
    func listen() async throws -> String {
        phase = .preparing
        transcript = ""

        guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: Self.locale) else {
            throw Failure.dictationUnavailable
        }
        let transcriber = DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
        guard await AssetInventory.status(forModules: [transcriber]) != .unsupported else {
            throw Failure.dictationUnavailable
        }
        guard await AVAudioApplication.requestRecordPermission() else { throw Failure.microphoneDenied }

        if let installation = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            phase = .downloading
            try await installation.downloadAndInstall()
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            throw Failure.dictationUnavailable
        }
        try Task.checkCancellation()

        let analyzer = SpeechAnalyzer(modules: [transcriber])
        let microphone = Microphone()
        defer { microphone.stop() }
        try await analyzer.start(inputSequence: try microphone.start(format: format))
        phase = .listening

        let reading = Task {
            var finished = ""
            for try await result in transcriber.results {
                let text = String(result.text.characters)
                if result.isFinal { finished += text }
                transcript = result.isFinal ? finished : finished + text
            }
        }
        defer { reading.cancel() }

        do {
            try await waitForSilence()
        } catch {
            await analyzer.cancelAndFinishNow()
            throw error
        }
        microphone.stop()
        try await analyzer.finalizeAndFinishThroughEndOfInput()
        try await reading.value
        return transcript
    }

    /// Attend que le texte cesse de changer.
    private func waitForSilence() async throws {
        let clock = ContinuousClock()
        var lastChange = clock.now
        var lastTranscript = transcript
        while true {
            try await Task.sleep(for: .milliseconds(100))
            if transcript != lastTranscript {
                lastTranscript = transcript
                lastChange = clock.now
            }
            let limit = transcript.isEmpty ? Self.silenceBeforeSpeech : Self.silenceAfterSpeech
            if clock.now - lastChange > limit { return }
        }
    }
}

/// Le micro, dans le format demandé par la dictée.
/// `nonisolated` : iOS livre le son sur son propre fil, jamais sur le fil principal.
private nonisolated final class Microphone {
    private let engine = AVAudioEngine()
    private var continuation: AsyncStream<AnalyzerInput>.Continuation?

    func start(format: AVAudioFormat) throws -> AsyncStream<AnalyzerInput> {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement)
        try session.setActive(true)

        let input = engine.inputNode
        let microphoneFormat = input.outputFormat(forBus: 0)
        guard microphoneFormat.sampleRate > 0,
              let converter = AVAudioConverter(from: microphoneFormat, to: format) else {
            throw SpeechListener.Failure.dictationUnavailable
        }
        let (stream, continuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        self.continuation = continuation

        try input.installAudioTap(onBus: 0, bufferSize: 4096, format: microphoneFormat) { buffer, _ in
            if let converted = Self.convert(AVAudioPCMBuffer(copying: buffer), with: converter, to: format) {
                continuation.yield(AnalyzerInput(buffer: converted))
            }
        }
        engine.prepare()
        try engine.start()
        return stream
    }

    /// Sans effet si le micro est déjà fermé.
    func stop() {
        guard let continuation else { return }
        self.continuation = nil
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        continuation.finish()
        // Laisse reprendre le livre audio qui jouait.
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private static func convert(
        _ buffer: AVAudioPCMBuffer, with converter: AVAudioConverter, to format: AVAudioFormat
    ) -> AVAudioPCMBuffer? {
        let ratio = format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 1
        guard let converted = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }
        var isRead = false
        let status = converter.convert(to: converted, error: nil) { _, inputStatus in
            inputStatus.pointee = isRead ? .noDataNow : .haveData
            defer { isRead = true }
            return isRead ? nil : buffer
        }
        return status == .error || converted.frameLength == 0 ? nil : converted
    }
}
