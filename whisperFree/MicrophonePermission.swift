//
//  MicrophonePermission.swift
//  whisperFree
//

import AVFAudio
import AppKit
import Observation

/// Tracks and requests the app's microphone recording permission.
/// Microphone access is mandatory for whisperFree — the app's features stay
/// locked until `isGranted` is true.
@Observable
final class MicrophonePermission {
    enum Status {
        case undetermined
        case granted
        case denied
    }

    private(set) var status: Status = .undetermined

    var isGranted: Bool { status == .granted }

    init() {
        refresh()
    }

    /// Re-reads the current permission from the system (e.g. after the user
    /// changes it in System Settings).
    func refresh() {
        switch AVAudioApplication.shared.recordPermission {
        case .granted: status = .granted
        case .denied: status = .denied
        default: status = .undetermined
        }
    }

    /// Shows the system permission prompt if the user hasn't decided yet.
    func request() async {
        _ = await AVAudioApplication.requestRecordPermission()
        refresh()
    }

    /// Opens the Microphone pane of Privacy & Security in System Settings,
    /// since the system won't prompt again once the user has denied access.
    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }
}
