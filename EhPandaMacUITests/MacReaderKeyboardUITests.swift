import AutomationIdentifiers
import XCTest

@MainActor
final class MacReaderKeyboardUITests: MacAppTestCase {
    func testReaderKeyboardPagingAndEscapeClose() throws {
        let app = try launchStubbedApp()
        let reader = openStubbedReader(in: app)

        selectReadingDirection("Left to Right", in: reader, app: app)

        let startPage = try XCTUnwrap(
            waitForReaderPage(in: reader) { _ in true },
            "Reader initial page did not appear."
        )

        reader.typeKey(XCUIKeyboardKey.rightArrow.rawValue, modifierFlags: [])
        let afterRightArrow = try XCTUnwrap(
            waitForReaderPage(in: reader) { $0 > startPage },
            "Right Arrow did not advance the Left-to-Right reader page."
        )

        reader.typeKey(XCUIKeyboardKey.space.rawValue, modifierFlags: [])
        let afterSpace = try XCTUnwrap(
            waitForReaderPage(in: reader) { $0 > afterRightArrow },
            "Space did not advance the reader page."
        )

        reader.typeKey(XCUIKeyboardKey.leftArrow.rawValue, modifierFlags: [])
        XCTAssertNotNil(
            waitForReaderPage(in: reader) { $0 < afterSpace },
            "Left Arrow did not step back in the Left-to-Right reader."
        )

        reader.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(
            reader.waitForNonExistence(timeout: Self.settleTimeout),
            "Escape did not close the reader."
        )
        XCTAssertEqual(app.windows.count, 1)
        XCTAssertTrue(mainWindow(in: app).exists, "Main window must remain open after Escape closes the reader.")
    }

    func testReaderRightToLeftReversesArrowKeys() throws {
        let app = try launchStubbedApp()
        let reader = openStubbedReader(in: app)

        selectReadingDirection("Right to Left", in: reader, app: app)

        let startPage = try XCTUnwrap(
            waitForReaderPage(in: reader) { _ in true },
            "Reader initial page did not appear."
        )

        reader.typeKey(XCUIKeyboardKey.leftArrow.rawValue, modifierFlags: [])
        let afterLeftArrow = try XCTUnwrap(
            waitForReaderPage(in: reader) { $0 > startPage },
            "Left Arrow did not advance forward in Right-to-Left reading direction."
        )

        reader.typeKey(XCUIKeyboardKey.space.rawValue, modifierFlags: [])
        let afterSpace = try XCTUnwrap(
            waitForReaderPage(in: reader) { $0 > afterLeftArrow },
            "Space did not advance forward in Right-to-Left reading direction."
        )

        reader.typeKey(XCUIKeyboardKey.rightArrow.rawValue, modifierFlags: [])
        XCTAssertNotNil(
            waitForReaderPage(in: reader) { $0 < afterSpace },
            "Right Arrow did not step backward in Right-to-Left reading direction."
        )
    }

    func testReaderCommandWClosesReaderWithoutClosingMainWindow() throws {
        let app = try launchStubbedApp()
        let reader = openStubbedReader(in: app)

        // Stage 2 (27-05-SPIKE.md): reader opens in its own standalone window alongside the main window.
        XCTAssertEqual(app.windows.count, 2)

        reader.typeKey("w", modifierFlags: .command)
        XCTAssertTrue(
            reader.waitForNonExistence(timeout: Self.settleTimeout),
            "⌘W did not close the reader."
        )
        XCTAssertTrue(
            waitForCondition { app.windows.count == 1 },
            "Closing the reader window should leave only the main window open."
        )

        let main = mainWindow(in: app)
        XCTAssertTrue(main.exists, "Main window must remain open after ⌘W closes the reader.")
        main.typeKey("2", modifierFlags: .command)
        let searchTitle = main.staticTexts["Search"].firstMatch
        let searchClearKeywords = main.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].firstMatch
        XCTAssertTrue(
            waitForCondition { searchTitle.exists || searchClearKeywords.exists },
            "Main window did not remain responsive after closing the reader with ⌘W."
        )
    }

    private func selectReadingDirection(
        _ directionTitle: String,
        in reader: XCUIElement,
        app: XCUIApplication
    ) {
        let inViewSettingsButton = reader.buttons["Reading Settings"].firstMatch
        let windowSettingsButton = app.buttons["Reading Settings"].firstMatch
        if !inViewSettingsButton.exists && !windowSettingsButton.exists {
            reader.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
        }
        let settingsButton = inViewSettingsButton.exists ? inViewSettingsButton : windowSettingsButton
        clickWhenHittable(settingsButton, name: "Reader Reading Settings button")

        let directionPicker = app.popUpButtons["Direction"].firstMatch
        clickWhenHittable(directionPicker, name: "Direction picker")
        clickWhenHittable(directionPicker.menuItems[directionTitle].firstMatch, name: "\(directionTitle) option")

        app.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(
            directionPicker.waitForNonExistence(timeout: Self.settleTimeout),
            "Reading Settings sheet did not dismiss on Escape."
        )
    }
}
