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

## Technology

Shout is built on Apple's latest on-device AI capabilities, embodying the principles of [Resonant Computing](https://resonantcomputing.org/) — software that works *with* you, locally, privately, and without requiring cloud connectivity.

### Speech Recognition: SpeechAnalyzer (macOS 26+)

Apple's new `SpeechAnalyzer` API provides state-of-the-art speech-to-text that runs entirely on-device. Your voice never leaves your Mac.

### Filler Word Cleanup: Foundation Models

When enabled, Shout uses Apple's on-device ~3B parameter language model (the same one powering Apple Intelligence) to intelligently clean up transcriptions — removing filler words like "um", "uh", "like", "you know" while preserving meaning.

Unlike simple regex filters, the model understands context: it knows "I like pizza" should keep "like", but "I was like, um, thinking" should remove it.

### Privacy-First Design

| Feature | Cloud-based alternatives | Shout |
|---------|-------------------------|-------|
| Speech processing | Sent to servers | On-device only |
| AI cleanup | Requires API calls | On-device only |
| Internet required | Yes | No |
| Data retention | Varies by provider | None — your data stays yours |
| Cost | Per-API-call pricing | Free (uses your hardware) |

### Trade-offs

**Pros:**
- Complete privacy — nothing leaves your device
- Works offline
- No API costs or rate limits
- Low latency (no network round-trip)
- No account or subscription required

**Cons:**
- Requires macOS 26+ and Apple Silicon (or supported Intel Mac)
- Filler cleanup requires Apple Intelligence to be enabled
- Model quality depends on Apple's on-device models (can't swap in GPT-4, Claude, etc.)
- First transcription may be slower while the model loads

## Distribution

This app is designed for direct distribution (notarized) rather than the Mac App Store, due to the Accessibility API requirements.

## License

MIT
