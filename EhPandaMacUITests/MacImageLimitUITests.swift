import AutomationIdentifiers
import XCTest

@MainActor
final class MacImageLimitUITests: MacAppTestCase {
    private enum Copy {
        static let account = "Account"
        static let resetConfirmAction = "Reset Limit"
        static let cancel = "Cancel"
        static let limitReached = "Limit Reached"
    }

    func testSettingsAccountDisplaysImageLimitAndConfirmationDialog() throws {
        let app = try launchStubbedApp(extraEnvironment: [
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session",
            "EHPANDA_UITEST_IMAGE_LIMIT_MODE": "over_limit"
        ])
        let main = mainWindow(in: app)
        main.typeKey(",", modifierFlags: .command)
        XCTAssertTrue(waitForCondition { app.windows.count == 2 }, "Settings window did not open.")

        let settingsWindow = app.windows.allElementsBoundByIndex.first(where: { $0.identifier != "main" })
            ?? app.windows.element(boundBy: 1)
        let accountTab = settingsWindow.buttons[Copy.account].firstMatch
        if accountTab.exists {
            clickWhenHittable(accountTab, name: "Account settings tab")
        }

        let section = settingsWindow.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitSection].firstMatch
        XCTAssertTrue(section.waitForExistence(timeout: Self.settleTimeout), "Image Limit section did not appear.")
        XCTAssertTrue(
            settingsWindow.staticTexts[Copy.limitReached].waitForExistence(timeout: 10),
            "Over-limit status label did not appear."
        )

        let purchaseButton = settingsWindow.buttons[AccessibilityIdentifiers.imageLimitPurchaseButton].firstMatch
        clickWhenHittable(purchaseButton, name: "Reset Image Limit")

        let confirmAction = app.buttons[Copy.resetConfirmAction].firstMatch
        XCTAssertTrue(confirmAction.waitForExistence(timeout: 15), "Confirmation dialog did not appear.")
        app.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(confirmAction.waitForNonExistence(timeout: 10), "Escape did not dismiss the confirmation dialog.")
    }

    func testReaderEscapeDismissesOnlyConfirmationDialogWithoutClosingReader() throws {
        let app = try launchStubbedApp(extraEnvironment: [
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session",
            "EHPANDA_UITEST_IMAGE_LIMIT_MODE": "normal",
            "EHPANDA_UITEST_READER_509S": "1"
        ])
        let reader = openStubbedReader(in: app)
        let readerWindow = app.windows.allElementsBoundByIndex.first(where: { $0.identifier != "main" })
            ?? app.windows.element(boundBy: 1)

        let blockedView = reader.descendants(matching: .any)[AccessibilityIdentifiers.readerImageLimitView].firstMatch
        XCTAssertTrue(
            blockedView.waitForExistence(timeout: Self.settleTimeout),
            "ReaderImageLimitView did not appear for 509 placeholder."
        )

        let purchaseButton = blockedView.buttons[AccessibilityIdentifiers.readerImageLimitPurchaseButton].firstMatch
        clickWhenHittable(purchaseButton, name: "Reader Reset Image Limit")

        let confirmAction = app.buttons[Copy.resetConfirmAction].firstMatch
        XCTAssertTrue(confirmAction.waitForExistence(timeout: 15), "Reader confirmation dialog did not appear.")

        // Pressing Escape while the confirmation dialog is up dismisses ONLY the dialog, leaving the reader open.
        readerWindow.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(confirmAction.waitForNonExistence(timeout: 10), "Escape did not dismiss confirmation dialog.")
        XCTAssertTrue(reader.exists, "Escape dismissed the reader window instead of only the confirmation dialog.")
        XCTAssertEqual(app.windows.count, 2, "Reader window must stay open when Escape dismisses confirmation.")

        // Pressing Escape again with no dialog closes the reader window normally.
        readerWindow.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(reader.waitForNonExistence(timeout: Self.settleTimeout), "Second Escape did not close reader.")
    }
}
