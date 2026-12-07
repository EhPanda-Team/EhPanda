import AutomationIdentifiers
import UIKit
import XCTest

@MainActor
final class GalleryLayoutUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testNativeTitlesAndGridAtEveryTextSize() throws {
        XCUIDevice.shared.orientation = .portrait
        let sizes: [UIContentSizeCategory] = [
            .large, .accessibilityMedium, .accessibilityExtraLarge, .accessibilityExtraExtraExtraLarge
        ]
        for size in sizes {
            let app = XCUIApplication()
            app.launchArguments = ["-UIPreferredContentSizeCategoryName", size.rawValue]
            try launchFavorites(app)
            defer { app.terminate() }
            let picker = app.buttons[AccessibilityIdentifiers.galleryLayout(scope: "favorites")]
            picker.tapWhenHittable("Presentation at \(size.rawValue)")
            app.buttons["Grid"].tapWhenHittable("Grid at \(size.rawValue)")
            app.requireLibraryNavigationTitle("Favorites")
            let gallery = app.staticTexts["Library Study 01"].firstMatch
            XCTAssertTrue(gallery.waitForExistence(timeout: 10))
            let viewport = app.windows.firstMatch.frame
            XCTAssertGreaterThanOrEqual(gallery.frame.minX, viewport.minX)
            XCTAssertLessThanOrEqual(gallery.frame.maxX, viewport.maxX)
            XCTAssertTrue(picker.isHittable)
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = "Library grid \(size.rawValue)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            app.terminate()
        }
    }

    func testChangingLayoutKeepsMiddleGalleryAndSearchSurvivesDetailReturn() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        try launchFavorites(app)
        defer { app.terminate() }
        let picker = app.buttons[AccessibilityIdentifiers.galleryLayout(scope: "favorites")]
        picker.tapWhenHittable("Favorites layout")
        app.buttons["List"].tapWhenHittable("Favorites Row")
        let gallery = app.staticTexts["Library Study 12"].firstMatch
        let content = app.descendants(matching: .any)[AccessibilityIdentifiers.favoritesGalleryList].firstMatch
        for _ in 0..<12 where !gallery.isHittable {
            content.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(gallery.isHittable, "The row list must reach a middle gallery.")
        let candidates = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", AccessibilityIdentifiers.galleryListItemPrefix
        ))
        let visibleFrame = app.windows.firstMatch.frame
        let navigationBottom = app.requireLibraryNavigationTitle("Favorites").frame.maxY
        let tabs = app.tabBars.firstMatch
        let bottom = tabs.exists && tabs.frame.minY > visibleFrame.midY ? tabs.frame.minY : visibleFrame.maxY
        let anchor = try XCTUnwrap(candidates.allElementsBoundByIndex.first(where: {
            $0.isHittable && $0.frame.midY > navigationBottom && $0.frame.midY < bottom
        }))
        let anchorID = anchor.identifier
        picker.tapWhenHittable("Switch a scrolled list")
        app.buttons["Grid"].tapWhenHittable("Grid")
        XCTAssertTrue(app.buttons[anchorID].waitForExistence(timeout: 5))
        XCTAssertTrue(
            app.buttons[anchorID].waitUntilHittable(timeout: 5),
            "Switching layouts must retain the visible gallery anchor."
        )
        picker.tapWhenHittable("Restore rows")
        app.buttons["List"].tapWhenHittable("List")
        let restored = app.buttons[anchorID]
        XCTAssertTrue(
            restored.waitUntilHittable(timeout: 5),
            "Switching back to rows must retain the visible gallery anchor."
        )
        // The anchor returns as the first row below the navigation bar, complete and clear of both bars.
        let restoredTop = app.requireLibraryNavigationTitle("Favorites").frame.maxY
        let restoredFrame = restored.frame
        XCTAssertGreaterThanOrEqual(
            restoredFrame.minY, restoredTop - 1, "The navigation bar must not cover the anchor."
        )
        XCTAssertLessThanOrEqual(restoredFrame.maxY, bottom + 1, "The tab bar must not cover the anchor.")
        XCTAssertLessThan(
            restoredFrame.minY, restoredTop + restoredFrame.height / 2,
            "The anchor must return to the top of the list, not merely somewhere on screen."
        )
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Library row restored after grid"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let search = app.searchFields.firstMatch
        for _ in 0..<12 where !search.isHittable {
            content.swipeDown(velocity: .slow)
        }
        search.tapWhenHittable("Favorites search")
        search.typeText("Library")
        app.buttons[AccessibilityIdentifiers.galleryListItem(id: "1001")]
            .tapGalleryOutsideCover("Open a searched gallery")
        let detail = app.descendants(matching: .any)[AccessibilityIdentifiers.galleryView].firstMatch
        XCTAssertTrue(detail.waitForExistence(timeout: 10))
        app.returnFromGalleryDetail()
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertEqual(search.value as? String, "Library")
    }

    /// G-11-7, in the List layout: the page after the first holds only galleries already listed, and only the site's
    /// cursor on that page leads on (`UITestStubURLProtocol.libraryFixtureName(next:)`).
    func testListLoadsPastARepeatedPage() throws {
        try loadPastARepeatedPage(layout: "List")
    }

    /// G-11-7, in the Grid layout. The two layouts load their next page from different views, so each is driven.
    func testGridLoadsPastARepeatedPage() throws {
        try loadPastARepeatedPage(layout: "Grid")
    }

    private func loadPastARepeatedPage(layout: String) throws {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        try launchFavorites(app)
        defer { app.terminate() }
        app.buttons[AccessibilityIdentifiers.galleryLayout(scope: "favorites")].tapWhenHittable("Favorites layout")
        app.buttons[layout].tapWhenHittable(layout)
        let content = app.descendants(matching: .any)[AccessibilityIdentifiers.favoritesGalleryList].firstMatch
        let nextPage = app.buttons[AccessibilityIdentifiers.galleryListItem(id: "1025")]
        for _ in 0..<20 where !nextPage.isHittable {
            content.swipeUp(velocity: .fast)
        }
        XCTAssertTrue(nextPage.isHittable, "The \(layout) layout stopped at the page of galleries already listed.")
        XCTAssertEqual(app.buttons.matching(identifier: AccessibilityIdentifiers.galleryListItem(id: "1025")).count, 1)
    }

    private func launchFavorites(_ app: XCUIApplication) throws {
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "favorites",
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session"
        ])
        XCTAssertTrue(
            app.buttons[AccessibilityIdentifiers.galleryLayout(scope: "favorites")].waitForExistence(timeout: 15)
        )
        XCTAssertTrue(app.staticTexts["Library Study 01"].firstMatch.waitForExistence(timeout: 15))
    }
}
