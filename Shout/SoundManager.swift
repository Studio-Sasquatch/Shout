//
//  SoundManager.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import AppKit

/// Plays system sounds for audio feedback.
@MainActor
class SoundManager {

    /// Play sound when recording starts
    func playStartSound() {
        NSSound(named: "Tink")?.play()
    }

    /// Play sound when recording stops
    func playStopSound() {
        NSSound(named: "Pop")?.play()
    }

    /// Play sound on successful text insertion
    func playSuccessSound() {
        NSSound(named: "Glass")?.play()
    }

    /// Play sound on error
    func playErrorSound() {
        NSSound(named: "Basso")?.play()
    }
}
