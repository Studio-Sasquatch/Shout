//
//  ShoutApp.swift
//  Shout
//
//  Created by Raghuvir Kasturi on 1/11/26.
//

import SwiftUI
import AppKit

@main
struct ShoutApp: App {
    /// Shared app state
    @State private var appState = AppState()

    /// User settings (persisted)
    @State private var settings = Settings()

    /// Permission manager for checking/requesting permissions
    @State private var permissionManager = PermissionManager()

    /// Global hotkey monitor for right Command key
    @State private var keyMonitor = GlobalKeyMonitor()

    /// Audio capture manager
    @State private var audioManager = AudioManager()

    /// Sound feedback manager
    @State private var soundManager = SoundManager()

    /// Transcription manager (macOS 26+)
    @State private var transcriptionManager: TranscriptionManager? = {
        if #available(macOS 26.0, *) {
            return TranscriptionManager(locale: Locale(identifier: "en_US"))
        }
        return nil
    }()

    /// Text inserter for pasting transcriptions into focused apps
    @State private var textInserter = TextInserter()

    /// Whether to show the onboarding window
    @State private var showOnboarding = false

    var body: some Scene {
        // Menu bar icon and popup
        MenuBarExtra {
            MenuBarContentView(showOnboarding: $showOnboarding)
                .environment(appState)
                .environment(settings)
                .environment(permissionManager)
                .onAppear {
                    settings.syncLaunchAtLogin()
                    setupIfNeeded()
                }
        } label: {
            Label("Shout", systemImage: appState.isRecording ? "mic.fill" : "mic")
        }
        .menuBarExtraStyle(.window)

        // Onboarding window (shown when permissions are needed)
        Window("Welcome to Shout", id: "onboarding") {
            OnboardingView()
                .environment(permissionManager)
                .onChange(of: permissionManager.allPermissionsGranted) { _, granted in
                    if granted {
                        setupIfNeeded()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }

    /// Set up all managers once permissions are granted
    private func setupIfNeeded() {
        // Only proceed if permissions are granted
        guard permissionManager.allPermissionsGranted else { return }

        // Set up transcription manager
        if #available(macOS 26.0, *) {
            setupTranscriptionManager()
        }

        // Set up key monitor (only if not already monitoring)
        setupKeyMonitorIfNeeded()
    }

    /// Prepare the transcription manager
    @available(macOS 26.0, *)
    private func setupTranscriptionManager() {
        guard let transcriptionManager = transcriptionManager,
              !transcriptionManager.isPrepared else { return }

        // Set up transcription callbacks first
        transcriptionManager.onTranscription = { [appState] text, isFinal in
            if isFinal {
                // Append to accumulated transcription (each sentence comes as separate final result)
                if appState.finalTranscription.isEmpty {
                    appState.finalTranscription = text
                } else {
                    appState.finalTranscription += " " + text
                }
                // Update live view to show all accumulated text
                appState.transcription = appState.finalTranscription
                print("Final transcription segment: \(text)")
            } else {
                // Show accumulated final text + current in-progress segment
                if appState.finalTranscription.isEmpty {
                    appState.transcription = text
                } else {
                    appState.transcription = appState.finalTranscription + " " + text
                }
            }
        }

        transcriptionManager.onError = { [appState] error in
            appState.errorMessage = error.localizedDescription
            print("Transcription error: \(error)")
        }

        Task {
            do {
                appState.statusMessage = "Preparing speech recognition..."
                try await transcriptionManager.prepare()
                appState.isTranscriptionReady = true
                appState.statusMessage = "Hold Right ⌘ to speak"
                print("Transcription manager ready")
            } catch {
                appState.errorMessage = "Failed to prepare speech recognition: \(error.localizedDescription)"
                appState.statusMessage = "Speech recognition unavailable"
                print("Failed to prepare transcription: \(error)")
            }
        }
    }

    /// Set up the global key monitor
    private func setupKeyMonitorIfNeeded() {
        guard !keyMonitor.isMonitoring else { return }

        // Set up audio buffer callback to feed transcription
        audioManager.onAudioBuffer = { [transcriptionManager] buffer in
            if #available(macOS 26.0, *) {
                transcriptionManager?.processAudioBuffer(buffer)
            }
        }

        // Set up key callbacks
        keyMonitor.onKeyDown = { [appState, settings, soundManager, audioManager, transcriptionManager] in
            appState.isRecording = true
            appState.clearTranscription()
            appState.statusMessage = "Listening..."
            print("Right Command pressed - starting recording")

            // Play start sound
            if settings.playSounds {
                soundManager.playStartSound()
            }

            // Start transcription first
            if #available(macOS 26.0, *) {
                Task {
                    do {
                        try await transcriptionManager?.startTranscription()
                    } catch {
                        print("Failed to start transcription: \(error)")
                        appState.errorMessage = error.localizedDescription
                    }
                }
            }

            // Start audio capture
            do {
                try audioManager.startCapture()
            } catch {
                print("Failed to start audio capture: \(error)")
                appState.statusMessage = "Error: \(error.localizedDescription)"
            }
        }

        keyMonitor.onKeyUp = { [appState, settings, soundManager, audioManager, transcriptionManager, textInserter] in
            appState.isRecording = false
            print("Right Command released - stopping recording")

            // Play stop sound
            if settings.playSounds {
                soundManager.playStopSound()
            }

            // Stop audio capture first
            audioManager.stopCapture()

            // Stop transcription and insert text
            if #available(macOS 26.0, *) {
                Task {
                    await transcriptionManager?.stopTranscription()

                    // Update status and insert text if we have a transcription
                    if appState.finalTranscription.isEmpty {
                        appState.statusMessage = "No speech detected"
                    } else if settings.autoInsert {
                        // Append newline if enabled
                        var textToInsert = appState.finalTranscription
                        if settings.appendNewline {
                            textToInsert += "\n"
                        }

                        // Insert the transcribed text into the focused app
                        appState.statusMessage = "Inserting text..."
                        let success = await textInserter.insert(textToInsert)

                        if success {
                            appState.statusMessage = "Text inserted"
                            if settings.playSounds {
                                soundManager.playSuccessSound()
                            }
                        } else {
                            appState.statusMessage = "Failed to insert text"
                            if settings.playSounds {
                                soundManager.playErrorSound()
                            }
                        }

                        // Reset status after a short delay
                        try? await Task.sleep(for: .seconds(1.5))
                        appState.statusMessage = "Hold Right ⌘ to speak"
                    } else {
                        // Auto-insert disabled, just copy to clipboard
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(appState.finalTranscription, forType: .string)
                        appState.statusMessage = "Copied to clipboard"

                        try? await Task.sleep(for: .seconds(1.5))
                        appState.statusMessage = "Hold Right ⌘ to speak"
                    }
                }
            } else {
                appState.statusMessage = "Hold Right ⌘ to speak"
            }
        }

        // Start monitoring
        if keyMonitor.start() {
            print("Global key monitoring active")
        } else {
            print("Failed to start global key monitoring - check Input Monitoring permission")
        }
    }
}
