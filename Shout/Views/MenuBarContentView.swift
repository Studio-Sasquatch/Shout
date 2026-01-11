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
    @Environment(PermissionManager.self) private var permissions
    @Environment(\.openWindow) private var openWindow

    @Binding var showOnboarding: Bool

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

            // Auto-insert toggle
            @Bindable var state = appState
            Toggle("Auto-insert into apps", isOn: $state.autoInsertEnabled)
                .toggleStyle(.switch)
                .controlSize(.small)

            Text(appState.autoInsertEnabled
                ? "Text will be typed into the focused app"
                : "Text will be copied to clipboard")
                .font(.caption)
                .foregroundStyle(.secondary)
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
        .environment(PermissionManager())
}
