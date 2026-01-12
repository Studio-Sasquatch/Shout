//
//  MenuBarContentView.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import SwiftUI

/// The content shown when clicking the menu bar icon.
struct MenuBarContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(Settings.self) private var settings
    @Environment(PermissionManager.self) private var permissions
    @Environment(\.openWindow) private var openWindow

    @Binding var showOnboarding: Bool

    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if permissions.allPermissionsGranted {
                // Normal operating view
                readyView
            } else {
                // Setup required view
                setupRequiredView
            }

            Divider()

            // Quit button
            Button("Quit Shout") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
        }
        .padding()
        .frame(width: 300)
        .onAppear {
            permissions.checkAllPermissions()

            // Auto-open onboarding if not complete
            if !permissions.onboardingComplete && !permissions.allPermissionsGranted {
                openWindow(id: "onboarding")
            }
        }
    }

    // MARK: - Ready View (normal operation)

    private var readyView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Status indicator row
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)

                Text(statusText)
                    .font(.headline)

                Spacer()

                if appState.isRecording {
                    // Pulsing indicator while recording
                    Image(systemName: "waveform")
                        .foregroundStyle(.red)
                        .symbolEffect(.pulse, isActive: true)
                }
            }

            // Error message if present
            if let error = appState.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            // Transcription text area
            Group {
                if appState.isRecording && !appState.transcription.isEmpty {
                    // Show live transcription while recording
                    Text(appState.transcription)
                        .font(.body)
                } else if !appState.finalTranscription.isEmpty {
                    // Show final transcription after recording
                    Text(appState.finalTranscription)
                        .font(.body)
                        .foregroundStyle(.primary)
                } else {
                    // Show status message
                    Text(appState.statusMessage)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lineLimit(8)

            // Copy button if there's a final transcription
            if !appState.finalTranscription.isEmpty && !appState.isRecording {
                HStack {
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(appState.finalTranscription, forType: .string)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button("Clear") {
                        appState.clearTranscription()
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .controlSize(.small)
                }
            }

            Divider()

            // Settings section
            settingsSection
        }
    }

    // MARK: - Settings Section

    private var settingsSection: some View {
        @Bindable var bindableSettings = settings

        return VStack(alignment: .leading, spacing: 8) {
            // Settings header with disclosure
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showSettings.toggle()
                }
            } label: {
                HStack {
                    Image(systemName: "gear")
                    Text("Settings")
                    Spacer()
                    Image(systemName: showSettings ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)

            if showSettings {
                VStack(alignment: .leading, spacing: 10) {
                    // Auto-insert toggle
                    Toggle("Auto-insert into apps", isOn: $bindableSettings.autoInsert)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    Text(settings.autoInsert
                        ? "Text will be typed into the focused app"
                        : "Text will be copied to clipboard")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Divider()

                    // Append newline toggle
                    Toggle("Add newline after text", isOn: $bindableSettings.appendNewline)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    // Cleanup filler words toggle
                    Toggle("Clean up filler words", isOn: $bindableSettings.cleanupFillerWords)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    Text("Uses Apple Intelligence to remove \"um\", \"uh\", etc.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Divider()

                    // Sound feedback toggle
                    Toggle("Play sounds", isOn: $bindableSettings.playSounds)
                        .toggleStyle(.switch)
                        .controlSize(.small)

                    // Launch at login toggle
                    Toggle("Launch at login", isOn: $bindableSettings.launchAtLogin)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }
                .padding(.leading, 4)
            }
        }
    }

    private var statusColor: Color {
        if appState.errorMessage != nil {
            return .orange
        } else if appState.isRecording {
            return .red
        } else if appState.isTranscriptionReady {
            return .green
        } else {
            return .yellow
        }
    }

    private var statusText: String {
        if appState.isRecording {
            return "Recording..."
        } else if !appState.isTranscriptionReady {
            return "Preparing..."
        } else {
            return "Ready"
        }
    }

    // MARK: - Setup Required View

    private var setupRequiredView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(.orange)
                    .frame(width: 10, height: 10)

                Text("Setup Required")
                    .font(.headline)

                Spacer()
            }

            Text("Shout needs a few permissions to work properly.")
                .font(.body)
                .foregroundStyle(.secondary)

            Button("Complete Setup") {
                openWindow(id: "onboarding")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
    }
}

#Preview {
    MenuBarContentView(showOnboarding: .constant(false))
        .environment(AppState())
        .environment(Settings())
        .environment(PermissionManager())
}
