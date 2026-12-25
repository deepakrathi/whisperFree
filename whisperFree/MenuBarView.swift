//
//  MenuBarView.swift
//  whisperFree
//

import SwiftUI

/// Content shown when the user clicks the whisperFree menu bar icon.
struct MenuBarView: View {
    @Environment(DictationController.self) private var dictation
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if dictation.recorder.isRecording {
            Label("Recording…", systemImage: "record.circle.fill")
        } else if dictation.isReady {
            Label("Hold fn to record", systemImage: "checkmark.circle")
            if let message = dictation.lastCommandMessage {
                Text("Jarvis: \(message)")
            }
        } else {
            // Setup isn't finished (microphone or fn key), so route the user
            // to the setup screens in the main window.
            Text(dictation.microphone.isGranted ? "fn key setup required" : "Microphone access required")
            Button("Finish Setup…") {
                openWindow(id: "main")
                NSApplication.shared.activate()
            }
        }

        Divider()

        Button("Restart WhisperFree") {
            AppRelauncher.relaunch()
        }
        .keyboardShortcut("r")

        Button("Quit WhisperFree") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
