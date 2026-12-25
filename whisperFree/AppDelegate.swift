//
//  AppDelegate.swift
//  whisperFree
//

import AppKit

/// Hooks into the app's quit process.
///
/// Every way of quitting (⌘Q, the menu bar's Quit, Restart, or a newer copy
/// taking over via `SingleInstanceGuard`) goes through
/// `NSApplication.terminate`, which asks this delegate first. We use that
/// moment to unload the Whisper model, because whisper.cpp crashes the app
/// on exit if the model is still loaded.
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Longest we'll wait for the model to unload before quitting anyway,
    /// so quitting never hangs.
    private static let shutdownTimeout: Duration = .seconds(3)

    private var isTerminating = false
    private var hasReplied = false

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        // Already quitting (e.g. ⌘Q pressed twice): keep waiting.
        guard !isTerminating else { return .terminateLater }
        isTerminating = true

        // Unload the model. This waits for a running transcription to end.
        Task {
            await Transcriber.shared.shutdown()
            finishTerminating(sender)
        }
        // Safety net: quit anyway if that takes too long.
        Task {
            try? await Task.sleep(for: Self.shutdownTimeout)
            finishTerminating(sender)
        }

        // "Not yet": macOS keeps the app alive until we reply below.
        return .terminateLater
    }

    /// Tells macOS it may quit now. Only the first call counts.
    private func finishTerminating(_ sender: NSApplication) {
        guard !hasReplied else { return }
        hasReplied = true
        sender.reply(toApplicationShouldTerminate: true)
    }
}
