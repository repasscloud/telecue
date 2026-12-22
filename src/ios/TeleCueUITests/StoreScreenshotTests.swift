import XCTest

/// Makes the App Store pictures. Skipped unless scripts/store-screenshots.sh asks for it.
@MainActor
final class StoreScreenshotTests: XCTestCase {
    private let script = """
    Hi, and welcome back to the channel.

    Today I'll show you how I plan, film and edit a video in a single afternoon.

    You don't need a studio or a big budget. You need a clear idea, good light, and a script you can read without looking like you're reading.

    So grab a coffee, and let's get started.

    First, write the way you talk. Short sentences are easier to say, and much easier to follow.
    """

    func testTakeStoreScreenshots() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["TELECUE_SCREENSHOTS"] == "1")
        let app = openEditorWithScript()
        take("1-editor")

        app.buttons["Start Prompter"].tap()
        XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 5))
        sleep(1)
        take("2-prompter")

        app.buttons["Play"].tap()
        sleep(9)
        take("3-reading")

        app.textViews["Prompter script"].tap()
        app.buttons["Pause"].tap()
        app.buttons["Text options"].tap()
        XCTAssertTrue(app.steppers.firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        take("4-text-options")
    }

    /// The run-through that scripts/store-videos.sh films. Each step's start time goes in the file named by
    /// TELECUE_PREVIEW_MARKS, so the script can cut the film to match.
    func testRunThroughForStoreVideo() throws {
        guard let path = ProcessInfo.processInfo.environment["TELECUE_PREVIEW_MARKS"] else {
            throw XCTSkip("Only runs for scripts/store-videos.sh")
        }
        var marks = ""
        func mark(_ name: String) throws {
            marks += "\(name) \(Date().timeIntervalSince1970)\n"
            try marks.write(toFile: path, atomically: true, encoding: .utf8)
        }

        let app = openEditorWithScript()
        try mark("write")
        sleep(2)
        app.buttons["Start Prompter"].tap()
        XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 5))
        sleep(1)
        try mark("read")
        app.buttons["Play"].tap()
        sleep(9)
        app.textViews["Prompter script"].tap()
        app.buttons["Pause"].tap()
        try mark("adjust")
        app.buttons["Text options"].tap()
        let size = app.steppers.element(boundBy: 0)
        XCTAssertTrue(size.waitForExistence(timeout: 5))
        for _ in 0..<3 { size.buttons.element(boundBy: 1).tap() }
        sleep(1)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).tap()
        app.buttons["Play"].tap()
        sleep(4)
        try mark("end")
        sleep(1)
    }

    private func openEditorWithScript() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-TeleCueResetDraft"]
        app.launch()
        let editor = app.textViews["Script editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        editor.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        editor.typeText(script)
        app.buttons["Finish editing"].tap()
        sleep(1)
        return app
    }

    private func take(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
