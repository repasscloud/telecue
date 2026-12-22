import SwiftUI
import TeleCueCore

struct PrompterView: View {
    @Bindable var model: TeleCueModel
    @State private var controlsVisible = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black
                .ignoresSafeArea()

            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !model.isPlaying)) { context in
                PrompterTextView(
                    text: model.script,
                    format: model.scriptFormat,
                    fontSize: model.settings.fontSize,
                    lineSpacing: model.settings.lineSpacing,
                    position: model.scrollPosition,
                    onMetricsChanged: { contentHeight, viewportHeight in
                        model.updateRenderedMetrics(
                            contentHeight: contentHeight,
                            viewportHeight: viewportHeight
                        )
                    },
                    onManualScroll: { position in
                        model.seek(to: position)
                    }
                )
                .scaleEffect(x: model.settings.mirrorEnabled ? -1 : 1, y: 1)
                .onChange(of: context.date) { _, _ in
                    model.tick()
                }
            }

            if model.settings.focusEnabled {
                FocusGuideOverlay(
                    position: model.settings.focusPosition,
                    fontSize: model.settings.fontSize
                )
            }

            if controlsVisible {
                controls
                    .transition(.opacity)
            }
        }
        .background(Color.black)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.12)) {
                controlsVisible = hovering
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 2) {
            PrompterButton(
                model.isPlaying ? "Pause" : "Play",
                systemImage: model.isPlaying ? "pause.fill" : "play.fill",
                shortcut: "Space"
            ) {
                model.togglePlayback()
            }

            PrompterButton("Restart", systemImage: "backward.end.fill", shortcut: "R") {
                model.restart()
            }

            Text("\(model.settings.wordsPerMinute) WPM")
                .font(.caption.monospacedDigit())
                .frame(minWidth: 62)
                .accessibilityLabel("\(model.settings.wordsPerMinute) words per minute")

            PrompterButton("Decrease font size", systemImage: "textformat.size.smaller", shortcut: "Command-minus") {
                model.adjustFontSize(by: -2)
            }

            PrompterButton("Increase font size", systemImage: "textformat.size.larger", shortcut: "Command-plus") {
                model.adjustFontSize(by: 2)
            }

            PrompterButton("Decrease line spacing", systemImage: "arrow.down.and.line.horizontal.and.arrow.up") {
                model.adjustLineSpacing(by: -2)
            }

            PrompterButton("Increase line spacing", systemImage: "arrow.up.and.line.horizontal.and.arrow.down") {
                model.adjustLineSpacing(by: 2)
            }

            PrompterButton(
                model.settings.focusEnabled ? "Hide focus guide" : "Show focus guide",
                systemImage: "scope",
                isOn: model.settings.focusEnabled
            ) {
                model.toggleFocus()
            }

            if model.settings.focusEnabled {
                Slider(
                    value: Binding(
                        get: { model.settings.focusPosition },
                        set: { model.setFocusPosition($0) }
                    ),
                    in: 0.2...0.8
                )
                .controlSize(.small)
                .tint(TeleCueTheme.accent)
                .frame(width: 80)
                .help("Focus position")
                .accessibilityLabel("Focus position")
            }

            PrompterButton(
                model.settings.mirrorEnabled ? "Disable mirror" : "Enable mirror",
                systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right",
                shortcut: "M",
                isOn: model.settings.mirrorEnabled
            ) {
                model.toggleMirror()
            }

            PrompterButton(
                model.settings.borderlessPresentation ? "Leave presentation mode" : "Enter presentation mode",
                systemImage: model.settings.borderlessPresentation
                    ? "arrow.down.right.and.arrow.up.left"
                    : "arrow.up.left.and.arrow.down.right",
                shortcut: "F"
            ) {
                PrompterWindowController.shared.togglePresentation(model: model)
            }

            PrompterButton("Close prompter", systemImage: "xmark") {
                PrompterWindowController.shared.close()
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.black.opacity(0.78), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.15)))
        .padding(8)
    }
}

private struct PrompterButton: View {
    let title: String
    let systemImage: String
    var shortcut: String?
    var isOn = false
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String,
        shortcut: String? = nil,
        isOn: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.shortcut = shortcut
        self.isOn = isOn
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .foregroundStyle(isOn ? TeleCueTheme.accent : .white)
                .frame(width: 26, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(shortcut.map { "\(title) (\($0))" } ?? title)
        .accessibilityLabel(title)
    }
}
