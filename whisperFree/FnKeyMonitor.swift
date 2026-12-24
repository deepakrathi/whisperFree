//
//  FnKeyMonitor.swift
//  whisperFree
//

import AppKit
import CoreGraphics
import Observation

/// Watches the fn (🌐) key system-wide using a listen-only event tap.
///
/// Listening to keyboard events outside the app requires the user to grant
/// Input Monitoring in System Settings › Privacy & Security.
@Observable
final class FnKeyMonitor {
    /// Virtual key code of the fn key (`kVK_Function`).
    private static let fnKeyCode: Int64 = 63

    /// Whether the fn key is currently held down.
    private(set) var isPressed = false

    /// Whether the user has granted Input Monitoring.
    private(set) var hasInputMonitoringAccess = CGPreflightListenEventAccess()

    /// Whether the event tap is installed and receiving events. This can be
    /// false even with access granted — macOS often requires a relaunch
    /// after Input Monitoring is turned on.
    private(set) var isListening = false

    /// Called whenever the fn key is pressed (`true`) or released (`false`).
    @ObservationIgnored var onChange: ((Bool) -> Void)?

    @ObservationIgnored private var eventTap: CFMachPort?

    /// Re-checks Input Monitoring access and starts listening when possible.
    func refresh() {
        hasInputMonitoringAccess = CGPreflightListenEventAccess()
        if hasInputMonitoringAccess {
            start()
        }
    }

    /// Asks for Input Monitoring. The first time, macOS shows a prompt that
    /// sends the user to System Settings; after that it does nothing.
    func requestAccess() {
        _ = CGRequestListenEventAccess()
        refresh()
    }

    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Relaunches the app so a newly granted Input Monitoring permission
    /// takes effect.
    func relaunchApp() {
        AppRelauncher.relaunch()
    }

    private func start() {
        guard eventTap == nil else { return }
        // Xcode previews run real app code in a background process; never
        // let them listen for fn, or they'd record alongside the real app.
        guard ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }

        let mask = CGEventMask(1 << CGEventType.flagsChanged.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: fnKeyEventTapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            isListening = false
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        isListening = true
    }

    fileprivate func handle(type: CGEventType, keyCode: Int64, flags: CGEventFlags) {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            // macOS disables taps that stall; turn it back on.
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
        case .flagsChanged:
            guard keyCode == Self.fnKeyCode else { return }
            let pressed = flags.contains(.maskSecondaryFn)
            guard pressed != isPressed else { return }
            isPressed = pressed
            onChange?(pressed)
        default:
            break
        }
    }
}

/// C callback for the event tap. The tap's run loop source is on the main run
/// loop, so this always runs on the main thread.
nonisolated private func fnKeyEventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if let userInfo {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags
        MainActor.assumeIsolated {
            let monitor = Unmanaged<FnKeyMonitor>.fromOpaque(userInfo).takeUnretainedValue()
            monitor.handle(type: type, keyCode: keyCode, flags: flags)
        }
    }
    return Unmanaged.passUnretained(event)
}
