import AutomationIdentifiers
import XCTest

@MainActor
final class MacImageSearchUITests: MacAppTestCase {
    func testEditMenuSearchByImageOpensSheetFromHomeAndEscapeDismisses() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)

        let editMenu = app.menuBars.menuBarItems["Edit"].firstMatch
        XCTAssertTrue(editMenu.waitForExistence(timeout: Self.settleTimeout))
        editMenu.click()

        let searchByImageItem = editMenu.menuItems["Search by Image"].firstMatch
        XCTAssertTrue(
            searchByImageItem.waitForExistence(timeout: Self.settleTimeout),
            "Edit > Search by Image menu item did not appear."
        )
        XCTAssertTrue(searchByImageItem.isEnabled, "Edit > Search by Image should be enabled.")
        searchByImageItem.click()

        let sheet = window.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.settleTimeout))
        let sheetContent = window.descendants(matching: .any)[AccessibilityIdentifiers.imageSearchSheet].firstMatch
        XCTAssertTrue(sheetContent.waitForExistence(timeout: Self.settleTimeout))

        let choosePhotoButton = sheet.buttons[AccessibilityIdentifiers.imageSearchChoosePhotoButton].firstMatch
        XCTAssertTrue(choosePhotoButton.waitForExistence(timeout: Self.settleTimeout))

        let startButton = sheet.buttons[AccessibilityIdentifiers.imageSearchStartButton].firstMatch
        XCTAssertTrue(startButton.waitForExistence(timeout: Self.settleTimeout))
        XCTAssertFalse(startButton.isEnabled)

        window.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(
            waitForCondition { window.sheets.count == 0 },
            "Pressing Escape did not dismiss the idle Image Search sheet."
        )
    }

    func testShiftCommandIOpensSheetOnSearchTabAndCancelDismisses() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)

        window.typeKey("2", modifierFlags: .command)
        let entryButton = window.buttons[AccessibilityIdentifiers.searchImageSearchButton].firstMatch
        XCTAssertTrue(entryButton.waitForExistence(timeout: Self.settleTimeout))

        window.typeKey("i", modifierFlags: [.command, .shift])

        let sheet = window.sheets.firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.settleTimeout))
        let sheetContent = window.descendants(matching: .any)[AccessibilityIdentifiers.imageSearchSheet].firstMatch
        XCTAssertTrue(sheetContent.waitForExistence(timeout: Self.settleTimeout))

        let cancelButton = sheet.buttons["Cancel"].firstMatch
        clickWhenHittable(cancelButton, name: "Image Search Cancel")
        XCTAssertTrue(
            waitForCondition { window.sheets.count == 0 },
            "Clicking Cancel did not dismiss the Image Search sheet."
        )
    }
}
