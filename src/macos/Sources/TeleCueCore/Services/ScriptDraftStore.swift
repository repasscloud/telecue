import Foundation

/// The script being edited, kept between launches so quitting never loses work.
struct ScriptDraft: Codable, Equatable, Sendable {
    var text: String
    var isMarkdown: Bool
    var hasUnsavedChanges: Bool
    /// Lets the app save back to the script's file after a relaunch, including in the App Sandbox.
    var fileBookmark: Data?
}

public struct ScriptDraftStore {
    private let fileURL: URL

    public init(directory: URL? = nil) {
        let folder = directory ?? URL.applicationSupportDirectory
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? "TeleCue", isDirectory: true)
        fileURL = folder.appendingPathComponent("draft.json")
    }

    func load() -> ScriptDraft? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(ScriptDraft.self, from: data)
    }

    func save(_ draft: ScriptDraft) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try JSONEncoder().encode(draft).write(to: fileURL, options: .atomic)
    }

    public func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

enum ScriptBookmark {
    static func make(for url: URL) -> Data? {
        url.withSecurityScope {
            #if os(macOS)
            // Security-scoped bookmarks need the sandbox entitlement; other builds use a plain one.
            if let data = try? url.bookmarkData(options: .withSecurityScope) {
                return data
            }
            #endif
            return try? url.bookmarkData()
        }
    }

    static func resolve(_ data: Data) -> URL? {
        var isStale = false
        #if os(macOS)
        if let url = try? URL(
            resolvingBookmarkData: data,
            options: [.withSecurityScope, .withoutUI],
            bookmarkDataIsStale: &isStale
        ) {
            return url
        }
        #endif
        return try? URL(resolvingBookmarkData: data, options: .withoutUI, bookmarkDataIsStale: &isStale)
    }
}

extension URL {
    /// Files the user picks live outside the sandbox and are only readable inside this window.
    func withSecurityScope<Result>(_ body: () throws -> Result) rethrows -> Result {
        let isAccessing = startAccessingSecurityScopedResource()
        defer {
            if isAccessing {
                stopAccessingSecurityScopedResource()
            }
        }
        return try body()
    }
}
