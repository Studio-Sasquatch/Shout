# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Shout is a macOS menu bar push-to-talk voice-to-text app using Apple's SpeechAnalyzer API (macOS 26+). It captures audio when the user holds the right Command key, transcribes speech on-device, and inserts the text into the focused application.

## Build Commands

```bash
# Build from command line
xcodebuild -scheme Shout -configuration Debug build

# Run tests
xcodebuild -scheme Shout -configuration Debug test

# Build for release
xcodebuild -scheme Shout -configuration Release build
```

For development, use Xcode: open `Shout.xcodeproj` and press ⌘R to build and run.

## Testing Permissions

When testing permission flows, the app behaves differently when launched from Xcode vs standalone:
- **From Xcode**: May inherit Xcode's Input Monitoring permission, giving false positives
- **Standalone testing**: Build, copy `Shout.app` from Products to `/Applications`, then launch from Finder

Reset permissions for clean testing:
```bash
tccutil reset All com.yourteam.Shout
```

## Architecture

### State Management
- `AppState` (@Observable): Recording state, transcription text, status messages
- `Settings` (@Observable): Persisted user preferences (UserDefaults), includes launch at login via SMAppService
- `PermissionManager` (@Observable, @MainActor): Permission states and request flows

All are injected into views via SwiftUI's `.environment()` modifier from `ShoutApp`.

### Permission System
Four permissions required in order: Microphone → Speech Recognition → Input Monitoring → Accessibility

Key implementation details:
- **Input Monitoring**: Use `IOHIDCheckAccess(kIOHIDRequestTypeListenEvent)` to check without triggering dialogs. Never use `CGEvent.tapCreate()` for checking—it triggers the system prompt.
- **Accessibility**: Use `AXIsProcessTrusted()` to check, `AXIsProcessTrustedWithOptions` to request
- **Polling**: System Settings permissions require polling since there's no callback when user toggles the switch

### App Configuration
- **Menu bar only**: `LSUIElement = true` in Info.plist (configured via Xcode target Info tab)
- **Non-sandboxed**: Required for Accessibility API text insertion (`com.apple.security.app-sandbox = false`)
- **Distribution**: Direct/notarized only (not Mac App Store compatible due to Accessibility requirements)

## Implemented Components

- **`GlobalKeyMonitor`**: CGEventTap for right Command key detection (keycode 0x36). Uses `.listenOnly` event tap.
- **`AudioManager`**: AVAudioEngine microphone capture. Delivers audio buffers via callback.
- **`TranscriptionManager`** (macOS 26+): SpeechAnalyzer/SpeechTranscriber integration. Creates fresh instances per recording session to avoid "locked worker" crash.
- **`TextInserter`**: Inserts transcribed text into focused apps. Uses clipboard + Cmd+V approach for reliability. Optionally restores clipboard after insertion.
- **`Settings`**: Persisted user preferences using UserDefaults. Includes auto-insert, sound feedback, append newline, and launch at login options.
- **`SoundManager`**: Plays system sounds for audio feedback (start/stop recording, success/error).

### TranscriptionManager Notes

The SpeechTranscriber and SpeechAnalyzer instances get "locked" after use and cannot be reused. The manager creates fresh instances for each recording session in `startTranscription()`. The `isPrepared` flag tracks whether the language model has been downloaded (one-time setup), separate from the per-session instances.

### TextInserter Notes

Two insertion methods available:
1. `insert(_:)` - Clipboard + Cmd+V paste (default, most reliable)
2. `insertViaKeyEvents(_:)` - Character-by-character typing (slower, doesn't touch clipboard)

The clipboard method saves/restores clipboard contents to preserve user's clipboard.
