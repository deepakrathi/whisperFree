//
//  CommandRunner.swift
//  whisperFree
//

import AppKit

/// Carries out a `JarvisCommand` using `NSWorkspace`, the part of macOS
/// that opens apps, files and links. Opening things needs no extra permission.
enum CommandRunner {
    /// Runs the command and returns a short message describing what happened.
    static func run(_ command: JarvisCommand) async -> String {
        let workspace = NSWorkspace.shared
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true  // bring it to the front

        do {
            switch command {
            case let .openApp(name, url):
                // Launches the app, or brings it forward if it's already open.
                _ = try await workspace.openApplication(at: url, configuration: configuration)
                return "Opened \(name)"

            case let .openWebsite(url, browser?):
                // A specific browser was named: "github in chrome".
                _ = try await workspace.open([url], withApplicationAt: browser.url, configuration: configuration)
                return "Opened \(url.host() ?? url.absoluteString) in \(browser.name)"

            case let .openWebsite(url, nil):
                // No browser named: use your default browser.
                guard workspace.open(url) else { return "Couldn't open \(url.absoluteString)" }
                return "Opened \(url.host() ?? url.absoluteString)"

            case let .openFolder(name, url):
                try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                guard workspace.open(url) else { return "Couldn't open \(name)" }
                return "Opened \(name) in Finder"
            }
        } catch {
            return "Couldn't do that: \(error.localizedDescription)"
        }
    }
}
