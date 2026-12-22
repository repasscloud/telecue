import XCTest

@MainActor
final class PrompterFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testWriteAScriptAndRunThePrompter() throws {
        let app = launch(resettingDraft: true)
        let editor = app.textViews["Script editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        let startButton = app.buttons["Start Prompter"]
        XCTAssertFalse(startButton.isEnabled, "An empty script cannot be prompted")

        focus(editor)
        let lines = (1...24).map { "Line \($0): read this sentence clearly to the camera lens." }
        editor.typeText(lines.joined(separator: "\n"))
        attachScreenshot(of: app, named: "1-editor")

        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'words'")).firstMatch.exists)
        XCTAssertTrue(startButton.isEnabled)
        startButton.tap()

        let play = app.buttons["Play"]
        XCTAssertTrue(play.waitForExistence(timeout: 5), "Prompter controls should be visible on open")
        XCTAssertTrue(app.textViews["Prompter script"].exists)
        attachScreenshot(of: app, named: "2-prompter-ready")

        play.tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 2))

        // Controls fade out once playback is rolling.
        let controlsHidden = NSPredicate(format: "exists == false")
        expectation(for: controlsHidden, evaluatedWith: app.buttons["Pause"])
        waitForExpectations(timeout: 5)
        attachScreenshot(of: app, named: "3-playing-early")

        sleep(4)
        attachScreenshot(of: app, named: "4-playing-later")

        // A tap brings the controls back without stopping the take.
        app.textViews["Prompter script"].tap()
        let pause = app.buttons["Pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 2))
        pause.tap()
        XCTAssertTrue(app.buttons["Play"].waitForExistence(timeout: 2))

        app.buttons["Enable mirror"].tap()
        XCTAssertTrue(app.buttons["Disable mirror"].waitForExistence(timeout: 2))
        attachScreenshot(of: app, named: "5-mirrored")
        app.buttons["Disable mirror"].tap()

        app.buttons["Close prompter"].tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
    }

    func testScriptSurvivesRelaunchAndClearAsksFirst() throws {
        var app = launch(resettingDraft: true)
        var editor = app.textViews["Script editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        focus(editor)
        editor.typeText("Keep this script")
        XCUIDevice.shared.press(.home)
        app.terminate()

        app = launch(resettingDraft: false)
        editor = app.textViews["Script editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertEqual(editor.value as? String, "Keep this script")

        app.buttons["Clear"].tap()
        let confirm = app.buttons["Clear Script"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "clear-confirmation")
        XCTAssertEqual(editor.value as? String, "Keep this script")
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Paste or write your script here"].waitForExistence(timeout: 5))
    }

    func testTextOptionsAndRotationKeepPlaying() throws {
        let app = launch(resettingDraft: true)
        let editor = app.textViews["Script editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        focus(editor)
        editor.typeText(String(repeating: "Read this to the lens. ", count: 40))
        app.buttons["Start Prompter"].tap()

        app.buttons["Text options"].tap()
        let spacing = app.steppers.element(boundBy: 1)
        XCTAssertTrue(spacing.waitForExistence(timeout: 5))
        attachScreenshot(of: app, named: "text-options")
        spacing.buttons.element(boundBy: 1).tap()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).tap()

        app.buttons["Play"].tap()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        sleep(2)
        attachScreenshot(of: app, named: "landscape-playing")
        // Let the controls fade first, so the tap always brings them back.
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.buttons["Pause"])
        waitForExpectations(timeout: 6)
        app.textViews["Prompter script"].tap()
        XCTAssertTrue(app.buttons["Pause"].waitForExistence(timeout: 3), "Rotating must not stop playback")
    }

    func testControlsStayReachableAtTheLargestTextSize() throws {
        let app = launch(resettingDraft: true, extraArguments: [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"
        ])
        let editor = app.textViews["Script editor"]
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        focus(editor)
        editor.typeText("Big text")
        app.buttons["Finish editing"].tap()
        attachScreenshot(of: app, named: "largest-text")
        XCTAssertTrue(app.buttons["Increase pace"].isHittable)
        XCTAssertTrue(app.buttons["Start Prompter"].isHittable)
        XCTAssertTrue(app.frame.contains(app.buttons["Start Prompter"].frame))
    }

    /// `editor.tap()` picks a point that misses the text on iPhone Duo, so tap a set position.
    private func focus(_ editor: XCUIElement) {
        editor.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
    }

    private func launch(resettingDraft: Bool, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = (resettingDraft ? ["-TeleCueResetDraft"] : []) + extraArguments
        app.launch()
        return app
    }

    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
