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

        XCTAssertTrue(
            app.navigationBars["Search"].waitForExistence(timeout: 15),
            "Search root navigation bar did not appear."
        )
        clearRecentSearchKeywordsIfEnabled(in: app)

        let removeAllKeywords = app.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].firstMatch
        let removeAllGalleries = app.buttons[AccessibilityIdentifiers.searchRemoveAllGalleries].firstMatch
        XCTAssertTrue(removeAllKeywords.waitForExistence(timeout: 10), "Remove All Keywords button did not appear.")
        XCTAssertFalse(removeAllKeywords.isEnabled, "Recent search keywords must be empty before opening sheet.")

        let entryButton = app.buttons[AccessibilityIdentifiers.searchImageSearchButton].firstMatch
        entryButton.tapWhenHittable("Image Search Entry")

        let sheet = app.requireElement(AccessibilityIdentifiers.imageSearchSheet)
        XCTAssertTrue(
            app.navigationBars["Image Search"].waitForExistence(timeout: 15),
            "Image Search navigation bar did not appear."
        )
        XCTAssertFalse(app.alerts.firstMatch.exists, "Out-of-process PhotosPicker must never trigger an alert.")

        app.requireElement(AccessibilityIdentifiers.imageSearchChoosePhotoButton, timeout: 10)

        let similarityToggle = app.switches[AccessibilityIdentifiers.imageSearchSimilarityToggle].firstMatch
        let coversOnlyToggle = app.switches[AccessibilityIdentifiers.imageSearchCoversOnlyToggle].firstMatch
        XCTAssertTrue(
            similarityToggle.waitForExistence(timeout: 10),
            "Match Similar Images toggle did not appear."
        )
        XCTAssertTrue(
            coversOnlyToggle.waitForExistence(timeout: 10),
            "Search Covers Only toggle did not appear."
        )
        XCTAssertEqual(
            similarityToggle.value as? String,
            "1",
            "Match Similar Images should default to ON."
        )
        XCTAssertEqual(
            coversOnlyToggle.value as? String,
            "0",
            "Search Covers Only should default to OFF."
        )

        let privacyPredicate = NSPredicate(format: "label CONTAINS %@", "without its original filename")
        XCTAssertTrue(
            app.staticTexts.matching(privacyPredicate).firstMatch.waitForExistence(timeout: 10),
            "Image Search privacy footer did not appear."
        )

        let startButton = app.buttons[AccessibilityIdentifiers.imageSearchStartButton].firstMatch
        XCTAssertTrue(startButton.waitForExistence(timeout: 10), "Image Search Start button did not appear.")
        XCTAssertFalse(startButton.isEnabled, "Search button must stay disabled before a photo is picked.")

        toggleFormSwitch(similarityToggle, expectedValue: "0", name: "Match Similar Images")
        toggleFormSwitch(coversOnlyToggle, expectedValue: "1", name: "Search Covers Only")

        dismissImageSearchSheet(in: app, sheet: sheet)

        XCTAssertTrue(
            app.navigationBars["Search"].waitForExistence(timeout: 15),
            "Search root navigation bar did not reappear after closing sheet."
        )
        XCTAssertFalse(
            removeAllKeywords.isEnabled,
            "Closing Image Search must not append recent search keywords."
        )
        XCTAssertFalse(
            removeAllGalleries.isEnabled,
            "Closing Image Search must not append recent galleries."
        )
    }

    func testPushedKeywordSearchViewOpensImageSearchSheet() throws {
        let app = XCUIApplication()
        try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "search"])
        app.requireForeground()

        let searchField = app.searchFields.firstMatch
        searchField.tapWhenHittable("Search Field")
        searchField.typeText("fixture\n")

        let resultsNav = app.navigationBars["fixture"]
        XCTAssertTrue(resultsNav.waitForExistence(timeout: 15), "Keyword search results navigation bar did not appear.")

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
        XCTAssertTrue(
            app.navigationBars["Image Search"].waitForExistence(timeout: 15),
            "Image Search navigation bar did not appear from pushed results."
        )

        dismissImageSearchSheet(in: app, sheet: sheet)
        XCTAssertTrue(
            resultsNav.waitForExistence(timeout: 15),
            "Keyword search results navigation bar did not reappear after closing sheet."
        )

        resultsNav.buttons["Search"].firstMatch.tapWhenHittable("Back to Search Root")
        XCTAssertTrue(
            app.navigationBars["Search"].waitForExistence(timeout: 15),
            "Search root navigation bar did not appear on back navigation."
        )
        clearRecentSearchKeywordsIfEnabled(in: app)
    }

    private func clearRecentSearchKeywordsIfEnabled(in app: XCUIApplication) {
        let removeAll = app.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].firstMatch
        guard removeAll.waitForExistence(timeout: 5), removeAll.isEnabled else { return }
        removeAll.tapWhenHittable("Remove All Keywords")
        let confirm = app.buttons.matching(
            NSPredicate(format: "label == %@ AND NOT identifier BEGINSWITH %@", "Remove All", "search-remove-all")
        ).firstMatch
        confirm.tapWhenHittable("Confirm Remove All Keywords")
        XCTAssertTrue(
            Polling.wait { !removeAll.isEnabled },
            "Recent search keywords did not clear after confirming Remove All."
        )
    }

    private func toggleFormSwitch(_ toggle: XCUIElement, expectedValue: String, name: String) {
        XCTAssertTrue(
            toggle.waitUntilHittable(timeout: XCUIElement.hittableTimeout),
            "\(name) toggle never became hittable."
        )
        let innerSwitch = toggle.switches.firstMatch
        if innerSwitch.exists && innerSwitch.isHittable {
            innerSwitch.tap()
        } else {
            // SwiftUI Form exposes the full row frame; press inside the trailing switch control.
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).press(forDuration: 0.05)
        }
        XCTAssertTrue(
            Polling.wait { (toggle.value as? String) == expectedValue },
            "\(name) toggle did not change to \(expectedValue); value was \(String(describing: toggle.value))."
        )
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
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 10), "Image Search sheet did not dismiss.")
    }
}
