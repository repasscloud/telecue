import SwiftUI

public struct WPMControl: View {
    @Bindable var model: TeleCueModel

    public init(model: TeleCueModel) {
        self.model = model
    }

    public var body: some View {
        HStack(spacing: stepSpacing) {
            Button {
                model.adjustWPM(by: -5)
            } label: {
                stepImage("minus")
            }
            .accessibilityLabel("Decrease pace")
            .help("Decrease speaking pace")

            VStack(spacing: 0) {
                Text("\(model.settings.wordsPerMinute)")
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                Text("WPM")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(minWidth: 52)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(model.settings.wordsPerMinute) words per minute")

            Button {
                model.adjustWPM(by: 5)
            } label: {
                stepImage("plus")
            }
            .accessibilityLabel("Increase pace")
            .help("Increase speaking pace")
        }
        .buttonStyle(.borderless)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Speaking pace")
    }

    #if os(iOS)
    private let stepSpacing: CGFloat = 0
    #else
    private let stepSpacing: CGFloat = 6
    #endif

    private func stepImage(_ name: String) -> some View {
        Image(systemName: name)
            #if os(iOS)
            .frame(width: 44, height: 44)
            #else
            .frame(width: 20, height: 20)
            #endif
            .contentShape(Rectangle())
    }
}

