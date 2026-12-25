//
//  ContentView.swift
//  whisperFree
//
//  Created by Deepak Rathi on 22/12/26.
//

import SwiftUI

/// Main screen once setup is done: shows the fn key, recording state, and
/// the list of saved recordings.
struct ContentView: View {
    @Environment(DictationController.self) private var dictation

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(24)

            Divider()

            if dictation.recorder.recordings.isEmpty {
                ContentUnavailableView(
                    "No Recordings Yet",
                    systemImage: "waveform",
                    description: Text("Hold fn to record your first one.")
                )
                .frame(maxHeight: .infinity)
            } else {
                RecordingsListView(recordings: dictation.recorder.recordings)
            }

            Divider()

            storageFooter
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
        .frame(minWidth: 420, minHeight: 480)
        // Pick up files added or removed outside the app (e.g. in Finder).
        .onAppear { dictation.recorder.loadRecordings() }
    }

    /// Tells you where recordings are kept. They're never deleted
    /// automatically, so you can clean them up whenever you like.
    private var storageFooter: some View {
        HStack(spacing: 8) {
            Image(systemName: "folder")
                .foregroundStyle(.secondary)
            Text("Recordings are saved in \(AudioRecorder.recordingsDirectoryDisplayPath) and are never deleted automatically.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            Spacer()
            Button("Open Folder") {
                let folder = AudioRecorder.recordingsDirectory
                try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                NSWorkspace.shared.open(folder)
            }
            .controlSize(.small)
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            FnKeyCapView(isPressed: dictation.fnKey.isPressed)

            if dictation.recorder.isRecording {
                Label("Recording…", systemImage: "record.circle.fill")
                    .foregroundStyle(.red)
                    .font(.headline)
            } else {
                Text("Hold fn to record. Start with \"Jarvis\" for a command.")
                    .font(.headline)
            }

            if let message = dictation.lastCommandMessage {
                Label(message, systemImage: "sparkles")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if let error = dictation.recorder.lastError {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.callout)
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(DictationController())
}
