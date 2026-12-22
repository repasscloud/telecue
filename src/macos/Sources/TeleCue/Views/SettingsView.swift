import SwiftUI
import TeleCueCore

struct SettingsView: View {
    @Bindable var model: TeleCueModel

    var body: some View {
        Form {
            Section("Reading") {
                Stepper(value: binding(\.wordsPerMinute, model.setWPM), in: 80...250, step: 5) {
                    valueRow("Pace", "\(model.settings.wordsPerMinute) WPM")
                }
                Stepper(value: binding(\.fontSize, model.setFontSize), in: 24...96, step: 2) {
                    valueRow("Text size", "\(Int(model.settings.fontSize)) pt")
                }
                Stepper(value: binding(\.lineSpacing, model.setLineSpacing), in: 2...24, step: 2) {
                    valueRow("Line spacing", "\(Int(model.settings.lineSpacing)) pt")
                }
            }

            Section("Prompter") {
                Toggle("Show focus guide", isOn: binding(\.focusEnabled) { _ in model.toggleFocus() })
                Slider(value: binding(\.focusPosition, model.setFocusPosition), in: 0.2...0.8) {
                    Text("Focus position")
                } minimumValueLabel: {
                    Text("Top").font(.caption)
                } maximumValueLabel: {
                    Text("Bottom").font(.caption)
                }
                .disabled(!model.settings.focusEnabled)
                Toggle("Mirror text for teleprompter glass", isOn: binding(\.mirrorEnabled) { _ in model.toggleMirror() })
            }

            HStack {
                Spacer()
                Button("Restore Defaults", action: model.resetSettings)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func valueRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func binding<Value>(
        _ keyPath: KeyPath<TeleCueSettings, Value>,
        _ set: @escaping @MainActor (Value) -> Void
    ) -> Binding<Value> {
        Binding(get: { model.settings[keyPath: keyPath] }, set: { set($0) })
    }
}
