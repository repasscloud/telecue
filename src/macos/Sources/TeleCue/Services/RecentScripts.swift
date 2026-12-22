import AppKit
import Observation

/// Mirrors the system's recent documents list so the SwiftUI menu updates with it.
@MainActor
@Observable
final class RecentScripts {
    static let shared = RecentScripts()

    private(set) var urls = NSDocumentController.shared.recentDocumentURLs

    func note(_ url: URL) {
        NSDocumentController.shared.noteNewRecentDocumentURL(url)
        urls = [url] + urls.filter { $0 != url }.prefix(9)
    }

    func clear() {
        NSDocumentController.shared.clearRecentDocuments(nil)
        urls = []
    }
}
