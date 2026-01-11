//
//  AudioManager.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import AVFoundation

/// Manages microphone audio capture using AVAudioEngine.
/// Delivers audio buffers via a callback for speech recognition.
@MainActor
class AudioManager {

    // MARK: - Properties

    private let audioEngine = AVAudioEngine()
    private var isCapturing = false

    /// The audio format being captured (set after starting)
    private(set) var captureFormat: AVAudioFormat?

    /// Callback for receiving audio buffers
    var onAudioBuffer: ((AVAudioPCMBuffer) -> Void)?

    // MARK: - Public Methods

    /// Start capturing audio from the microphone.
    /// - Throws: If audio session setup or engine start fails
    func startCapture() throws {
        guard !isCapturing else {
            print("AudioManager: Already capturing")
            return
        }

        // Get the input node (microphone)
        let inputNode = audioEngine.inputNode

        // Get the native format of the input hardware
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        // Validate format
        guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
            throw AudioManagerError.invalidFormat
        }

        self.captureFormat = recordingFormat

        print("AudioManager: Recording format - \(recordingFormat.sampleRate) Hz, \(recordingFormat.channelCount) channels")

        // Install tap to receive audio buffers
        // Buffer size of 1024 frames at 48kHz ≈ 21ms of audio per buffer
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, time in
            // Deliver buffer to callback on main thread
            Task { @MainActor in
                self?.onAudioBuffer?(buffer)
            }
        }

        // Prepare and start the engine
        audioEngine.prepare()
        try audioEngine.start()

        isCapturing = true
        print("AudioManager: Started capturing audio")
    }

    /// Stop capturing audio.
    func stopCapture() {
        guard isCapturing else {
            print("AudioManager: Not capturing")
            return
        }

        // Stop the engine
        audioEngine.stop()

        // Remove the tap
        audioEngine.inputNode.removeTap(onBus: 0)

        isCapturing = false
        captureFormat = nil
        print("AudioManager: Stopped capturing audio")
    }

    /// Check if currently capturing audio
    var isCurrentlyCapturing: Bool {
        isCapturing
    }

    // MARK: - Errors

    enum AudioManagerError: Error, LocalizedError {
        case invalidFormat

        var errorDescription: String? {
            switch self {
            case .invalidFormat:
                return "Invalid audio format from input device"
            }
        }
    }
}
