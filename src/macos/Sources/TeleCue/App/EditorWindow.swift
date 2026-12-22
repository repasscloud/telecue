import AppKit
import SwiftUI

/// Brings the editor back when it was closed, or when a file launched the app without a window.
@MainActor
enum EditorWindow {
    static let id = "editor"
    /// Set by the menu commands, which exist even when no window does.
    static var openWindow: OpenWindowAction?

    static func show() {
        let existing = NSApp.windows.first { window in
            window.identifier?.rawValue.hasPrefix(id) == true && (window.isVisible || window.isMiniaturized)
        }
        if let existing {
            existing.makeKeyAndOrderFront(nil)
        } else {
            openWindow?(id: id)
        }
    }
}
