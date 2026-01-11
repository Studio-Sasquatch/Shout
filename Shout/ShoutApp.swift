//
//  ShoutApp.swift
//  Shout
//
//  Created by Raghuvir Kasturi on 1/11/26.
//

import SwiftUI

@main
struct ShoutApp: App {
    /// Shared app state
    @State private var appState = AppState()

    /// Permission manager for checking/requesting permissions
    @State private var permissionManager = PermissionManager()

    /// Global hotkey monitor for right Command key
    @State private var keyMonitor = GlobalKeyMonitor()

    /// Whether to show the onboarding window
    @State private var showOnboarding = false

    var body: some Scene {
        // Menu bar icon and popup
        MenuBarExtra {
            MenuBarContentView(showOnboarding: $showOnboarding)
                .environment(appState)
                .environment(permissionManager)
                .onAppear {
                    setupKeyMonitorIfNeeded()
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
                        setupKeyMonitorIfNeeded()
                    }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }

    /// Set up the global key monitor once permissions are granted
    private func setupKeyMonitorIfNeeded() {
        // Only start if permissions are granted and not already monitoring
        guard permissionManager.allPermissionsGranted, !keyMonitor.isMonitoring else { return }

        // Set up callbacks
        keyMonitor.onKeyDown = { [appState] in
            appState.isRecording = true
            appState.statusMessage = "Listening..."
            print("Right Command pressed - started recording")
        }

        keyMonitor.onKeyUp = { [appState] in
            appState.isRecording = false
            appState.statusMessage = "Hold Right ⌘ to speak"
            print("Right Command released - stopped recording")
        }

        // Start monitoring
        if keyMonitor.start() {
            print("Global key monitoring active")
        } else {
            print("Failed to start global key monitoring - check Input Monitoring permission")
        }
    }
}
