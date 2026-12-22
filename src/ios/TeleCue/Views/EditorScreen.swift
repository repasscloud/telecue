import SwiftUI
import TeleCueCore

struct EditorScreen: View {
    @Bindable var model: TeleCueModel
    @State private var isImporting = false
    @State private var isPrompting = false
    @State private var importError: String?
    @State private var pendingReplacement: Replacement?
    @Environment(\.openURL) private var openURL
    @FocusState private var editorFocused: Bool

    /// An action that would discard the script on screen.
    private enum Replacement {
        case clear
        case open(URL)
    }

    var body: some View {
        NavigationStack {
            editor
                .navigationTitle(model.fileURL == nil ? "TeleCue" : model.scriptName)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
                .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: ScriptImport.contentTypes
        ) { result in
            switch result {
            case .success(let url):
                request(.open(url))
            case .failure(let error):
                importError = error.localizedDescription
            }
        }
        .onOpenURL { url in
            isPrompting = false
            request(.open(url))
        }
        .confirmationDialog(
            "Replace the current script?",
            isPresented: Binding(
                get: { pendingReplacement != nil },
                set: { if !$0 { pendingReplacement = nil } }
            ),
            titleVisibility: .visible,
            presenting: pendingReplacement
        ) { replacement in
            switch replacement {
            case .clear:
                Button("Clear Script", role: .destructive) { perform(replacement) }
            case .open(let url):
                Button("Open “\(url.lastPathComponent)”", role: .destructive) { perform(replacement) }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Your current text isn’t saved in a file and will be lost.")
        }
        .fullScreenCover(isPresented: $isPrompting) {
            PrompterScreen(model: model)
        }
        .alert(
            model.alertMessage == nil ? "Couldn’t open script" : model.alertTitle,
            isPresented: Binding(
                get: { model.alertMessage != nil || importError != nil },
                set: { if !$0 { dismissAlert() } }
            )
        ) {
            Button("OK", role: .cancel) {
                dismissAlert()
            }
        } message: {
            Text(model.alertMessage ?? importError ?? "The file could not be opened.")
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarLeading) {
            Button("Open", systemImage: "doc") {
                isImporting = true
            }

            Button("Clear", systemImage: "trash") {
                request(.clear)
            }
            .disabled(model.script.isEmpty)
        }

        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis.circle") {
                Button("Help", systemImage: "questionmark.circle") {
                    openURL(TeleCueLinks.support)
                }
                Button("Privacy Policy", systemImage: "hand.raised") {
                    openURL(TeleCueLinks.privacy)
                }
            }
        }

    }

    private var editor: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $model.script)
                .font(.system(.body, design: .rounded))
                .lineSpacing(5)
                .focused($editorFocused)
                .scrollDismissesKeyboard(.interactively)
                .padding(.horizontal, 12)
                .accessibilityLabel("Script editor")

            if model.script.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    Text("Paste or write your script here")
                        .font(.system(.title3, design: .rounded, weight: .medium))
                    Text("You can also open a UTF-8 .txt or Markdown file.")
                        .font(.callout)
                }
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 17)
                .padding(.vertical, 8)
                .allowsHitTesting(false)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            HStack {
                ScriptStatusView(
                    wordCount: model.wordCount,
                    duration: model.formattedDuration,
                    wordsPerMinute: model.settings.wordsPerMinute
                )
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

                // Kept beside the text because iPhone Duo's narrow toolbar has no room for it.
                if editorFocused {
                    Button {
                        editorFocused = false
                    } label: {
                        Image(systemName: "keyboard.chevron.compact.down")
                            .frame(width: 44, height: 32)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Finish editing")
                }
            }

            // Large text sizes need the full width for each control.
            ViewThatFits(in: .horizontal) {
                HStack {
                    WPMControl(model: model)
                    Spacer()
                    startButton.fixedSize()
                }

                HStack {
                    WPMControl(model: model)
                    Spacer()
                    startButton.labelStyle(.titleOnly).fixedSize()
                }

                VStack(spacing: 10) {
                    WPMControl(model: model)
                    startButton
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private var startButton: some View {
        Button("Start Prompter", systemImage: "play.rectangle.fill") {
            editorFocused = false
            isPrompting = true
        }
        .buttonStyle(.borderedProminent)
        .tint(TeleCueTheme.action)
        .controlSize(.large)
        .disabled(model.wordCount == 0)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    private func request(_ replacement: Replacement) {
        if model.hasUnsavedChanges {
            pendingReplacement = replacement
        } else {
            perform(replacement)
        }
    }

    private func perform(_ replacement: Replacement) {
        switch replacement {
        case .clear: model.clearScript()
        case .open(let url): model.loadScript(from: url)
        }
    }

    private func dismissAlert() {
        model.dismissAlert()
        importError = nil
    }
}
