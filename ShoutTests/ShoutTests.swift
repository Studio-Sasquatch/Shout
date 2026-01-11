//
//  ShoutTests.swift
//  ShoutTests
//
//  Created by Raghuvir Kasturi on 1/11/26.
//

import Testing
import Foundation
@testable import Shout

// MARK: - AppState Tests

@Suite("AppState Tests")
struct AppStateTests {

    @Test("Initial state has correct defaults")
    func initialState() {
        let state = AppState()

        #expect(state.isRecording == false)
        #expect(state.transcription == "")
        #expect(state.finalTranscription == "")
        #expect(state.statusMessage == "Hold Right ⌘ to speak")
        #expect(state.isTranscriptionReady == false)
        #expect(state.errorMessage == nil)
    }

    @Test("clearTranscription resets all transcription state")
    func clearTranscription() {
        let state = AppState()

        // Set some state
        state.transcription = "Hello world"
        state.finalTranscription = "Hello world"
        state.errorMessage = "Some error"

        // Clear it
        state.clearTranscription()

        #expect(state.transcription == "")
        #expect(state.finalTranscription == "")
        #expect(state.errorMessage == nil)
    }

    @Test("Recording state can be toggled")
    func recordingState() {
        let state = AppState()

        state.isRecording = true
        #expect(state.isRecording == true)

        state.isRecording = false
        #expect(state.isRecording == false)
    }

    @Test("Transcription ready state can be set")
    func transcriptionReadyState() {
        let state = AppState()

        #expect(state.isTranscriptionReady == false)

        state.isTranscriptionReady = true
        #expect(state.isTranscriptionReady == true)
    }
}

// MARK: - Settings Tests

@Suite("Settings Tests")
struct SettingsTests {

    @Test("Settings have correct defaults")
    func defaultValues() {
        // Clear any existing settings for clean test
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "autoInsert")
        defaults.removeObject(forKey: "playSounds")
        defaults.removeObject(forKey: "appendNewline")
        defaults.removeObject(forKey: "launchAtLogin")

        let settings = Settings()

        #expect(settings.autoInsert == true)
        #expect(settings.playSounds == true)
        #expect(settings.appendNewline == false)
        // launchAtLogin syncs with system, so we don't test its default
    }

    @Test("autoInsert persists to UserDefaults")
    func autoInsertPersistence() {
        let settings = Settings()

        settings.autoInsert = false
        #expect(UserDefaults.standard.bool(forKey: "autoInsert") == false)

        settings.autoInsert = true
        #expect(UserDefaults.standard.bool(forKey: "autoInsert") == true)
    }

    @Test("playSounds persists to UserDefaults")
    func playSoundsPersistence() {
        let settings = Settings()

        settings.playSounds = false
        #expect(UserDefaults.standard.bool(forKey: "playSounds") == false)

        settings.playSounds = true
        #expect(UserDefaults.standard.bool(forKey: "playSounds") == true)
    }

    @Test("appendNewline persists to UserDefaults")
    func appendNewlinePersistence() {
        let settings = Settings()

        settings.appendNewline = true
        #expect(UserDefaults.standard.bool(forKey: "appendNewline") == true)

        settings.appendNewline = false
        #expect(UserDefaults.standard.bool(forKey: "appendNewline") == false)
    }

    @Test("Settings load from existing UserDefaults")
    func loadsExistingSettings() {
        // Pre-set values
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: "autoInsert")
        defaults.set(false, forKey: "playSounds")
        defaults.set(true, forKey: "appendNewline")

        let settings = Settings()

        #expect(settings.autoInsert == false)
        #expect(settings.playSounds == false)
        #expect(settings.appendNewline == true)

        // Clean up
        defaults.removeObject(forKey: "autoInsert")
        defaults.removeObject(forKey: "playSounds")
        defaults.removeObject(forKey: "appendNewline")
    }
}

// MARK: - Transcription Accumulation Tests

@Suite("Transcription Accumulation Tests")
struct TranscriptionAccumulationTests {

    @Test("Single sentence transcription")
    func singleSentence() {
        let state = AppState()

        // Simulate a single final transcription
        let text = "Hello world"
        if state.finalTranscription.isEmpty {
            state.finalTranscription = text
        } else {
            state.finalTranscription += " " + text
        }

        #expect(state.finalTranscription == "Hello world")
    }

    @Test("Multiple sentences accumulate correctly")
    func multipleSentences() {
        let state = AppState()

        // Simulate multiple final transcriptions (as would come from SpeechTranscriber)
        let sentences = ["Hello world.", "How are you?", "I am fine."]

        for sentence in sentences {
            if state.finalTranscription.isEmpty {
                state.finalTranscription = sentence
            } else {
                state.finalTranscription += " " + sentence
            }
        }

        #expect(state.finalTranscription == "Hello world. How are you? I am fine.")
    }

    @Test("Live transcription shows accumulated plus in-progress")
    func liveTranscriptionAccumulation() {
        let state = AppState()

        // First sentence finalized
        state.finalTranscription = "Hello world."
        state.transcription = state.finalTranscription

        // Second sentence in progress
        let inProgress = "How are"
        if state.finalTranscription.isEmpty {
            state.transcription = inProgress
        } else {
            state.transcription = state.finalTranscription + " " + inProgress
        }

        #expect(state.transcription == "Hello world. How are")
    }
}

// MARK: - TextInserter Tests

@Suite("TextInserter Tests")
struct TextInserterTests {

    @Test("Empty text returns false")
    @MainActor
    func emptyTextReturnsFalse() async {
        let inserter = TextInserter()
        let result = await inserter.insert("")
        #expect(result == false)
    }

    @Test("Inserter has configurable delays")
    @MainActor
    func configurableDelays() {
        let inserter = TextInserter()

        // Check defaults
        #expect(inserter.prePasteDelay == 0.05)
        #expect(inserter.clipboardRestoreDelay == 0.1)

        // Can be modified
        inserter.prePasteDelay = 0.1
        inserter.clipboardRestoreDelay = 0.2

        #expect(inserter.prePasteDelay == 0.1)
        #expect(inserter.clipboardRestoreDelay == 0.2)
    }

    @Test("restoreClipboard option is configurable")
    @MainActor
    func restoreClipboardOption() {
        let inserter = TextInserter()

        // Default is true
        #expect(inserter.restoreClipboard == true)

        inserter.restoreClipboard = false
        #expect(inserter.restoreClipboard == false)
    }
}

// MARK: - SoundManager Tests

@Suite("SoundManager Tests")
struct SoundManagerTests {

    @Test("SoundManager can be instantiated")
    @MainActor
    func instantiation() {
        let manager = SoundManager()
        // If we get here without crashing, SoundManager was successfully instantiated
        #expect(manager is SoundManager)
    }

    // Note: Actually playing sounds in tests is not ideal,
    // but we can verify the methods exist and don't crash
    @Test("Sound methods don't crash when called")
    @MainActor
    func soundMethodsExist() {
        let manager = SoundManager()

        // These should not crash (sounds may or may not play depending on system)
        manager.playStartSound()
        manager.playStopSound()
        manager.playSuccessSound()
        manager.playErrorSound()
    }
}
