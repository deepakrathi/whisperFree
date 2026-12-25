//
//  CommandParser.swift
//  whisperFree
//

import Foundation

/// Something Jarvis knows how to do.
enum JarvisCommand {
    /// Launch (or bring forward) an installed app.
    case openApp(name: String, url: URL)
    /// Open a website, in a specific browser if one was named.
    case openWebsite(URL, browser: (name: String, url: URL)?)
    /// Open a folder in Finder.
    case openFolder(name: String, url: URL)
}

/// Turns transcribed text into a `JarvisCommand`.
///
///     "Jarvis, open Slack."               → open the Slack app
///     "Jarvis open GitHub in Chrome"      → github.com in Google Chrome
///     "Jarvis, open downloads"            → ~/Downloads in Finder
///     "Jarvis, search for swift actors"   → a Google search
///     "I built Jarvis last year"          → nil (not a command: paste it)
enum CommandParser {
    /// What came back from parsing.
    enum Result {
        /// The text didn't start with "Jarvis": treat it as normal dictation.
        case notACommand
        /// It started with "Jarvis" and we know what to do.
        case command(JarvisCommand)
        /// It started with "Jarvis" but we couldn't work out the rest.
        case notUnderstood(String)
    }

    // MARK: - Words we listen for

    /// "Jarvis" plus close mishearings Whisper sometimes writes. Real names
    /// like "Travis" are deliberately left out, so a message to Travis is
    /// never treated as a command.
    private static let wakeWords: Set<String> = ["jarvis", "jervis", "jarvus", "jarvas", "jarves", "javis", "darvis"]

    /// Words that mean "open", stripped from the start of the command.
    private static let openVerbs = ["open up", "go to", "open", "launch", "start", "show", "run"]

    /// Words that mean "search the web for".
    private static let searchVerbs = ["search for", "search", "google", "look up"]

    /// Spoken names for websites. Add your own here.
    private static let websites: [String: String] = [
        "github": "https://github.com",
        "gmail": "https://mail.google.com",
        "google": "https://www.google.com",
        "youtube": "https://www.youtube.com",
        "chatgpt": "https://chatgpt.com",
        "chat gpt": "https://chatgpt.com",
        "claude": "https://claude.ai",
        "linkedin": "https://www.linkedin.com",
        "stack overflow": "https://stackoverflow.com",
        "google drive": "https://drive.google.com",
        "google calendar": "https://calendar.google.com",
        "calendar": "https://calendar.google.com",
        "jira": "https://www.atlassian.com/software/jira",
    ]

    /// Spoken names that differ from the app's real name. Add your own here.
    private static let appAliases: [String: String] = [
        "chrome": "google chrome",
        "vs code": "visual studio code",
        "vscode": "visual studio code",
        "code": "visual studio code",
        "settings": "system settings",
    ]

    /// Spoken names for folders, opened in Finder.
    private static let folders: [String: URL] = {
        let fm = FileManager.default
        let home = URL.homeDirectory
        return [
            "home": home,
            "home folder": home,
            "downloads": URL.downloadsDirectory,
            "documents": URL.documentsDirectory,
            "desktop": URL.desktopDirectory,
            "applications": URL(filePath: "/Applications"),
            "recordings": AudioRecorder.recordingsDirectory,
            "pictures": fm.urls(for: .picturesDirectory, in: .userDomainMask).first ?? home,
        ]
    }()

    // MARK: - Parsing

    static func parse(_ text: String) -> Result {
        var words = normalize(text).split(separator: " ").map(String.init)

        // Step 1: is the first word "Jarvis"? Also allow "Hey Jarvis".
        if words.first == "hey" { words.removeFirst() }
        guard let first = words.first, wakeWords.contains(first) else { return .notACommand }
        let command = words.dropFirst().joined(separator: " ")
        guard !command.isEmpty else { return .notUnderstood(text) }

        // Step 2: work out what the rest means.
        if let action = understand(command) {
            return .command(action)
        }
        return .notUnderstood(command)
    }

    private static func understand(_ command: String) -> JarvisCommand? {
        // "search for swift actors" → Google search.
        if let query = strip(prefixes: searchVerbs, from: command), !query.isEmpty,
           let url = googleSearchURL(query) {
            return .openWebsite(url, browser: nil)
        }

        let target = strip(prefixes: openVerbs, from: command) ?? command

        // "github in chrome" / "github on safari": a website in a browser.
        for separator in [" in ", " on ", " using ", " with "] {
            if let range = target.range(of: separator, options: .backwards) {
                let site = String(target[..<range.lowerBound])
                let appName = String(target[range.upperBound...])
                if let siteURL = website(named: site), let browser = AppFinder.find(appName) {
                    return .openWebsite(siteURL, browser: browser)
                }
            }
        }

        // A folder: "downloads", "desktop", "home".
        if let folder = folders[target] {
            return .openFolder(name: target, url: folder)
        }

        // An app with exactly that name: "slack", "android studio", "finder".
        let appName = appAliases[target] ?? target
        if let app = AppFinder.find(appName, exactOnly: true) {
            return .openApp(name: app.name, url: app.url)
        }

        // A website: "github", or anything that looks like "example.com".
        if let url = website(named: target) {
            return .openWebsite(url, browser: nil)
        }

        // Finally, a close app match, for names Whisper misheard a little.
        if let app = AppFinder.find(appName) {
            return .openApp(name: app.name, url: app.url)
        }
        return nil
    }

    // MARK: - Helpers

    /// Lowercases, turns "dot com" into ".com", and drops punctuation, so
    /// "Jarvis, open GitHub." and "jarvis open github" read the same.
    static func normalize(_ text: String) -> String {
        var s = text.lowercased().replacingOccurrences(of: " dot ", with: ".")
        s = String(s.map { $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" ? $0 : " " })
        return s.split(separator: " ")
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".-")) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Removes the first matching phrase from the start, or returns nil.
    private static func strip(prefixes: [String], from text: String) -> String? {
        for prefix in prefixes where text == prefix || text.hasPrefix(prefix + " ") {
            var rest = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespaces)
            if rest.hasPrefix("the ") { rest.removeFirst(4) }
            return rest
        }
        return nil
    }

    /// A known site name, or a spoken address such as "github.com".
    private static func website(named name: String) -> URL? {
        if let known = websites[name] { return URL(string: known) }
        let compact = name.replacingOccurrences(of: " ", with: "")
        if compact.contains("."), compact.first?.isLetter == true, compact.last?.isLetter == true {
            return URL(string: "https://\(compact)")
        }
        return nil
    }

    private static func googleSearchURL(_ query: String) -> URL? {
        var components = URLComponents(string: "https://www.google.com/search")
        components?.queryItems = [URLQueryItem(name: "q", value: query)]
        return components?.url
    }
}

/// Finds installed apps by their spoken name.
enum AppFinder {
    /// Folders macOS keeps apps in.
    private static let searchFolders: [URL] = [
        URL(filePath: "/Applications"),
        URL(filePath: "/Applications/Utilities"),
        URL(filePath: "/System/Applications"),
        URL(filePath: "/System/Applications/Utilities"),
        URL(filePath: "/System/Library/CoreServices"),  // Finder lives here
        URL.homeDirectory.appending(path: "Applications"),
    ]

    /// Every installed app, as (lowercased name, location). Read fresh each
    /// time so newly installed apps are found without restarting.
    private static func installedApps() -> [(name: String, url: URL)] {
        searchFolders.flatMap { folder in
            let items = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            return items
                .filter { $0.pathExtension == "app" }
                .map { (name: $0.deletingPathExtension().lastPathComponent.lowercased(), url: $0) }
        }
    }

    /// Looks for an app. `exactOnly` means the whole name must match
    /// ("slack" → Slack). Otherwise it also accepts:
    /// - every spoken word appears in the app's name ("chrome" → Google Chrome)
    /// - a near spelling, at most 2 letters off ("andriod studio")
    static func find(_ spoken: String, exactOnly: Bool = false) -> (name: String, url: URL)? {
        let apps = installedApps()
        let squash = { (s: String) in s.replacingOccurrences(of: " ", with: "") }

        if let app = apps.first(where: { $0.name == spoken || squash($0.name) == squash(spoken) }) {
            return display(app)
        }
        guard !exactOnly else { return nil }

        let spokenWords = Set(spoken.split(separator: " "))
        let containing = apps
            .filter { spokenWords.isSubset(of: Set($0.name.split(separator: " "))) }
            .min { $0.name.count < $1.name.count }
        if let containing { return display(containing) }

        guard spoken.count >= 5 else { return nil }  // too short to guess safely
        let close = apps
            .map { (app: $0, distance: editDistance(squash($0.name), squash(spoken))) }
            .filter { $0.distance <= 2 }
            .min { $0.distance < $1.distance }
        return close.map { display($0.app) }
    }

    /// Uses the app's real name, with its capitals, for messages.
    private static func display(_ app: (name: String, url: URL)) -> (name: String, url: URL) {
        (name: app.url.deletingPathExtension().lastPathComponent, url: app.url)
    }

    /// How many single-letter edits turn one word into the other.
    private static func editDistance(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        guard !a.isEmpty else { return b.count }
        guard !b.isEmpty else { return a.count }
        var previous = Array(0...b.count)
        for i in 1...a.count {
            var current = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count {
                current[j] = a[i - 1] == b[j - 1]
                    ? previous[j - 1]
                    : 1 + min(previous[j - 1], previous[j], current[j - 1])
            }
            previous = current
        }
        return previous[b.count]
    }
}
