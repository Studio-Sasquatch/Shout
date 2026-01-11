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

    /// Whether to show the onboarding window
    @State private var showOnboarding = false

    var body: some Scene {
        // Menu bar icon and popup
        MenuBarExtra {
            MenuBarContentView(showOnboarding: $showOnboarding)
                .environment(appState)
                .environment(permissionManager)
        } label: {
            Label("Shout", systemImage: appState.isRecording ? "mic.fill" : "mic")
        }
        .menuBarExtraStyle(.window)

        // Onboarding window (shown when permissions are needed)
        Window("Welcome to Shout", id: "onboarding") {
            OnboardingView()
                .environment(permissionManager)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}
