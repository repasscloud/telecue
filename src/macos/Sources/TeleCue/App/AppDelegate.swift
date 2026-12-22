import AppKit
import TeleCueCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = TeleCueModel(draftStore: ScriptDraftStore())

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
    }

    /// Scripts opened from Finder, the Dock or the Open Recent list in the Dock menu.
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first(where: \.isFileURL) else { return }
        // At launch, this arrives before the menus and window exist.
        DispatchQueue.main.async { [model] in
            ScriptFileCommands.open(url, for: model)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.saveDraft()
    }
}
