//
//  whisperFreeApp.swift
//  whisperFree
//
//  Created by Deepak Rathi on 22/12/26.
//

import ApplicationServices
import SwiftUI

@main
struct whisperFreeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var dictation = DictationController.shared

    init() {
        SingleInstanceGuard.claim()

        // Accessibility lets whisperFree press ⌘V in other apps to paste
        // your words. The first time, this shows the macOS prompt that
        // sends you to System Settings › Privacy & Security › Accessibility.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        print("♿ Accessibility:", AXIsProcessTrustedWithOptions(options))
    }

    var body: some Scene {
        Window("whisperFree", id: "main") {
            Group {
                // Setup is sequential and mandatory: microphone first, then
                // the fn key. The main content stays locked until both pass.
                if !dictation.microphone.isGranted {
                    MicrophonePermissionView()
                } else if !dictation.fnKey.isListening || !dictation.hasCompletedFnKeySetup {
                    FnKeySetupView()
                } else {
                    ContentView()
                }
            }
            .environment(dictation)
            .environment(dictation.microphone)
            .task { await dictation.monitorAppActivation() }
        }
        .commands {
            // Adds "Restart whisperFree ⌘R" to the app menu, just above Quit.
            CommandGroup(before: .appTermination) {
                Button("Restart whisperFree") {
                    AppRelauncher.relaunch()
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }

        MenuBarExtra("whisperFree", systemImage: menuBarIcon) {
            MenuBarView()
                .environment(dictation)
                .environment(dictation.microphone)
                .onAppear { dictation.microphone.refresh() }
        }
    }

    /// Reflects recording and setup state in the menu bar icon.
    private var menuBarIcon: String {
        if dictation.recorder.isRecording {
            "waveform.circle.fill"
        } else if dictation.isReady {
            "mic.fill"
        } else {
            "mic.slash"
        }
    }
}
