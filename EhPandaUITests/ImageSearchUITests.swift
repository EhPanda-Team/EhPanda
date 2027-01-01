import AutomationIdentifiers
import XCTest

@MainActor
final class ImageSearchUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSearchRootEntrySheetTogglesPrivacyFooterAndZeroHistory() throws {
        let app = XCUIApplication()
        try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "search"])
        app.requireForeground()

        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: 15))
        let entryButton = app.buttons[AccessibilityIdentifiers.searchImageSearchButton].firstMatch
        entryButton.tapWhenHittable("Image Search Entry")

        let sheet = app.requireElement(AccessibilityIdentifiers.imageSearchSheet)
        XCTAssertTrue(app.navigationBars["Image Search"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.alerts.firstMatch.exists, "Out-of-process PhotosPicker must never trigger an alert.")

        let choosePhotoButton = app.buttons[AccessibilityIdentifiers.imageSearchChoosePhotoButton].firstMatch
        XCTAssertTrue(choosePhotoButton.waitForExistence(timeout: 10))

        let similarityToggle = app.switches[AccessibilityIdentifiers.imageSearchSimilarityToggle].firstMatch
        let coversOnlyToggle = app.switches[AccessibilityIdentifiers.imageSearchCoversOnlyToggle].firstMatch
        XCTAssertTrue(similarityToggle.waitForExistence(timeout: 10))
        XCTAssertTrue(coversOnlyToggle.waitForExistence(timeout: 10))
        XCTAssertEqual(similarityToggle.value as? String, "1")
        XCTAssertEqual(coversOnlyToggle.value as? String, "0")

        let privacyPredicate = NSPredicate(format: "label CONTAINS %@", "without its original filename")
        XCTAssertTrue(app.staticTexts.matching(privacyPredicate).firstMatch.waitForExistence(timeout: 10))

        let startButton = app.buttons[AccessibilityIdentifiers.imageSearchStartButton].firstMatch
        XCTAssertTrue(startButton.waitForExistence(timeout: 10))
        XCTAssertFalse(startButton.isEnabled, "Search button must stay disabled before a photo is picked.")

        similarityToggle.tap()
        coversOnlyToggle.tap()
        XCTAssertTrue(Polling.wait { (similarityToggle.value as? String) == "0" })
        XCTAssertTrue(Polling.wait { (coversOnlyToggle.value as? String) == "1" })

        dismissImageSearchSheet(in: app, sheet: sheet)

        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].exists)
        XCTAssertFalse(app.buttons[AccessibilityIdentifiers.searchRemoveAllGalleries].exists)
    }

    func testPushedKeywordSearchViewOpensImageSearchSheet() throws {
        let app = XCUIApplication()
        try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "search"])
        app.requireForeground()

        let searchField = app.searchFields.firstMatch
        searchField.tapWhenHittable("Search Field")
        searchField.typeText("fixture\n")

        let resultsNav = app.navigationBars["fixture"]
        XCTAssertTrue(resultsNav.waitForExistence(timeout: 15))

        let overflow = resultsNav.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
        overflow.tapWhenHittable("Search Results More")

        let imageSearchMenuItem = app.buttons.matching(
            NSPredicate(
                format: "identifier == %@ OR label == %@",
                AccessibilityIdentifiers.searchImageSearchButton,
                "Search by Image"
            )
        ).firstMatch
        imageSearchMenuItem.tapWhenHittable("Search by Image")

        let sheet = app.requireElement(AccessibilityIdentifiers.imageSearchSheet)
        XCTAssertTrue(app.navigationBars["Image Search"].waitForExistence(timeout: 15))

        dismissImageSearchSheet(in: app, sheet: sheet)
        XCTAssertTrue(resultsNav.waitForExistence(timeout: 15))
    }

    private func dismissImageSearchSheet(in app: XCUIApplication, sheet: XCUIElement) {
        let navBar = app.navigationBars["Image Search"]
        let closeButton = navBar.buttons["Close"].firstMatch
        if closeButton.exists {
            closeButton.tapWhenHittable("Close Image Search")
        } else {
            let cancelButton = navBar.buttons["Cancel"].firstMatch
            cancelButton.tapWhenHittable("Cancel Image Search")
        }
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10))
    }
}
