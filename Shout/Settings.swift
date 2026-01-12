//
//  Settings.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import SwiftUI
import ServiceManagement

/// Persisted user settings using @AppStorage.
@Observable
class Settings {
    // MARK: - Storage Keys

    private enum Keys {
        static let autoInsert = "autoInsert"
        static let playSounds = "playSounds"
        static let appendNewline = "appendNewline"
        static let launchAtLogin = "launchAtLogin"
        static let cleanupFillerWords = "cleanupFillerWords"
    }

    // MARK: - Settings Properties

    /// Whether to automatically insert text into focused app (vs copy to clipboard)
    var autoInsert: Bool {
        didSet { UserDefaults.standard.set(autoInsert, forKey: Keys.autoInsert) }
    }

    /// Whether to play sounds when starting/stopping recording
    var playSounds: Bool {
        didSet { UserDefaults.standard.set(playSounds, forKey: Keys.playSounds) }
    }

    /// Whether to append a newline after inserted text
    var appendNewline: Bool {
        didSet { UserDefaults.standard.set(appendNewline, forKey: Keys.appendNewline) }
    }

    /// Whether to launch app at login
    var launchAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: Keys.launchAtLogin)
            updateLaunchAtLogin()
        }
    }

    /// Whether to clean up filler words using Apple Intelligence
    var cleanupFillerWords: Bool {
        didSet { UserDefaults.standard.set(cleanupFillerWords, forKey: Keys.cleanupFillerWords) }
    }

    // MARK: - Initialization

    init() {
        // Load from UserDefaults with defaults
        let defaults = UserDefaults.standard

        // Register defaults
        defaults.register(defaults: [
            Keys.autoInsert: true,
            Keys.playSounds: true,
            Keys.appendNewline: false,
            Keys.launchAtLogin: false,
            Keys.cleanupFillerWords: true
        ])

        self.autoInsert = defaults.bool(forKey: Keys.autoInsert)
        self.playSounds = defaults.bool(forKey: Keys.playSounds)
        self.appendNewline = defaults.bool(forKey: Keys.appendNewline)
        self.launchAtLogin = defaults.bool(forKey: Keys.launchAtLogin)
        self.cleanupFillerWords = defaults.bool(forKey: Keys.cleanupFillerWords)
    }

    // MARK: - Launch at Login

    private func updateLaunchAtLogin() {
        do {
            if launchAtLogin {
                try SMAppService.mainApp.register()
                print("Settings: Registered for launch at login")
            } else {
                try SMAppService.mainApp.unregister()
                print("Settings: Unregistered from launch at login")
            }
        } catch {
            print("Settings: Failed to update launch at login: \(error)")
        }
    }

    /// Sync launch at login state with system (call on app launch)
    func syncLaunchAtLogin() {
        let status = SMAppService.mainApp.status
        launchAtLogin = (status == .enabled)
    }
}
