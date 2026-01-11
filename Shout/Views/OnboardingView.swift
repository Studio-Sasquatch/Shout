//
//  OnboardingView.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import SwiftUI

/// Modal onboarding view that walks through each permission step
struct OnboardingView: View {
    @Environment(PermissionManager.self) private var permissions
    @Environment(\.dismiss) private var dismiss

    @State private var isRequesting = false

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            ProgressView(value: permissions.progress)
                .tint(Color.accentColor)
                .padding(.horizontal, 32)
                .padding(.top, 24)

            // Step indicator
            HStack(spacing: 8) {
                ForEach(PermissionStep.allCases, id: \.rawValue) { step in
                    stepDot(for: step)
                }
            }
            .padding(.top, 16)

            Spacer()

            // Current step content
            if let step = permissions.currentStep {
                stepContent(for: step)
            } else {
                completedContent
            }

            Spacer()
        }
        .frame(width: 480, height: 360)
        .background(.background)
        .onAppear {
            permissions.checkAllPermissions()
            // Bring app and window to front
            NSApp.activate(ignoringOtherApps: true)
            // Make the window key and front
            if let window = NSApp.windows.first(where: { $0.title == "Welcome to Shout" || $0.identifier?.rawValue == "onboarding" }) {
                window.level = .floating
                window.makeKeyAndOrderFront(nil)
            }
        }
        .onChange(of: permissions.allPermissionsGranted) { _, granted in
            if granted {
                // Small delay to show completion state
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    permissions.onboardingComplete = true
                    dismiss()
                }
            }
        }
    }

    // MARK: - Step Dot

    private func stepDot(for step: PermissionStep) -> some View {
        let isCompleted = isStepCompleted(step)
        let isCurrent = permissions.currentStep == step

        return Circle()
            .fill(isCompleted ? Color.green : (isCurrent ? Color.accentColor : Color.secondary.opacity(0.3)))
            .frame(width: 10, height: 10)
            .overlay {
                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 6, weight: .bold))
                        .foregroundStyle(.white)
                }
            }
    }

    private func isStepCompleted(_ step: PermissionStep) -> Bool {
        switch step {
        case .microphone: return permissions.microphoneGranted
        case .speechRecognition: return permissions.speechRecognitionGranted
        case .inputMonitoring: return permissions.inputMonitoringGranted
        case .accessibility: return permissions.accessibilityGranted
        }
    }

    // MARK: - Step Content

    private func stepContent(for step: PermissionStep) -> some View {
        let needsSystemSettings = permissions.currentStepNeedsSystemSettings()

        return VStack(spacing: 24) {
            // Icon
            Image(systemName: step.systemImageName)
                .font(.system(size: 56))
                .foregroundStyle(Color.accentColor)
                .frame(height: 70)

            // Title
            Text(step.title)
                .font(.title)
                .fontWeight(.semibold)

            // Description
            Text(step.description)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)

            // System settings note
            if let note = step.systemSettingsNote {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
            }

            // Grant button
            Button {
                requestPermission(for: step)
            } label: {
                Text(needsSystemSettings ? "Open System Settings" : "Grant Permission")
                    .frame(minWidth: 180)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isRequesting)
        }
        .padding(.horizontal, 32)
    }

    // MARK: - Request Permission

    private func requestPermission(for step: PermissionStep) {
        isRequesting = true
        Task {
            await permissions.requestPermission(for: step)
            isRequesting = false
        }
    }

    // MARK: - Completed Content

    private var completedContent: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)

            Text("All Set!")
                .font(.title)
                .fontWeight(.semibold)

            Text("Shout is ready to use. Hold the Right Command key and start speaking!")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
        .padding(.horizontal, 32)
    }
}

#Preview {
    OnboardingView()
        .environment(PermissionManager())
}
