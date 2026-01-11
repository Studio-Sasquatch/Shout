//
//  PermissionManager.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import AVFoundation
import Speech
import Cocoa
import ApplicationServices
import IOKit

/// The four permissions required by the app, in order
enum PermissionStep: Int, CaseIterable {
    case microphone
    case speechRecognition
    case inputMonitoring
    case accessibility

    var title: String {
        switch self {
        case .microphone: return "Microphone Access"
        case .speechRecognition: return "Speech Recognition"
        case .inputMonitoring: return "Input Monitoring"
        case .accessibility: return "Accessibility"
        }
    }

    var description: String {
        switch self {
        case .microphone:
            return "Shout needs access to your microphone to hear your voice when you hold the hotkey."
        case .speechRecognition:
            return "Shout uses Apple's on-device speech recognition to convert your voice to text. Your audio never leaves your Mac."
        case .inputMonitoring:
            return "Input Monitoring allows Shout to detect when you press the Right Command key, even when other apps are focused."
        case .accessibility:
            return "Accessibility access lets Shout type the transcribed text into whatever app you're using."
        }
    }

    var systemImageName: String {
        switch self {
        case .microphone: return "mic.fill"
        case .speechRecognition: return "waveform"
        case .inputMonitoring: return "keyboard.fill"
        case .accessibility: return "accessibility"
        }
    }

    /// These permissions always require System Settings (no automatic dialog)
    var alwaysRequiresSystemSettings: Bool {
        switch self {
        case .microphone, .speechRecognition: return false
        case .inputMonitoring, .accessibility: return true
        }
    }

    var systemSettingsNote: String? {
        switch self {
        case .microphone, .speechRecognition:
            return nil
        case .inputMonitoring, .accessibility:
            return "This will open System Settings. Find Shout in the list and toggle it ON, then return here."
        }
    }
}

/// Manages all permission checks and requests for the app.
@MainActor
@Observable
class PermissionManager {

    // MARK: - Permission States

    var microphoneGranted = false
    var microphoneDenied = false
    var speechRecognitionGranted = false
    var speechRecognitionDenied = false
    var inputMonitoringGranted = false
    var inputMonitoringDenied = false
    var accessibilityGranted = false

    /// Whether onboarding has been completed
    var onboardingComplete = false

    /// Check if current step needs System Settings (either always, or because it was denied)
    func currentStepNeedsSystemSettings() -> Bool {
        guard let step = currentStep else { return false }
        if step.alwaysRequiresSystemSettings { return true }
        switch step {
        case .microphone: return microphoneDenied
        case .speechRecognition: return speechRecognitionDenied
        case .inputMonitoring: return true
        case .accessibility: return true
        }
    }

    /// True when all required permissions are granted
    var allPermissionsGranted: Bool {
        microphoneGranted && speechRecognitionGranted && inputMonitoringGranted && accessibilityGranted
    }

    /// The current step in onboarding (first non-granted permission)
    var currentStep: PermissionStep? {
        if !microphoneGranted { return .microphone }
        if !speechRecognitionGranted { return .speechRecognition }
        if !inputMonitoringGranted { return .inputMonitoring }
        if !accessibilityGranted { return .accessibility }
        return nil
    }

    /// Progress through onboarding (0.0 to 1.0)
    var progress: Double {
        let granted = [microphoneGranted, speechRecognitionGranted, inputMonitoringGranted, accessibilityGranted]
        return Double(granted.filter { $0 }.count) / Double(granted.count)
    }

    // MARK: - Polling task for system settings permissions

    private var pollingTask: Task<Void, Never>?

    // MARK: - Check Current Status (without triggering any dialogs)

    /// Check current state of all permissions without prompting
    func checkAllPermissions() {
        checkMicrophonePermission()
        checkSpeechRecognitionPermission()
        checkInputMonitoringPermission()
        checkAccessibilityPermission()

        // Mark onboarding complete if all permissions granted
        if allPermissionsGranted {
            onboardingComplete = true
        }
    }

    private func checkMicrophonePermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .audio)
        microphoneGranted = status == .authorized
        microphoneDenied = status == .denied
    }

    private func checkSpeechRecognitionPermission() {
        let status = SFSpeechRecognizer.authorizationStatus()
        speechRecognitionGranted = status == .authorized
        speechRecognitionDenied = status == .denied
    }

    private func checkInputMonitoringPermission() {
        // Use IOHIDCheckAccess to check without triggering any dialog
        // This is the correct way to check Input Monitoring permission
        let accessType = IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)

        switch accessType {
        case kIOHIDAccessTypeGranted:
            inputMonitoringGranted = true
            inputMonitoringDenied = false
        case kIOHIDAccessTypeDenied:
            inputMonitoringGranted = false
            inputMonitoringDenied = true
        default: // kIOHIDAccessTypeUnknown - never asked
            inputMonitoringGranted = false
            inputMonitoringDenied = false
        }
    }

    private func checkAccessibilityPermission() {
        // AXIsProcessTrusted checks without prompting
        accessibilityGranted = AXIsProcessTrusted()
    }

    // MARK: - Request Permission for Current Step

    /// Request permission for a specific step
    func requestPermission(for step: PermissionStep) async {
        switch step {
        case .microphone:
            if microphoneDenied {
                openMicrophoneSettings()
                startPollingForPermission(step)
            } else {
                await requestMicrophonePermission()
            }
        case .speechRecognition:
            if speechRecognitionDenied {
                openSpeechRecognitionSettings()
                startPollingForPermission(step)
            } else {
                await requestSpeechRecognitionPermission()
            }
        case .inputMonitoring:
            // Input Monitoring always requires System Settings
            // Use IOHIDRequestAccess to trigger the system prompt
            IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
            openInputMonitoringSettings()
            startPollingForPermission(step)
        case .accessibility:
            // Accessibility opens System Settings with a prompt
            requestAccessibilityPermission()
            startPollingForPermission(step)
        }
    }

    private func requestMicrophonePermission() async {
        microphoneGranted = await AVCaptureDevice.requestAccess(for: .audio)
        checkMicrophonePermission() // Update denied state too
    }

    private func requestSpeechRecognitionPermission() async {
        speechRecognitionGranted = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        checkSpeechRecognitionPermission() // Update denied state too
    }

    private func requestAccessibilityPermission() {
        // This opens System Settings with a prompt
        let options : NSDictionary = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as NSString: true]
        AXIsProcessTrustedWithOptions(options)
    }

    // MARK: - Polling for System Settings permissions

    private func startPollingForPermission(_ step: PermissionStep) {
        pollingTask?.cancel()
        pollingTask = Task {
            for _ in 0..<240 { // Poll for up to 2 minutes
                try? await Task.sleep(for: .milliseconds(500))
                if Task.isCancelled { break }

                switch step {
                case .microphone:
                    checkMicrophonePermission()
                    if microphoneGranted { return }
                case .speechRecognition:
                    checkSpeechRecognitionPermission()
                    if speechRecognitionGranted { return }
                case .inputMonitoring:
                    checkInputMonitoringPermission()
                    if inputMonitoringGranted { return }
                case .accessibility:
                    checkAccessibilityPermission()
                    if accessibilityGranted { return }
                }
            }
        }
    }

    func stopPolling() {
        pollingTask?.cancel()
        pollingTask = nil
    }

    // MARK: - Open System Settings

    func openSettingsForCurrentStep() {
        guard let step = currentStep else { return }
        switch step {
        case .microphone:
            openMicrophoneSettings()
        case .speechRecognition:
            openSpeechRecognitionSettings()
        case .inputMonitoring:
            openInputMonitoringSettings()
        case .accessibility:
            openAccessibilitySettings()
        }
    }

    func openMicrophoneSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }

    func openSpeechRecognitionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_SpeechRecognition") {
            NSWorkspace.shared.open(url)
        }
    }

    func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func openInputMonitoringSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }
}
