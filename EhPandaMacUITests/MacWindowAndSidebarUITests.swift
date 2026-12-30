import AutomationIdentifiers
import XCTest

@MainActor
final class MacWindowAndSidebarUITests: MacAppTestCase {
    func testSingleMainWindowAndSidebarItems() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)

        XCTAssertEqual(app.windows.count, 1)
        XCTAssertTrue(window.exists)

        let sidebar = sidebarOutline(in: window)
        XCTAssertTrue(sidebar.waitForExistence(timeout: Self.settleTimeout))

        let expectedSidebarItems = [
            "Home",
            "Search",
            "Browse",
            "Front Page",
            "Popular",
            "Watched",
            "Toplists",
            "History",
            "Library",
            "Favorites",
            "Downloads"
        ]
        for title in expectedSidebarItems {
            let row = sidebar.descendants(matching: .any)[title].firstMatch
            XCTAssertTrue(
                row.waitForExistence(timeout: Self.settleTimeout),
                "Sidebar did not expose expected item \"\(title)\"."
            )
        }

        let settingsButton = window.buttons["Settings"].firstMatch
        XCTAssertTrue(
            settingsButton.waitForExistence(timeout: Self.settleTimeout),
            "Sidebar footer did not expose Settings link."
        )
    }

    func testSidebarNavigationAndCommand1To4Shortcuts() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)
        let sidebar = sidebarOutline(in: window)
        XCTAssertTrue(sidebar.waitForExistence(timeout: Self.settleTimeout))

        clickWhenHittable(sidebar.descendants(matching: .any)["Search"].firstMatch, name: "Search sidebar item")
        let searchClearKeywords = window.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].firstMatch
        let searchTitle = window.staticTexts["Search"].firstMatch
        XCTAssertTrue(
            waitForCondition { searchClearKeywords.exists || searchTitle.exists },
            "Clicking Search in sidebar did not show Search content."
        )

        clickWhenHittable(sidebar.descendants(matching: .any)["Downloads"].firstMatch, name: "Downloads sidebar item")
        let downloadsList = window.descendants(matching: .any)[AccessibilityIdentifiers.downloadsGalleryList].firstMatch
        XCTAssertTrue(
            downloadsList.waitForExistence(timeout: Self.settleTimeout),
            "Clicking Downloads in sidebar did not show Downloads list."
        )

        window.typeKey("1", modifierFlags: .command)
        let homeSections = window.descendants(matching: .any)[AccessibilityIdentifiers.homeSections].firstMatch
        XCTAssertTrue(
            homeSections.waitForExistence(timeout: Self.settleTimeout),
            "⌘1 did not switch back to Home."
        )

        window.typeKey("2", modifierFlags: .command)
        XCTAssertTrue(
            waitForCondition { searchClearKeywords.exists || searchTitle.exists },
            "⌘2 did not switch to Search."
        )

        window.typeKey("3", modifierFlags: .command)
        let favoritesList = window.descendants(matching: .any)[AccessibilityIdentifiers.favoritesGalleryList].firstMatch
        let favoritesTitle = window.staticTexts["Favorites"].firstMatch
        XCTAssertTrue(
            waitForCondition { favoritesList.exists || favoritesTitle.exists },
            "⌘3 did not switch to Favorites."
        )

        window.typeKey("4", modifierFlags: .command)
        XCTAssertTrue(
            downloadsList.waitForExistence(timeout: Self.settleTimeout),
            "⌘4 did not switch to Downloads."
        )
    }

    func testSettingsOpensSeparateWindowWithCommandComma() throws {
        let app = try launchStubbedApp()
        let main = mainWindow(in: app)
        XCTAssertEqual(app.windows.count, 1)

        main.typeKey(",", modifierFlags: .command)
        XCTAssertTrue(
            waitForCondition { app.windows.count == 2 },
            "⌘, did not open the separate Settings window."
        )
        XCTAssertEqual(app.windows.matching(identifier: "main").count, 1)
        XCTAssertTrue(main.exists, "Main window should stay open when Settings opens.")

        app.typeKey("w", modifierFlags: .command)
        XCTAssertTrue(
            waitForCondition { app.windows.count == 1 },
            "⌘W did not close the Settings window."
        )
        XCTAssertTrue(main.exists, "Main window must remain intact after closing Settings.")
    }

    func testGalleryDetailPushesInMainWindow() throws {
        let app = try launchStubbedApp()
        let main = mainWindow(in: app)

        openStubbedGalleryDetail(in: app)
        XCTAssertEqual(app.windows.count, 1)
        XCTAssertEqual(main.sheets.count, 0)

        let galleryMenu = app.menuBars.menuBarItems["Gallery"].firstMatch
        XCTAssertTrue(galleryMenu.exists)
        let readMenuItem = galleryMenu.menuItems["Read"].firstMatch
        XCTAssertTrue(readMenuItem.isEnabled, "Gallery > Read should be enabled when Gallery Detail is pushed.")
    }
}
