//
//  TranscriptionManager.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

@preconcurrency import Speech
@preconcurrency import AVFoundation

/// Manages speech-to-text transcription using Apple's SpeechAnalyzer API (macOS 26+).
/// Provides real-time progressive transcription with final results.
@available(macOS 26.0, *)
@MainActor
class TranscriptionManager {

    // MARK: - Properties

    /// Current session state (created fresh for each recording)
    private var analyzer: SpeechAnalyzer?
    private var transcriber: SpeechTranscriber?
    private var inputContinuation: AsyncStream<AnalyzerInput>.Continuation?
    private var resultsTask: Task<Void, Never>?

    /// The audio format required by the analyzer (cached after first prepare)
    private var cachedAnalyzerFormat: AVAudioFormat?

    /// The locale used for transcription
    let locale: Locale

    /// Current transcription state
    private(set) var isTranscribing = false

    /// Whether the model has been prepared/downloaded
    private(set) var isPrepared = false

    // MARK: - Callbacks

    /// Called with transcription results. Parameters: (text, isFinal)
    var onTranscription: ((String, Bool) -> Void)?

    /// Called when an error occurs
    var onError: ((Error) -> Void)?

    // MARK: - Initialization

    init(locale: Locale = Locale(identifier: "en_US")) {
        self.locale = locale
    }

    // MARK: - Public Methods

    /// Prepare the transcription system. Call this once at app startup.
    /// Downloads the language model if needed.
    func prepare() async throws {
        guard !isPrepared else { return }

        // Create a temporary transcriber to check/download the model
        let tempTranscriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )

        // Check if the language model is available and download if needed
        try await ensureModelAvailable(for: tempTranscriber)

        // Cache the audio format
        cachedAnalyzerFormat = await SpeechAnalyzer.bestAvailableAudioFormat(
            compatibleWith: [tempTranscriber]
        )

        isPrepared = true
        print("TranscriptionManager: Prepared with format \(String(describing: cachedAnalyzerFormat))")
    }

    /// Get the required audio format for the analyzer
    var analyzerFormat: AVAudioFormat? {
        cachedAnalyzerFormat
    }

    /// Start transcription session. Creates fresh transcriber and analyzer instances.
    func startTranscription() async throws {
        guard isPrepared else {
            throw TranscriptionError.notPrepared
        }

        guard !isTranscribing else {
            print("TranscriptionManager: Already transcribing")
            return
        }

        // Create FRESH transcriber for this session
        let transcriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )
        self.transcriber = transcriber

        // Download/allocate for this specific transcriber instance
        try await downloadIfNeeded(for: transcriber)

        // Create FRESH analyzer for this session
        let analyzer = SpeechAnalyzer(modules: [transcriber])
        self.analyzer = analyzer

        // Create async stream for audio input
        let (inputStream, continuation) = AsyncStream<AnalyzerInput>.makeStream()
        self.inputContinuation = continuation

        // Start the analyzer with our input stream
        try await analyzer.start(inputSequence: inputStream)

        // Start processing results in background
        resultsTask = Task { [weak self] in
            do {
                for try await result in transcriber.results {
                    let text = String(result.text.characters)
                    let isFinal = result.isFinal
                    await MainActor.run {
                        self?.onTranscription?(text, isFinal)
                    }
                }
            } catch {
                await MainActor.run {
                    self?.onError?(error)
                }
            }
        }

        isTranscribing = true
        print("TranscriptionManager: Started transcription")
    }

    /// Feed an audio buffer to the transcriber.
    func processAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard isTranscribing, let continuation = inputContinuation else { return }

        // Convert buffer to analyzer format if needed
        if let analyzerFormat = cachedAnalyzerFormat,
           buffer.format != analyzerFormat,
           let converted = convertBuffer(buffer, to: analyzerFormat) {
            continuation.yield(AnalyzerInput(buffer: converted))
        } else {
            continuation.yield(AnalyzerInput(buffer: buffer))
        }
    }

    /// Stop transcription and get final results.
    func stopTranscription() async {
        guard isTranscribing else { return }

        isTranscribing = false

        // Signal end of input
        inputContinuation?.finish()
        inputContinuation = nil

        // Wait for analyzer to process remaining audio
        do {
            try await analyzer?.finalizeAndFinishThroughEndOfInput()
        } catch {
            print("TranscriptionManager: Error finishing analysis: \(error)")
        }

        // Give a moment for final results to arrive
        try? await Task.sleep(for: .milliseconds(300))

        // Clean up this session's resources
        resultsTask?.cancel()
        resultsTask = nil
        analyzer = nil
        transcriber = nil

        print("TranscriptionManager: Stopped transcription")
    }

    // MARK: - Model Management

    private func ensureModelAvailable(for transcriber: SpeechTranscriber) async throws {
        // Check if locale is supported
        let supportedLocales = await SpeechTranscriber.supportedLocales
        let isSupported = supportedLocales.contains { supportedLocale in
            supportedLocale.identifier == locale.identifier ||
            supportedLocale.language.languageCode == locale.language.languageCode
        }

        guard isSupported else {
            throw TranscriptionError.localeNotSupported(locale)
        }

        // Skip the installedLocales check - it causes locale format mismatch issues
        // Just call downloadIfNeeded which is a no-op if already installed
        try await downloadIfNeeded(for: transcriber)
    }

    /// Download model if needed. This also properly allocates the locale for the transcriber.
    private func downloadIfNeeded(for transcriber: SpeechTranscriber) async throws {
        if let downloader = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            print("TranscriptionManager: Downloading/allocating model...")
            try await downloader.downloadAndInstall()
            print("TranscriptionManager: Model ready")
        }
    }

    // MARK: - Audio Conversion

    private func convertBuffer(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard let converter = AVAudioConverter(from: buffer.format, to: format) else {
            return nil
        }

        let frameCount = AVAudioFrameCount(
            Double(buffer.frameLength) * format.sampleRate / buffer.format.sampleRate
        )

        guard let convertedBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            return nil
        }

        var error: NSError?
        let status = converter.convert(to: convertedBuffer, error: &error) { inNumPackets, outStatus in
            outStatus.pointee = .haveData
            return buffer
        }

        if status == .error {
            print("TranscriptionManager: Conversion error: \(error?.localizedDescription ?? "unknown")")
            return nil
        }

        return convertedBuffer
    }

    // MARK: - Errors

    enum TranscriptionError: Error, LocalizedError {
        case notPrepared
        case localeNotSupported(Locale)

        var errorDescription: String? {
            switch self {
            case .notPrepared:
                return "TranscriptionManager not prepared. Call prepare() first."
            case .localeNotSupported(let locale):
                return "Locale '\(locale.identifier)' is not supported for speech recognition."
            }
        }
    }
}
