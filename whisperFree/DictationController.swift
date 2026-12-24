//
//  DictationController.swift
//  whisperFree
//

import AppKit
import Observation

/// Ties permissions, the fn key, and the recorder together:
/// holding fn records audio, releasing it stops.
@Observable
final class DictationController {
    private static let fnSetupKey = "hasCompletedFnKeySetup"

    /// The app's single controller. Using one shared instance guarantees only
    /// one fn key event tap per process, even if SwiftUI re-creates the App
    /// struct. (Previews create their own throwaway instances.)
    static let shared = DictationController()

    let microphone = MicrophonePermission()
    let fnKey = FnKeyMonitor()
    let recorder = AudioRecorder()

    /// Set once the user has confirmed the fn key works on the setup screen.
    var hasCompletedFnKeySetup = UserDefaults.standard.bool(forKey: DictationController.fnSetupKey) {
        didSet { UserDefaults.standard.set(hasCompletedFnKeySetup, forKey: Self.fnSetupKey) }
    }

    /// True when everything needed for hold-to-record is in place.
    var isReady: Bool {
        microphone.isGranted && fnKey.isListening && hasCompletedFnKeySetup
    }

    init() {
        fnKey.onChange = { [weak self] pressed in
            self?.fnKeyChanged(pressed)
        }
        fnKey.refresh()
    }

    /// Re-checks both permissions whenever the app becomes active, so that
    /// returning from System Settings immediately updates the UI.
    func monitorAppActivation() async {
        for await _ in NotificationCenter.default.notifications(named: NSApplication.didBecomeActiveNotification) {
            microphone.refresh()
            fnKey.refresh()
        }
    }

    private func fnKeyChanged(_ pressed: Bool) {
        if pressed {
            guard isReady else { return }
            recorder.start()
        } else {
            guard let url = recorder.stop() else { return }
            // Transcribe off the main thread so the app never freezes.
            Task {
                let text = await Transcriber.shared.transcribe(url)
                print("📝", text ?? "(could not transcribe)")
                if let text, TextInserter.isSpeech(text) {
                    TextInserter.paste(text)
                }
            }
        }
    }
}
