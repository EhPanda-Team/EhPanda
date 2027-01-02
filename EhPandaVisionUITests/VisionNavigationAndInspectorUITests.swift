import AutomationIdentifiers
import XCTest

@MainActor
final class VisionNavigationAndInspectorUITests: VisionAppTestCase {
    func testFirstLaunchTwoColumnSetupAssistant() throws {
        let app = try launchStubbedApp(extraEnvironment: [
            "EHPANDA_UITEST_FIRST_LAUNCH": "show"
        ])
        let window = mainWindow(in: app)

        let ageWall = window.descendants(matching: .any)[AccessibilityIdentifiers.firstLaunchAgeWall].firstMatch
        XCTAssertTrue(
            ageWall.waitForExistence(timeout: Self.settleTimeout),
            "First Launch Age Wall did not appear."
        )
        let ageTitle = window.descendants(matching: .any)[AccessibilityIdentifiers.firstLaunchAgeWallTitle].firstMatch
        XCTAssertTrue(ageTitle.exists)

        let continueButton = window.buttons[AccessibilityIdentifiers.firstLaunchContinue].firstMatch
        XCTAssertTrue(continueButton.waitForExistence(timeout: Self.settleTimeout))
        XCTAssertFalse(continueButton.isEnabled)
        attachScreenshot(named: "Vision First Launch - Age Wall")

        let declaration = window.descendants(matching: .any)[
            AccessibilityIdentifiers.firstLaunchDeclaration
        ].firstMatch
        tapWhenHittable(declaration, name: "Age Wall declaration")
        XCTAssertTrue(waitForCondition { continueButton.isEnabled })
        tapWhenHittable(continueButton, name: "Age Wall Continue button")

        let analyticsChoice = window.descendants(matching: .any)[
            AccessibilityIdentifiers.firstLaunchAnalyticsChoice
        ].firstMatch
        XCTAssertTrue(
            analyticsChoice.waitForExistence(timeout: Self.settleTimeout),
            "First Launch Analytics step did not appear."
        )
        let basicOption = window.buttons[AccessibilityIdentifiers.firstLaunchLevel("basic")].firstMatch
        XCTAssertTrue(basicOption.waitForExistence(timeout: Self.settleTimeout))
        attachScreenshot(named: "Vision First Launch - Analytics")

        tapWhenHittable(basicOption, name: "Basic analytics option")
        XCTAssertTrue(waitForCondition { continueButton.isEnabled })
        tapWhenHittable(continueButton, name: "Analytics Continue button")

        let homeSections = window.descendants(matching: .any)[AccessibilityIdentifiers.homeSections].firstMatch
        XCTAssertTrue(
            homeSections.waitForExistence(timeout: Self.settleTimeout),
            "Main Home view did not appear after finishing First Launch."
        )
    }

    func testTabBarOrnamentAndCleanFullWidthGrids() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)

        for title in ["Home", "Library", "Search", "Settings"] {
            let tab = tabButton(named: title, in: app)
            XCTAssertTrue(
                tab.waitForExistence(timeout: Self.settleTimeout),
                "Leading Tab Bar ornament did not expose \(title)."
            )
        }

        let homeSections = window.descendants(matching: .any)[AccessibilityIdentifiers.homeSections].firstMatch
        XCTAssertTrue(homeSections.waitForExistence(timeout: Self.settleTimeout))
        assertNoLayoutPickerOrInspector(in: window)
        attachScreenshot(named: "Vision Home")

        tapWhenHittable(tabButton(named: "Search", in: app), name: "Search tab")
        let searchClearKeywords = window.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].firstMatch
        let searchTitle = window.staticTexts["Search"].firstMatch
        XCTAssertTrue(waitForCondition { searchClearKeywords.exists || searchTitle.exists })
        assertNoLayoutPickerOrInspector(in: window)
        attachScreenshot(named: "Vision Search")

        tapWhenHittable(tabButton(named: "Library", in: app), name: "Library tab")
        let libraryCategories = window.descendants(matching: .any)[
            AccessibilityIdentifiers.libraryCategories
        ].firstMatch
        XCTAssertTrue(
            libraryCategories.waitForExistence(timeout: Self.settleTimeout),
            "Library split sidebar did not appear."
        )
        assertNoLayoutPickerOrInspector(in: window)
        XCTAssertFalse(window.buttons[AccessibilityIdentifiers.gallerySelectionStart].exists)
        XCTAssertFalse(window.buttons[AccessibilityIdentifiers.gallerySelectionConfirm].exists)
        attachScreenshot(named: "Vision Library")
    }

    func testGalleryDetailPushAndScopedFourTabInspector() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)

        openStubbedGalleryDetail(in: app)
        XCTAssertEqual(window.sheets.count, 0, "Gallery Detail must push onto active NavigationStack, not modal sheet.")

        for tabTitle in ["Comments", "Archives", "Torrents", "Metadata"] {
            let tab = window.buttons[tabTitle].firstMatch
            XCTAssertTrue(
                tab.waitForExistence(timeout: Self.settleTimeout),
                "VisionGalleryInspector did not expose \(tabTitle) tab."
            )
        }
        tapWhenHittable(window.buttons["Metadata"].firstMatch, name: "Inspector Metadata tab")
        attachScreenshot(named: "Vision Gallery Detail - Inspector Open")

        let hideInspector = window.buttons["Hide Inspector"].firstMatch
        tapWhenHittable(hideInspector, name: "Hide Inspector toolbar toggle")

        let showInspector = window.buttons["Show Inspector"].firstMatch
        XCTAssertTrue(
            showInspector.waitForExistence(timeout: Self.settleTimeout),
            "Inspector toggle did not switch to Show Inspector after collapsing."
        )
        XCTAssertFalse(window.buttons["Comments"].exists)

        window.typeKey("i", modifierFlags: [.option, .command])
        XCTAssertTrue(
            hideInspector.waitForExistence(timeout: Self.settleTimeout),
            "Option-Command-I did not reopen VisionGalleryInspector."
        )
        XCTAssertTrue(window.buttons["Comments"].waitForExistence(timeout: Self.settleTimeout))
        attachScreenshot(named: "Vision Gallery Detail - Inspector Reopened")
    }

    private func assertNoLayoutPickerOrInspector(in window: XCUIElement) {
        for scope in ["home", "frontpage", "favorites", "downloads", "search"] {
            XCTAssertFalse(
                window.descendants(matching: .any)[AccessibilityIdentifiers.galleryLayout(scope: scope)].exists,
                "visionOS grids must not expose GalleryLayoutPicker for scope \(scope)."
            )
        }
        XCTAssertFalse(window.buttons["Show Inspector"].exists)
        XCTAssertFalse(window.buttons["Hide Inspector"].exists)
    }
}
