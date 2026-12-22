import Foundation
import Observation

@MainActor
@Observable
public final class TeleCueModel {
    public var script = "" {
        didSet {
            scriptDidChange()
        }
    }

    public private(set) var scriptFormat = ScriptFormat.plain {
        didSet {
            scriptDidChange()
        }
    }

    /// Cached because Markdown scripts must be parsed to count their words.
    public private(set) var wordCount = 0

    public private(set) var settings: TeleCueSettings
    public private(set) var alertTitle = ""
    public private(set) var alertMessage: String?
    /// The file the script was opened from or last saved to.
    public private(set) var fileURL: URL?
    private var savedScript: String?
    private var engine: PrompterEngine
    @ObservationIgnored private let settingsStore: TeleCueSettingsStore?
    @ObservationIgnored private let draftStore: ScriptDraftStore?
    @ObservationIgnored private var autosaveTask: Task<Void, Never>?

    public init(
        settings: TeleCueSettings? = nil,
        settingsStore: TeleCueSettingsStore? = TeleCueSettingsStore(),
        draftStore: ScriptDraftStore? = nil
    ) {
        let initialSettings = (settings ?? settingsStore?.load() ?? .default).normalized
        self.settingsStore = settingsStore
        self.draftStore = draftStore
        self.settings = initialSettings
        self.engine = PrompterEngine(metrics: .init(
            wordCount: 0,
            wordsPerMinute: initialSettings.wordsPerMinute,
            contentHeight: 0,
            viewportHeight: 0
        ))
        restoreDraft()
    }

    public var scriptName: String {
        fileURL?.lastPathComponent ?? "Untitled Script"
    }

    /// True when the script holds work that isn't in a file.
    public var hasUnsavedChanges: Bool {
        // With no saved copy to compare against, an open file counts as changed even when the text is empty.
        guard let savedScript else { return fileURL != nil || !script.isEmpty }
        return script != savedScript
    }

    public var estimatedDuration: Double {
        ScriptMetrics.durationSeconds(
            wordCount: wordCount,
            wordsPerMinute: settings.wordsPerMinute
        )
    }

    public var formattedDuration: String {
        let totalSeconds = Int(estimatedDuration.rounded())
        let hours = totalSeconds / 3_600
        let minutes = totalSeconds % 3_600 / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return "\(hours)h \(minutes)m \(seconds)s"
        }
        return "\(minutes)m \(seconds)s"
    }

    public var isPlaying: Bool { engine.isPlaying }
    public var scrollPosition: Double { engine.position }
    public var scrollProgress: Double { engine.progress }

    public func loadScript(from url: URL) {
        do {
            let text = try ScriptFileLoader.load(from: url)
            scriptFormat = ScriptFormat(fileURL: url)
            script = text
            fileURL = url
            savedScript = text
            engine.restart()
        } catch {
            showAlert("Couldn’t open script", error)
        }
    }

    @discardableResult
    public func saveScript(to url: URL) -> Bool {
        do {
            try ScriptFileLoader.save(script, to: url)
            fileURL = url
            savedScript = script
            scriptFormat = ScriptFormat(fileURL: url)
            return true
        } catch {
            showAlert("Couldn’t save script", error)
            return false
        }
    }

    /// Writes the draft now rather than waiting for the autosave delay.
    public func saveDraft() {
        autosaveTask?.cancel()
        autosaveTask = nil
        try? draftStore?.save(ScriptDraft(
            text: script,
            isMarkdown: scriptFormat == .markdown,
            hasUnsavedChanges: hasUnsavedChanges,
            fileBookmark: fileURL.flatMap(ScriptBookmark.make)
        ))
    }

    public func dismissAlert() {
        alertMessage = nil
    }

    public func clearScript() {
        script = ""
        scriptFormat = .plain
        fileURL = nil
        savedScript = nil
        engine.restart()
    }

    public func setWPM(_ wordsPerMinute: Int) {
        adjustWPM(by: wordsPerMinute - settings.wordsPerMinute)
    }

    public func setFontSize(_ size: Double) {
        adjustFontSize(by: size - settings.fontSize)
    }

    public func setLineSpacing(_ spacing: Double) {
        adjustLineSpacing(by: spacing - settings.lineSpacing)
    }

    /// Restores reading settings. The prompter window style is left as it is.
    public func resetSettings() {
        let isBorderless = settings.borderlessPresentation
        settings = .default
        settings.borderlessPresentation = isBorderless
        commitSettings()
        refreshMetrics(at: Self.currentTimestamp)
    }

    public func adjustWPM(by delta: Int) {
        settings.wordsPerMinute += delta
        commitSettings()
        refreshMetrics(at: Self.currentTimestamp)
    }

    public func adjustFontSize(by delta: Double) {
        settings.fontSize += delta
        commitSettings()
    }

    public func adjustLineSpacing(by delta: Double) {
        settings.lineSpacing += delta
        commitSettings()
    }

    public func toggleFocus() {
        settings.focusEnabled.toggle()
        commitSettings()
    }

    public func setFocusPosition(_ position: Double) {
        settings.focusPosition = position
        commitSettings()
    }

    public func toggleMirror() {
        settings.mirrorEnabled.toggle()
        commitSettings()
    }

    public func setBorderlessPresentation(_ enabled: Bool) {
        settings.borderlessPresentation = enabled
        commitSettings()
    }

    public func updateRenderedMetrics(
        contentHeight: Double,
        viewportHeight: Double,
        at timestamp: TimeInterval = TeleCueModel.currentTimestamp
    ) {
        engine.setMetrics(.init(
            wordCount: wordCount,
            wordsPerMinute: settings.wordsPerMinute,
            contentHeight: contentHeight,
            viewportHeight: viewportHeight
        ), at: timestamp)
    }

    public func togglePlayback(at timestamp: TimeInterval = TeleCueModel.currentTimestamp) {
        engine.togglePlayback(at: timestamp)
    }

    public func tick(at timestamp: TimeInterval = TeleCueModel.currentTimestamp) {
        engine.update(at: timestamp)
    }

    public func restart() {
        engine.restart()
    }

    public func seek(to position: Double, at timestamp: TimeInterval = TeleCueModel.currentTimestamp) {
        engine.seek(to: position, at: timestamp)
    }

    private func scriptDidChange() {
        wordCount = ScriptMetrics.wordCount(in: script, format: scriptFormat)
        refreshMetrics(at: Self.currentTimestamp)
        scheduleAutosave()
    }

    private func restoreDraft() {
        guard let draft = draftStore?.load() else { return }
        scriptFormat = draft.isMarkdown ? .markdown : .plain
        script = draft.text
        fileURL = draft.fileBookmark.flatMap(ScriptBookmark.resolve)
        // If the file is gone, this draft is the only copy, so treat it as unsaved.
        savedScript = draft.hasUnsavedChanges || fileURL == nil ? nil : draft.text
    }

    private func scheduleAutosave() {
        guard draftStore != nil else { return }
        autosaveTask?.cancel()
        autosaveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            self?.saveDraft()
        }
    }

    private func showAlert(_ title: String, _ error: any Error) {
        alertTitle = title
        alertMessage = error.localizedDescription
    }

    private func refreshMetrics(at timestamp: TimeInterval) {
        updateRenderedMetrics(
            contentHeight: engine.metrics.contentHeight,
            viewportHeight: engine.metrics.viewportHeight,
            at: timestamp
        )
    }

    private func commitSettings() {
        settings = settings.normalized
        settingsStore?.save(settings)
    }

    /// Referenced from public default arguments, so it must be visible to inlinable code.
    @usableFromInline
    nonisolated static var currentTimestamp: TimeInterval {
        ProcessInfo.processInfo.systemUptime
    }
}
