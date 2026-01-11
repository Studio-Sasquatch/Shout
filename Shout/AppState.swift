//
//  AppState.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import SwiftUI

/// The central state object for the app.
/// Using @Observable (Swift 5.9+) makes this automatically notify SwiftUI views of changes.
@Observable
class AppState {
    /// Whether we're currently recording audio
    var isRecording = false

    /// The current/last transcription result (progressive, updates in real-time)
    var transcription = ""

    /// The final transcription result (set when recording stops)
    var finalTranscription = ""

    /// Status message shown to user
    var statusMessage = "Hold Right ⌘ to speak"

    /// Whether the transcription system is ready
    var isTranscriptionReady = false

    /// Error message if something goes wrong
    var errorMessage: String?

    /// Whether to automatically insert text into focused app
    var autoInsertEnabled = true

    /// Clear the current transcription
    func clearTranscription() {
        transcription = ""
        finalTranscription = ""
        errorMessage = nil
    }
}
