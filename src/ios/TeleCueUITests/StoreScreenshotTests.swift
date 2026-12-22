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

    private func take(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
