import SwiftUI
import TeleCueCore

struct EditorView: View {
    @Bindable var model: TeleCueModel

    var body: some View {
        VStack(spacing: 0) {
            editor
            Divider()
            footer
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .navigationTitle(model.scriptName)
        .navigationSubtitle(model.hasUnsavedChanges ? "Edited" : "")
        .toolbar { toolbar }
        .alert(
            model.alertTitle,
            isPresented: Binding(
                get: { model.alertMessage != nil },
                set: { if !$0 { model.dismissAlert() } }
            )
        ) {
            Button("OK", role: .cancel) {
                model.dismissAlert()
            }
        } message: {
            Text(model.alertMessage ?? "")
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup {
            Button("Open", systemImage: "doc") {
                ScriptFileCommands.open(for: model)
            }
            .help("Open a script")

            Button("Clear", systemImage: "trash") {
                ScriptFileCommands.newScript(for: model)
            }
            .help("Clear the script")
            .disabled(model.script.isEmpty)
        }

        ToolbarItem {
            Button(
                model.isPlaying ? "Pause" : "Play",
                systemImage: model.isPlaying ? "pause.fill" : "play.fill"
            ) {
                PrompterWindowController.shared.togglePlayback(model: model)
            }
            .help(model.isPlaying ? "Pause the prompter" : "Play in the prompter")
            .disabled(model.wordCount == 0)
        }
    }

    private var editor: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $model.script)
                .font(.system(size: 18, weight: .regular, design: .rounded))
                .lineSpacing(5)
                .scrollContentBackground(.hidden)
                .padding(14)
                .accessibilityLabel("Script editor")

            if model.script.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Paste or write your script here")
                        .font(.system(.title3, design: .rounded, weight: .medium))
                    Text("You can also open a UTF-8 .txt or Markdown file.")
                        .font(.callout)
                }
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 34)
                .padding(.vertical, 32)
                .allowsHitTesting(false)
            }
        }
        .background(Color(nsColor: .textBackgroundColor))
    }

    private var footer: some View {
        HStack(spacing: 16) {
            ScriptStatusView(
                wordCount: model.wordCount,
                duration: model.formattedDuration,
                wordsPerMinute: model.settings.wordsPerMinute
            )

            Spacer()

            WPMControl(model: model)

            Button("Open Prompter", systemImage: "rectangle.on.rectangle") {
                PrompterWindowController.shared.show(model: model)
            }
            .buttonStyle(.borderedProminent)
            .tint(TeleCueTheme.action)
            .controlSize(.large)
            .disabled(model.wordCount == 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}
