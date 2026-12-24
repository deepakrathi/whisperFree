//
//  MicrophonePermissionView.swift
//  whisperFree
//

import SwiftUI

/// Blocking screen shown until the user grants microphone access.
/// Explains why the permission is needed before the system prompt appears,
/// and keeps asking if the user returns without granting it.
struct MicrophonePermissionView: View {
    @Environment(MicrophonePermission.self) private var microphone

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: microphone.status == .denied ? "mic.slash.circle.fill" : "mic.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(microphone.status == .denied ? .red : .accentColor)

            Text(title)
                .font(.title2.bold())

            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 8) {
                Label("Your voice is turned into text as you speak.", systemImage: "waveform")
                Label("Audio is only recorded while you're dictating.", systemImage: "record.circle")
                Label("WhisperFree can't work without it.", systemImage: "exclamationmark.triangle")
            }
            .font(.callout)

            actions
        }
        .padding(32)
        .frame(maxWidth: 440)
    }

    private var title: String {
        switch microphone.status {
        case .denied: "Microphone Access Is Still Required"
        default: "WhisperFree Needs Your Microphone"
        }
    }

    private var message: String {
        switch microphone.status {
        case .denied:
            "WhisperFree still doesn't have microphone access, so it can't hear you or transcribe your speech. Turn on whisperFree in System Settings › Privacy & Security › Microphone to continue."
        default:
            "WhisperFree listens to your voice and transcribes it into text. To do that, it needs permission to use your microphone. You'll be asked to allow access on the next step."
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch microphone.status {
        case .undetermined:
            Button("Allow Microphone Access") {
                Task { await microphone.request() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        case .denied:
            VStack(spacing: 8) {
                Button("Open System Settings") {
                    microphone.openSystemSettings()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("I've Turned It On — Check Again") {
                    microphone.refresh()
                }
                .buttonStyle(.link)
            }
        case .granted:
            EmptyView()
        }
    }
}

#Preview {
    MicrophonePermissionView()
        .environment(MicrophonePermission())
}
