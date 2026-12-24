//
//  TextInserter.swift
//  whisperFree
//

import AppKit

/// Puts text into whichever app has focus, at the cursor.
///
/// It borrows the clipboard: saves what you had copied, puts the text on it,
/// presses ⌘V for you, then puts your old clipboard back half a second later.
/// Sending a key press to another app needs Accessibility permission.
enum TextInserter {
    /// Virtual key code of the V key (`kVK_ANSI_V`).
    private static let vKeyCode: CGKeyCode = 9

    /// How long to wait before restoring the clipboard. ⌘V only asks the
    /// other app to paste; it reads the clipboard a moment later. Too short
    /// and it pastes your old content instead of your words.
    private static let restoreDelay: Duration = .milliseconds(500)

    /// One clipboard item: every format it holds (e.g. plain text, rich
    /// text and HTML for the same copied text), each with its raw data.
    private typealias SavedItem = [(type: NSPasteboard.PasteboardType, data: Data)]

    /// What you had copied before we borrowed the clipboard. Kept until it's
    /// restored, so a second dictation inside the half second doesn't save
    /// the first dictation as your "original" clipboard.
    private static var savedClipboard: [SavedItem]?

    /// The clipboard's change number right after we last put text on it.
    private static var ourChangeCount = 0

    /// The pending "put it back" job, so a newer dictation can replace it.
    private static var restoreTask: Task<Void, Never>?

    static func paste(_ text: String) {
        let clipboard = NSPasteboard.general

        // saved = a copy of everything on the clipboard.
        // Skip this if a restore is still pending and the clipboard still
        // holds our previous dictation: the real original is already saved.
        // If you copied something new since then, save that instead.
        if savedClipboard == nil || clipboard.changeCount != ourChangeCount {
            savedClipboard = snapshot(of: clipboard)
        }

        // Clear the clipboard, put the dictated text on it, note the number.
        clipboard.clearContents()
        clipboard.setString(text, forType: .string)
        ourChangeCount = clipboard.changeCount

        // Press ⌘V.
        pressCommandV()

        // Wait, then restore, unless you copied something new meanwhile.
        restoreTask?.cancel()  // a newer paste takes over the pending restore
        restoreTask = Task {
            try? await Task.sleep(for: restoreDelay)  // pauses only this job
            guard !Task.isCancelled else { return }
            if clipboard.changeCount == ourChangeCount, let saved = savedClipboard {
                restore(saved, to: clipboard)
            }
            // Otherwise do nothing: you copied something new, keep it.
            savedClipboard = nil
            restoreTask = nil
        }
    }

    /// Whisper returns things like "[BLANK_AUDIO]" or "(silence)" when it
    /// hears no words. Those shouldn't be pasted.
    static func isSpeech(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        let isTag = (text.hasPrefix("[") && text.hasSuffix("]"))
            || (text.hasPrefix("(") && text.hasSuffix(")"))
        return !isTag
    }

    // MARK: - Helpers

    /// Presses and releases ⌘V, as if you typed it.
    private static func pressCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: isDown)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }

    /// Copies every item on the clipboard, in every format it has. We copy
    /// the raw data because the clipboard's own item objects become invalid
    /// as soon as it's cleared.
    private static func snapshot(of clipboard: NSPasteboard) -> [SavedItem] {
        (clipboard.pasteboardItems ?? []).map { item in
            item.types.compactMap { type in
                item.data(forType: type).map { (type: type, data: $0) }
            }
        }
    }

    /// Clears the clipboard and puts the saved items back. If nothing was
    /// copied before, this just leaves the clipboard empty.
    private static func restore(_ saved: [SavedItem], to clipboard: NSPasteboard) {
        clipboard.clearContents()
        let items = saved.map { formats in
            let item = NSPasteboardItem()
            for format in formats {
                item.setData(format.data, forType: format.type)
            }
            return item
        }
        if !items.isEmpty {
            clipboard.writeObjects(items)
        }
    }
}
