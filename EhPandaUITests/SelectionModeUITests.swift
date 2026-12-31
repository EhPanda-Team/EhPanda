import AutomationIdentifiers
import XCTest

@MainActor
final class SelectionModeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testFavoritesSelectionKeepsCountAcrossLayoutSwitchAndRotation() throws {
        XCUIDevice.shared.orientation = .portrait
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        let app = XCUIApplication()
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "favorites",
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session"
        ])
        defer { app.terminate() }

        let first = app.buttons[AccessibilityIdentifiers.galleryListItem(id: "1001")].firstMatch
        let second = app.buttons[AccessibilityIdentifiers.galleryListItem(id: "1002")].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        let navBar = app.requireLibraryNavigationTitle("Favorites")

        app.enterGallerySelectionMode(in: navBar)
        first.tapWhenHittable("First favorite")
        second.tapWhenHittable("Second favorite")
        assertSelectedCount(2, in: app)

        // While selecting, long press opens no menu and swiping reveals no row actions.
        first.press(forDuration: 1)
        XCTAssertFalse(app.buttons["Read"].exists)
        XCTAssertFalse(app.buttons["Select"].exists)
        XCTAssertFalse(app.buttons["Change Category"].exists)
        first.swipeLeft()
        XCTAssertFalse(app.buttons["Remove"].exists && app.buttons["Remove from Favorites"].exists)

        // Switching layout keeps the selection count.
        let layoutSwitch = app.buttons[AccessibilityIdentifiers.gallerySelectionLayoutSwitch].firstMatch
        layoutSwitch.tapWhenHittable("Switch layout")
        assertSelectedCount(2, in: app)

        // Rotating to landscape and back keeps the selection count.
        XCUIDevice.shared.orientation = .landscapeLeft
        assertSelectedCount(2, in: app)
        XCUIDevice.shared.orientation = .portrait
        assertSelectedCount(2, in: app)

        // Select All selects every loaded gallery and flips the leading control to Deselect All.
        let selectAll = app.buttons[AccessibilityIdentifiers.gallerySelectionSelectAll].firstMatch
        selectAll.tapWhenHittable("Select All")
        XCTAssertTrue(app.buttons["Deselect All"].waitForExistence(timeout: 5))

        // Confirm leaves selection mode.
        let confirm = app.buttons[AccessibilityIdentifiers.gallerySelectionConfirm].firstMatch
        confirm.tapWhenHittable("Done selecting")
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.galleryLayoutPicker(scope: "favorites").waitForExistence(timeout: 10))
    }

    func testDownloadsSelectionDeletesTwoAndReportsRefusedResume() throws {
        XCUIDevice.shared.orientation = .portrait
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }

        let root = try SelectionDownloadsFixture.create(named: "SelectionUITest", count: 3, pausedIndices: [1])
        let app = XCUIApplication()
        defer {
            app.terminate()
            SelectionDownloadsFixture.remove(root)
        }
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "downloads",
            "EHPANDA_UITEST_DOWNLOAD_ROOT": root.path(),
            "EHPANDA_UITEST_FORCE_PAUSE_REFUSAL": "unknown"
        ])

        let first = app.descendants(matching: .any)[AccessibilityIdentifiers.downloadGallery(gid: "9101")].firstMatch
        let second = app.descendants(matching: .any)[AccessibilityIdentifiers.downloadGallery(gid: "9102")].firstMatch
        let third = app.descendants(matching: .any)[AccessibilityIdentifiers.downloadGallery(gid: "9103")].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        let navBar = app.requireLibraryNavigationTitle("Downloads")

        app.enterGallerySelectionMode(in: navBar)

        // While selecting, long press opens no menu and swiping reveals no row actions.
        first.tapWhenHittable("First download")
        assertSelectedCount(1, in: app)
        first.press(forDuration: 1)
        XCTAssertFalse(app.buttons["Download Status"].exists)
        XCTAssertFalse(app.buttons["Select"].exists)
        first.swipeLeft()
        let rowDeleteAction = app.buttons.matching(
            NSPredicate(
                format: "label == 'Delete' AND identifier != %@",
                AccessibilityIdentifiers.gallerySelectionDelete
            )
        ).firstMatch
        XCTAssertFalse(rowDeleteAction.exists)

        // Forcing pause/resume refusal raises one toast and keeps selection mode.
        let resume = app.buttons[AccessibilityIdentifiers.gallerySelectionResume].firstMatch
        resume.tapWhenHittable("Resume download")
        let toast = app.descendants(matching: .any)[AccessibilityIdentifiers.toastMessage].firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 10), "Refused pause/resume must show one toast.")

        // Select second download, check layout switch and rotation keep count, then delete the two.
        second.tapWhenHittable("Second download")
        assertSelectedCount(2, in: app)
        app.buttons[AccessibilityIdentifiers.gallerySelectionLayoutSwitch].firstMatch.tapWhenHittable("Switch layout")
        assertSelectedCount(2, in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        assertSelectedCount(2, in: app)
        XCUIDevice.shared.orientation = .portrait
        assertSelectedCount(2, in: app)

        app.buttons[AccessibilityIdentifiers.gallerySelectionDelete].firstMatch.tapWhenHittable("Delete selected")
        app.buttons["Delete 2 Downloads"].firstMatch.tapWhenHittable("Confirm Delete 2 Downloads")

        XCTAssertTrue(first.waitForNonExistence(timeout: 10))
        XCTAssertTrue(second.waitForNonExistence(timeout: 10))
        XCTAssertTrue(third.waitForExistence(timeout: 10), "Unselected third download must remain.")
        XCTAssertTrue(
            app.buttons[AccessibilityIdentifiers.gallerySelectionConfirm].firstMatch.waitForNonExistence(timeout: 10)
        )
    }
}

private extension SelectionModeUITests {
    func assertSelectedCount(
        _ count: Int, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
    ) {
        let expected = "\(count) Selected"
        let selectAll = app.buttons[AccessibilityIdentifiers.gallerySelectionSelectAll].firstMatch
        let navMatches = app.navigationBars.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", expected))
            .firstMatch
        let found = Polling.wait(timeout: 10) {
            navMatches.exists || (selectAll.exists && (selectAll.value as? String) == expected)
        }
        XCTAssertTrue(found, "Expected selection count \"\(expected)\".", file: file, line: line)
    }
}
