//
//  GlobalKeyMonitor.swift
//  Shout
//
//  Created by Claude on 1/11/26.
//

import CoreGraphics
import Cocoa

/// Monitors global keyboard events to detect right Command key presses.
/// Uses CGEventTap with `.listenOnly` option which requires Input Monitoring permission.
class GlobalKeyMonitor {

    // MARK: - Key Codes

    /// Right Command key code (0x36 = 54)
    static let rightCommandKeyCode: UInt16 = 0x36

    /// Left Command key code (0x37 = 55) - for reference, not used
    static let leftCommandKeyCode: UInt16 = 0x37

    // MARK: - State

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isRightCommandPressed = false

    // MARK: - Callbacks

    /// Called when right Command key is pressed down
    var onKeyDown: (() -> Void)?

    /// Called when right Command key is released
    var onKeyUp: (() -> Void)?

    // MARK: - Lifecycle

    deinit {
        stop()
    }

    // MARK: - Public Methods

    /// Start monitoring for right Command key events.
    /// Returns true if monitoring started successfully, false if permission denied.
    func start() -> Bool {
        // Don't start twice
        guard eventTap == nil else { return true }

        // Monitor flagsChanged events (modifier key presses/releases)
        let eventMask = CGEventMask(1 << CGEventType.flagsChanged.rawValue)

        // Create event tap
        // - .cgSessionEventTap: Monitor events for the current user session
        // - .headInsertEventTap: Insert at the head of the event chain
        // - .listenOnly: Only observe events, don't modify them (works with Input Monitoring permission)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: { proxy, type, event, userInfo -> Unmanaged<CGEvent>? in
                // Get reference to self from userInfo
                guard let userInfo = userInfo else {
                    return Unmanaged.passUnretained(event)
                }
                let monitor = Unmanaged<GlobalKeyMonitor>.fromOpaque(userInfo).takeUnretainedValue()
                return monitor.handleEvent(type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            // Failed to create tap - permission denied
            print("GlobalKeyMonitor: Failed to create event tap. Input Monitoring permission required.")
            return false
        }

        self.eventTap = tap

        // Create run loop source and add to main run loop
        self.runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)

        // Enable the tap
        CGEvent.tapEnable(tap: tap, enable: true)

        print("GlobalKeyMonitor: Started monitoring for right Command key")
        return true
    }

    /// Stop monitoring for keyboard events.
    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }

        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }

        runLoopSource = nil
        eventTap = nil
        isRightCommandPressed = false

        print("GlobalKeyMonitor: Stopped monitoring")
    }

    /// Check if monitoring is currently active.
    var isMonitoring: Bool {
        eventTap != nil
    }

    // MARK: - Event Handling

    private func handleEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // Re-enable tap if it was disabled by timeout
        if type == .tapDisabledByTimeout {
            print("GlobalKeyMonitor: Event tap was disabled by timeout, re-enabling...")
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        // Only process flagsChanged events
        guard type == .flagsChanged else {
            return Unmanaged.passUnretained(event)
        }

        // Get the specific key that triggered this event
        let keyCode = UInt16(event.getIntegerValueField(.keyboardEventKeycode))

        // Only care about right Command key
        guard keyCode == GlobalKeyMonitor.rightCommandKeyCode else {
            return Unmanaged.passUnretained(event)
        }

        // Check if Command is currently pressed (either left or right)
        let commandPressed = event.flags.contains(.maskCommand)

        // Detect press/release transitions
        if commandPressed && !isRightCommandPressed {
            // Key was just pressed
            isRightCommandPressed = true
            DispatchQueue.main.async { [weak self] in
                self?.onKeyDown?()
            }
        } else if !commandPressed && isRightCommandPressed {
            // Key was just released
            isRightCommandPressed = false
            DispatchQueue.main.async { [weak self] in
                self?.onKeyUp?()
            }
        }

        return Unmanaged.passUnretained(event)
    }
}
