import AppKit
import TeleCueCore
import UniformTypeIdentifiers

/// New, Open and Save, with a prompt before anything unsaved is replaced.
@MainActor
enum ScriptFileCommands {
    private static let markdownType = UTType(filenameExtension: "md")
    private static let contentTypes = [
        .plainText,
        markdownType,
        UTType(filenameExtension: "markdown")
    ].compactMap { $0 }

    static func newScript(for model: TeleCueModel) {
        guard confirmReplacingScript(of: model) else { return }
        model.clearScript()
        EditorWindow.show()
    }

    static func open(for model: TeleCueModel) {
        let panel = NSOpenPanel()
        panel.title = "Open a script"
        panel.message = "Choose a UTF-8 plain text or Markdown file."
        panel.prompt = "Open Script"
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = contentTypes

        guard panel.runModal() == .OK, let url = panel.url else { return }
        open(url, for: model)
    }

    static func open(_ url: URL, for model: TeleCueModel) {
        guard confirmReplacingScript(of: model) else { return }
        EditorWindow.show()
        model.loadScript(from: url)
        if model.fileURL == url {
            RecentScripts.shared.note(url)
        }
    }

    @discardableResult
    static func save(_ model: TeleCueModel) -> Bool {
        guard let url = model.fileURL else { return saveAs(model) }
        return model.saveScript(to: url)
    }

    @discardableResult
    static func saveAs(_ model: TeleCueModel) -> Bool {
        let panel = NSSavePanel()
        panel.title = "Save Script"
        // The first type is the default file extension.
        panel.allowedContentTypes = model.scriptFormat == .markdown
            ? [markdownType, .plainText].compactMap { $0 }
            : contentTypes
        panel.allowsOtherFileTypes = false
        if #available(macOS 15, *) {
            panel.showsContentTypes = true
        }
        panel.nameFieldStringValue = model.fileURL?.deletingPathExtension().lastPathComponent ?? "Script"

        guard panel.runModal() == .OK, let url = panel.url, model.saveScript(to: url) else { return false }
        RecentScripts.shared.note(url)
        return true
    }

    private static func confirmReplacingScript(of model: TeleCueModel) -> Bool {
        guard model.hasUnsavedChanges else { return true }

        let alert = NSAlert()
        alert.messageText = "Do you want to save the changes to “\(model.scriptName)”?"
        alert.informativeText = "Your changes will be lost if you don’t save them."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don’t Save").hasDestructiveAction = true

        switch alert.runModal() {
        case .alertFirstButtonReturn: return save(model)
        case .alertThirdButtonReturn: return true
        default: return false
        }
    }
}
