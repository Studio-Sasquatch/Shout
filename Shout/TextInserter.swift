//
//  TextInserter.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import AppKit
import Carbon.HIToolbox

/// Inserts text into the currently focused application using the system pasteboard
/// and simulated keyboard events.
@MainActor
class TextInserter {

    // MARK: - Properties

    /// Whether to restore the clipboard after insertion
    var restoreClipboard = true

    /// Delay before pasting (allows focus to settle)
    var prePasteDelay: TimeInterval = 0.05

    /// Delay before restoring clipboard
    var clipboardRestoreDelay: TimeInterval = 0.1

    // MARK: - Public Methods

    /// Insert text into the currently focused text field.
    /// Uses clipboard + Cmd+V approach for reliability across all apps.
    /// - Parameter text: The text to insert
    /// - Returns: true if insertion was attempted, false if accessibility is not available
    @discardableResult
    func insert(_ text: String) async -> Bool {
        guard !text.isEmpty else { return false }

        // Check accessibility permission
        guard AXIsProcessTrusted() else {
            print("TextInserter: Accessibility permission not granted")
            return false
        }

        // Save current clipboard contents
        let savedClipboard = restoreClipboard ? saveClipboard() : nil

        // Put our text on the clipboard
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        // Small delay to ensure focus is on the target app
        try? await Task.sleep(for: .seconds(prePasteDelay))

        // Simulate Cmd+V to paste
        simulatePaste()

        // Restore clipboard after a delay if requested
        if let saved = savedClipboard {
            try? await Task.sleep(for: .seconds(clipboardRestoreDelay))
            restoreClipboard(from: saved)
        }

        print("TextInserter: Inserted \(text.count) characters")
        return true
    }

    /// Insert text using keyboard event simulation (character by character).
    /// Slower but doesn't touch the clipboard.
    /// - Parameter text: The text to insert
    /// - Returns: true if insertion was attempted
    @discardableResult
    func insertViaKeyEvents(_ text: String) async -> Bool {
        guard !text.isEmpty else { return false }

        guard AXIsProcessTrusted() else {
            print("TextInserter: Accessibility permission not granted")
            return false
        }

        // Small delay to ensure focus
        try? await Task.sleep(for: .seconds(prePasteDelay))

        // Type each character
        for character in text {
            typeCharacter(character)
            // Tiny delay between characters for reliability
            try? await Task.sleep(for: .milliseconds(5))
        }

        print("TextInserter: Typed \(text.count) characters via key events")
        return true
    }

    // MARK: - Keyboard Simulation

    private func simulatePaste() {
        // Create key down event for Cmd+V
        let source = CGEventSource(stateID: .hidSystemState)

        // V key is keycode 9
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true)
        keyDown?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)

        // Key up
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false)
        keyUp?.flags = .maskCommand
        keyUp?.post(tap: .cghidEventTap)
    }

    private func typeCharacter(_ character: Character) {
        let source = CGEventSource(stateID: .hidSystemState)

        // Use Unicode input for arbitrary characters
        let utf16 = Array(String(character).utf16)

        // Create a key event and set its Unicode string
        if let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true) {
            event.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
            event.post(tap: .cghidEventTap)
        }

        // Key up
        if let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false) {
            event.post(tap: .cghidEventTap)
        }
    }

    // MARK: - Clipboard Management

    private struct ClipboardContents {
        let items: [NSPasteboardItem]
    }

    private func saveClipboard() -> ClipboardContents? {
        let pasteboard = NSPasteboard.general

        guard let items = pasteboard.pasteboardItems, !items.isEmpty else {
            return nil
        }

        // Deep copy the items
        var copiedItems: [NSPasteboardItem] = []

        for item in items {
            let newItem = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) {
                    newItem.setData(data, forType: type)
                }
            }
            copiedItems.append(newItem)
        }

        return ClipboardContents(items: copiedItems)
    }

    private func restoreClipboard(from saved: ClipboardContents) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects(saved.items)
    }
}
