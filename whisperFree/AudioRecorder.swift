//
//  AudioRecorder.swift
//  whisperFree
//

import AVFAudio
import Foundation
import Observation

/// Records microphone audio to a WAV file while `start()`…`stop()` is active,
/// and keeps a list of all saved recordings.
/// Audio is saved as 16 kHz mono 16-bit PCM, the format Whisper models expect.
@Observable
final class AudioRecorder {
    /// A saved recording on disk.
    struct Recording: Identifiable, Hashable {
        let url: URL
        let date: Date
        let duration: TimeInterval

        var id: URL { url }
    }

    private(set) var isRecording = false
    private(set) var lastError: String?

    /// All saved recordings, newest first.
    private(set) var recordings: [Recording] = []

    @ObservationIgnored private var recorder: AVAudioRecorder?

    private static let settings: [String: Any] = [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: 16_000,
        AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
    ]

    /// Recordings go in ~/whisperFree/Recordings, in your home folder. Unlike
    /// Documents, it isn't synced to iCloud and macOS doesn't ask permission.
    /// The app never deletes them; that's up to you.
    static let recordingsDirectory = URL.homeDirectory
        .appending(path: "whisperFree/Recordings", directoryHint: .isDirectory)

    /// The recordings folder written with ~ for your home folder, for display.
    static var recordingsDirectoryDisplayPath: String {
        (recordingsDirectory.path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath
    }

    init() {
        loadRecordings()
    }

    func start() {
        guard !isRecording else { return }
        do {
            let recorder = try AVAudioRecorder(url: try Self.newRecordingURL(), settings: Self.settings)
            guard recorder.record() else {
                lastError = "Couldn't start recording."
                return
            }
            self.recorder = recorder
            isRecording = true
            lastError = nil
        } catch {
            // Show where it tried to save, instead of failing silently.
            lastError = "Couldn't save to \(Self.recordingsDirectoryDisplayPath): \(error.localizedDescription)"
        }
    }

    /// Stops recording and returns the saved WAV file, or nil if nothing
    /// was recording. `AVAudioRecorder.stop()` finishes writing the file
    /// before it returns, so the file is complete and ready to read.
    @discardableResult
    func stop() -> URL? {
        guard let recorder else { return nil }
        let url = recorder.url
        recorder.stop()
        self.recorder = nil
        isRecording = false
        loadRecordings()
        return url
    }

    /// Reads every WAV file in the recordings folder, sorted newest first.
    func loadRecordings() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: Self.recordingsDirectory,
            includingPropertiesForKeys: [.creationDateKey],
            options: .skipsHiddenFiles
        )) ?? []

        recordings = urls
            .filter { $0.pathExtension.lowercased() == "wav" }
            .map { url in
                let date = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
                return Recording(url: url, date: date, duration: Self.duration(of: url))
            }
            .sorted { $0.date > $1.date }
    }

    private static func duration(of url: URL) -> TimeInterval {
        guard let file = try? AVAudioFile(forReading: url) else { return 0 }
        return Double(file.length) / file.processingFormat.sampleRate
    }

    private static func newRecordingURL() throws -> URL {
        try FileManager.default.createDirectory(at: recordingsDirectory, withIntermediateDirectories: true)
        // Milliseconds so two quick recordings within the same second don't
        // overwrite each other.
        let timestamp = Int(Date.now.timeIntervalSince1970 * 1000)
        return recordingsDirectory.appending(path: "recording-\(timestamp).wav")
    }
}
