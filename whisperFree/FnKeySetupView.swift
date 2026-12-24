//
//  FnKeySetupView.swift
//  whisperFree
//

import SwiftUI

/// Shown after microphone access is granted. Gets Input Monitoring access,
/// then has the user hold fn so both sides can see the key is detected.
struct FnKeySetupView: View {
    @Environment(DictationController.self) private var dictation
    @State private var hasDetectedPress = false

    private var fnKey: FnKeyMonitor { dictation.fnKey }

    var body: some View {
        VStack(spacing: 20) {
            if !fnKey.hasInputMonitoringAccess {
                inputMonitoringStep
            } else if !fnKey.isListening {
                relaunchStep
            } else {
                keyTestStep
            }
        }
        .padding(32)
        .frame(maxWidth: 440)
    }

    // MARK: - Steps

    private var inputMonitoringStep: some View {
        VStack(spacing: 16) {
            Image(systemName: "keyboard.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Allow WhisperFree to Detect the fn Key")
                .font(.title2.bold())
            Text("To start recording when you hold fn in any app, WhisperFree needs Input Monitoring permission. It only watches the fn key — nothing you type is read or stored.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 8) {
                Button("Allow Input Monitoring") {
                    fnKey.requestAccess()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Open System Settings") {
                    fnKey.openSystemSettings()
                }
                .buttonStyle(.link)
            }
        }
    }

    private var relaunchStep: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.clockwise.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
            Text("Restart WhisperFree")
                .font(.title2.bold())
            Text("Input Monitoring is turned on. macOS needs WhisperFree to restart before it can detect the fn key.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Restart WhisperFree") {
                fnKey.relaunchApp()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private var keyTestStep: some View {
        VStack(spacing: 16) {
            FnKeyCapView(isPressed: fnKey.isPressed)

            Text("Hold the fn Key")
                .font(.title2.bold())
            Text("Press and hold fn on your keyboard. The key above turns blue while you're holding it — that's how WhisperFree will know to record your voice.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Label(
                hasDetectedPress ? "fn key detected" : "Waiting for fn key…",
                systemImage: hasDetectedPress ? "checkmark.circle.fill" : "ellipsis.circle"
            )
            .foregroundStyle(hasDetectedPress ? .green : .secondary)

            Button("Continue") {
                dictation.hasCompletedFnKeySetup = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!hasDetectedPress)
        }
        .onChange(of: fnKey.isPressed) { _, isPressed in
            if isPressed {
                hasDetectedPress = true
            }
        }
    }
}

#Preview {
    FnKeySetupView()
        .environment(DictationController())
}
