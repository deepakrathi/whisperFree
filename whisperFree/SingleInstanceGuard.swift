//
//  SingleInstanceGuard.swift
//  whisperFree
//

import AppKit

/// Ensures only one copy of whisperFree runs at a time.
///
/// Each running copy installs its own fn key listener, so multiple copies
/// (e.g. one from "Restart whisperFree" plus one from Xcode's Run) would each
/// record the same fn press into separate files. On launch, the newest copy
/// broadcasts its process ID and every older copy quits.
enum SingleInstanceGuard {
    private static let instanceLaunched = Notification.Name(
        (Bundle.main.bundleIdentifier ?? "whisperFree") + ".instanceLaunched"
    )
    private static var hasClaimed = false

    static func claim() {
        guard !hasClaimed else { return }
        hasClaimed = true

        // Xcode previews launch the app's entry point too; they must not
        // shut down the real running app.
        guard ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }

        let center = DistributedNotificationCenter.default()
        let ownPID = String(ProcessInfo.processInfo.processIdentifier)

        // Quit when a newer copy announces itself.
        center.addObserver(forName: instanceLaunched, object: nil, queue: .main) { notification in
            guard let pid = notification.object as? String, pid != ownPID else { return }
            MainActor.assumeIsolated {
                NSApplication.shared.terminate(nil)
            }
        }

        // Tell any older copies to quit. Sandboxed apps can't send userInfo
        // over distributed notifications, so the PID goes in `object`.
        center.postNotificationName(instanceLaunched, object: ownPID, userInfo: nil, deliverImmediately: true)
    }
}
