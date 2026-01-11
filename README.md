# Shout

A macOS menu bar app for push-to-talk voice-to-text. Hold the right Command key to speak, release to transcribe and insert text into any app.

## Requirements

- **macOS 26 (Tahoe)** or later - Uses the new SpeechAnalyzer API for on-device transcription
- **Xcode 26** or later
- **Apple Silicon or Intel Mac** with speech recognition support

## Building

1. Open the project in Xcode:
   ```bash
   open Shout.xcodeproj
   ```

2. Select your development team in Signing & Capabilities (required for permissions)

3. Build and run with `Cmd+R`

Alternatively, build from the command line:
```bash
xcodebuild -scheme Shout -configuration Debug build
```

## Permissions

On first launch, Shout will request the following permissions:

1. **Microphone** - To capture audio for transcription
2. **Speech Recognition** - To use on-device speech-to-text
3. **Input Monitoring** - To detect the right Command key globally
4. **Accessibility** - To insert text into focused applications

All permissions must be granted for full functionality. The app will guide you through the setup process.

## Usage

1. Launch Shout - it appears as a microphone icon in the menu bar
2. Click the icon to see status and settings
3. **Hold the right Command key** to start recording
4. Speak your text
5. **Release the key** to stop recording and insert text

### Options

- **Auto-insert**: When enabled (default), transcribed text is automatically typed into the focused app. When disabled, text is copied to clipboard instead.

## Architecture

- **Menu bar only** - No dock icon, runs entirely from the menu bar
- **On-device transcription** - All speech processing happens locally using Apple's SpeechAnalyzer
- **Non-sandboxed** - Required for Accessibility API access (text insertion)

## Distribution

This app is designed for direct distribution (notarized) rather than the Mac App Store, due to the Accessibility API requirements.

## License

MIT
