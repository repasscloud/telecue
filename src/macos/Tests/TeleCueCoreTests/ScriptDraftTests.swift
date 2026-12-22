import XCTest
@testable import TeleCueCore

@MainActor
final class ScriptDraftTests: XCTestCase {
    private var directory: URL!

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try FileManager.default.removeItem(at: directory)
    }

    private func makeModel() -> TeleCueModel {
        TeleCueModel(settings: .default, settingsStore: nil, draftStore: ScriptDraftStore(directory: directory))
    }

    func testUnsavedScriptIsRestoredOnTheNextLaunch() {
        let model = makeModel()
        model.script = "Hello there, camera."
        model.saveDraft()

        let relaunched = makeModel()

        XCTAssertEqual(relaunched.script, "Hello there, camera.")
        XCTAssertEqual(relaunched.wordCount, 3)
        XCTAssertTrue(relaunched.hasUnsavedChanges)
        XCTAssertNil(relaunched.fileURL)
    }

    func testTypingAutosavesWithoutAnExplicitSave() async throws {
        let model = makeModel()
        model.script = "Typed text"

        for _ in 0..<50 where makeModel().script.isEmpty {
            try await Task.sleep(for: .milliseconds(100))
        }

        XCTAssertEqual(makeModel().script, "Typed text")
    }

    func testRestoredScriptStillSavesToItsFile() throws {
        let file = directory.appendingPathComponent("talk.md")
        try Data("# Title".utf8).write(to: file)
        let model = makeModel()
        model.loadScript(from: file)
        model.saveDraft()

        let relaunched = makeModel()
        XCTAssertEqual(relaunched.scriptName, "talk.md")
        XCTAssertEqual(relaunched.scriptFormat, .markdown)
        XCTAssertFalse(relaunched.hasUnsavedChanges)

        relaunched.script += "\n\nMore"
        XCTAssertTrue(relaunched.hasUnsavedChanges)
        XCTAssertTrue(relaunched.saveScript(to: try XCTUnwrap(relaunched.fileURL)))
        XCTAssertFalse(relaunched.hasUnsavedChanges)
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "# Title\n\nMore")
    }

    func testDeletingAllOfAFilesTextIsStillUnsavedAfterRelaunch() throws {
        let file = directory.appendingPathComponent("talk.txt")
        try Data("Original".utf8).write(to: file)
        let model = makeModel()
        model.loadScript(from: file)
        model.script = ""
        model.saveDraft()

        let relaunched = makeModel()
        XCTAssertEqual(relaunched.script, "")
        XCTAssertTrue(relaunched.hasUnsavedChanges)
        XCTAssertTrue(relaunched.saveScript(to: try XCTUnwrap(relaunched.fileURL)))
        XCTAssertFalse(relaunched.hasUnsavedChanges)
        XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "")
    }

    func testClearedScriptStaysClearedAfterRelaunch() {
        let model = makeModel()
        model.script = "Old"
        model.saveDraft()
        model.clearScript()
        model.saveDraft()

        XCTAssertEqual(makeModel().script, "")
        XCTAssertFalse(makeModel().hasUnsavedChanges)
    }

    func testFailedSaveKeepsTheScriptUnsavedAndExplainsWhy() {
        let model = makeModel()
        model.script = "Keep me"

        XCTAssertFalse(model.saveScript(to: directory.appendingPathComponent("missing/talk.txt")))

        XCTAssertEqual(model.alertTitle, "Couldn’t save script")
        XCTAssertNotNil(model.alertMessage)
        XCTAssertTrue(model.hasUnsavedChanges)
        XCTAssertNil(model.fileURL)
    }

    func testResizingMidTakeKeepsPlayingFromTheSamePlace() {
        let model = makeModel()
        model.script = Array(repeating: "word", count: 300).joined(separator: " ")
        model.updateRenderedMetrics(contentHeight: 4_200, viewportHeight: 200, at: 0)
        model.togglePlayback(at: 0)
        model.tick(at: 30)
        XCTAssertEqual(model.scrollProgress, 0.25, accuracy: 0.001)

        model.updateRenderedMetrics(contentHeight: 2_600, viewportHeight: 600, at: 30)

        XCTAssertTrue(model.isPlaying)
        XCTAssertEqual(model.scrollProgress, 0.25, accuracy: 0.001)
    }

    func testLineSpacingAndReset() {
        let model = makeModel()
        model.setLineSpacing(18)
        model.setWPM(200)
        model.setBorderlessPresentation(true)
        XCTAssertEqual(model.settings.lineSpacing, 18)
        XCTAssertEqual(model.settings.wordsPerMinute, 200)

        model.resetSettings()

        XCTAssertEqual(model.settings.lineSpacing, TeleCueSettings.default.lineSpacing)
        XCTAssertEqual(model.settings.wordsPerMinute, 150)
        XCTAssertTrue(model.settings.borderlessPresentation)
    }
}
