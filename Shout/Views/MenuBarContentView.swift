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
        .frame(width: 280)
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
                    .fill(appState.isRecording ? .red : .green)
                    .frame(width: 10, height: 10)

                Text(appState.isRecording ? "Recording..." : "Ready")
                    .font(.headline)

                Spacer()
            }

            // Transcription or help text
            Text(appState.transcription.isEmpty ? appState.statusMessage : appState.transcription)
                .font(.body)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(5)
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
