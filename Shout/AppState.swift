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

    /// The current/last transcription result
    var transcription = ""

    /// Status message shown to user
    var statusMessage = "Hold Right ⌘ to speak"
}
