import AppKit
import SwiftUI
import TeleCueCore

@main
struct TeleCueApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    private var model: TeleCueModel { appDelegate.model }

    var body: some Scene {
        WindowGroup("TeleCue", id: EditorWindow.id) {
            EditorView(model: model)
                .frame(minWidth: 620, minHeight: 420)
        }
        // Opened files go to the app delegate instead of spawning another editor window.
        .handlesExternalEvents(matching: [])
        .defaultSize(width: 900, height: 650)
        .commands {
            TeleCueCommands(model: model)
        }

        Settings {
            SettingsView(model: model)
        }
    }
}

private struct TeleCueCommands: Commands {
    let model: TeleCueModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        let _ = EditorWindow.openWindow = openWindow

        CommandGroup(replacing: .newItem) {
            Button("New Script") {
                ScriptFileCommands.newScript(for: model)
            }
            .keyboardShortcut("n", modifiers: .command)

            Button("Open Script…") {
                ScriptFileCommands.open(for: model)
            }
            .keyboardShortcut("o", modifiers: .command)

            Menu("Open Recent") {
                ForEach(RecentScripts.shared.urls, id: \.self) { url in
                    Button(url.lastPathComponent) {
                        ScriptFileCommands.open(url, for: model)
                    }
                }
                Divider()
                Button("Clear Menu") {
                    RecentScripts.shared.clear()
                }
                .disabled(RecentScripts.shared.urls.isEmpty)
            }

            Divider()

            Button("Open Prompter") {
                PrompterWindowController.shared.show(model: model)
            }
            .keyboardShortcut("p", modifiers: [.command, .shift])
        }

        CommandGroup(replacing: .saveItem) {
            Button("Save") {
                ScriptFileCommands.save(model)
            }
            .keyboardShortcut("s", modifiers: .command)
            .disabled(!model.hasUnsavedChanges)

            Button("Save As…") {
                ScriptFileCommands.saveAs(model)
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
            .disabled(model.script.isEmpty)
        }

        CommandMenu("Prompter") {
            Button(model.isPlaying ? "Pause" : "Play") {
                PrompterWindowController.shared.togglePlayback(model: model)
            }

            Button("Restart") {
                model.restart()
            }

            Divider()

            Button("Increase WPM") {
                model.adjustWPM(by: 5)
            }
            .keyboardShortcut(.upArrow, modifiers: .option)

            Button("Decrease WPM") {
                model.adjustWPM(by: -5)
            }
            .keyboardShortcut(.downArrow, modifiers: .option)

            Button("Increase Font Size") {
                model.adjustFontSize(by: 2)
            }
            .keyboardShortcut("+", modifiers: .command)

            Button("Decrease Font Size") {
                model.adjustFontSize(by: -2)
            }
            .keyboardShortcut("-", modifiers: .command)

            Button("Increase Line Spacing") {
                model.adjustLineSpacing(by: 2)
            }

            Button("Decrease Line Spacing") {
                model.adjustLineSpacing(by: -2)
            }

            Divider()

            Button(model.settings.focusEnabled ? "Hide Focus Guide" : "Show Focus Guide") {
                model.toggleFocus()
            }

            Button(model.settings.mirrorEnabled ? "Disable Mirror" : "Enable Mirror") {
                model.toggleMirror()
            }

            Button("Toggle Presentation Mode") {
                PrompterWindowController.shared.togglePresentation(model: model)
            }
        }

        CommandGroup(replacing: .help) {
            Button("TeleCue Help") {
                NSWorkspace.shared.open(TeleCueLinks.support)
            }

            Button("Privacy Policy") {
                NSWorkspace.shared.open(TeleCueLinks.privacy)
            }
        }
    }
}
