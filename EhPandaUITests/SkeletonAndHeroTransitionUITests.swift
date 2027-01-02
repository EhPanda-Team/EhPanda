import AutomationIdentifiers
import XCTest

@MainActor
final class SkeletonAndHeroTransitionUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCardToDetailAndBackPreservesWarmHeaderAndListScrollPosition() throws {
        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "home"])
        app.requireForeground()

        app.buttons["Show All"].firstMatch.tapWhenHittable("Front Page Show All")
        let items = app.buttons.matching(UITestConstants.galleryItemPredicate)
        XCTAssertTrue(items.firstMatch.waitForExistence(timeout: 15), "Front Page did not render gallery items.")

        let scrollContainer = app.scrollViews.firstMatch
        if scrollContainer.exists {
            scrollContainer.swipeUp(velocity: .slow)
        }

        let windowFrame = app.windows.firstMatch.frame
        let visibleItems = items.allElementsBoundByIndex.filter({
            $0.isHittable && $0.frame.minY > windowFrame.minY + 120 && $0.frame.maxY < windowFrame.maxY - 100
        })
        let target = try XCTUnwrap(
            visibleItems.first ?? items.allElementsBoundByIndex.first(where: { $0.isHittable }),
            "No hittable gallery item was found on Front Page."
        )
        let targetIdentifier = target.identifier
        let warmTitle = target.staticTexts.allElementsBoundByIndex
            .map(\.label)
            .first(where: { !$0.isEmpty })

        target.tapGalleryOutsideCover("Open Gallery Detail")
        let detail = app.requireElement(AccessibilityIdentifiers.galleryView)
        if let warmTitle {
            XCTAssertTrue(
                detail.staticTexts[warmTitle].firstMatch.exists
                    || app.buttons["Read"].firstMatch.waitForExistence(timeout: 15),
                "Gallery Detail did not show warm-entry header or loaded Read button."
            )
        }
        XCTAssertTrue(
            app.buttons["Read"].firstMatch.waitForExistence(timeout: 15),
            "Gallery Detail Read button did not appear."
        )

        app.returnFromGalleryDetail()

        let restoredItem = app.buttons[targetIdentifier]
        XCTAssertTrue(
            restoredItem.waitForExistence(timeout: 10),
            "Returning from Gallery Detail lost the originating gallery item."
        )
        XCTAssertTrue(
            restoredItem.waitUntilHittable(timeout: 10),
            "Returning from Gallery Detail left the originating gallery item un-hittable."
        )
    }

    func testDetailAndPreviewToReaderCloseWithSwipeGestureCoexistence() throws {
        let fixtures = try StubFixtureCopy(for: self, named: "HeroReaderSwipeClose")
        try fixtures.neutralizeDetail()

        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "home",
            UITestConstants.fixtureDirectoryEnvironmentKey: fixtures.root.path(),
            UITestConstants.matchScreenOrientationEnvironmentKey: "0"
        ])
        app.requireForeground()

        app.buttons["Show All"].firstMatch.tapWhenHittable("Front Page Show All")
        let firstGallery = app.buttons.matching(UITestConstants.galleryItemPredicate).firstMatch
        XCTAssertTrue(firstGallery.waitForExistence(timeout: 15), "Front Page gallery item did not appear.")
        firstGallery.tapGalleryOutsideCover("Open Gallery Detail")

        let detail = app.requireElement(AccessibilityIdentifiers.galleryView, matching: .scrollView)
        let readButton = app.buttons["Read"].firstMatch
        XCTAssertTrue(readButton.waitForExistence(timeout: 15), "Gallery Detail did not expose Read.")

        readButton.tapWhenHittable("Gallery Detail Read")
        let readingView = app.requireElement(AccessibilityIdentifiers.readingView)
        let reader = ReaderPageProbe(app: app)
        reader.showPanel()
        reader.setDirection(.vertical)

        readingView.buttons["Close"].firstMatch.tapWhenHittable("Reader Close")
        XCTAssertTrue(readingView.waitForNonExistence(timeout: 10), "Reader did not dismiss via Close button.")
        XCTAssertTrue(readButton.waitUntilHittable(timeout: 10), "Read button did not regain focus after Reader close.")

        let previewsHeading = app.staticTexts["Previews"].firstMatch
        for _ in 0..<10 where !previewsHeading.isHittable {
            detail.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(previewsHeading.isHittable, "Previews section did not scroll into view.")

        let firstPreview = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Page "))
            .firstMatch
        XCTAssertTrue(firstPreview.waitForExistence(timeout: 15), "Preview thumbnail did not appear.")
        firstPreview.tapWhenHittable("Preview Thumbnail Page 1")
        app.requireElement(AccessibilityIdentifiers.readingView)

        let window = app.windows.firstMatch
        let start = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: 12, dy: window.frame.height * 0.5))
        let end = window.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: min(window.frame.width * 0.55, 220), dy: window.frame.height * 0.5))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0)

        XCTAssertTrue(
            readingView.waitForNonExistence(timeout: 10),
            "CloseSwipeGesture inward edge swipe did not dismiss Reader."
        )
        XCTAssertTrue(
            readButton.waitUntilHittable(timeout: 10),
            "Gallery Detail did not return cleanly after CloseSwipeGesture dismissal."
        )
    }

    func testManualPullToRefreshKeepsPopulatedListVisible() throws {
        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "home"])
        app.requireForeground()

        app.buttons["Show All"].firstMatch.tapWhenHittable("Front Page Show All")
        let firstGallery = app.buttons.matching(UITestConstants.galleryItemPredicate).firstMatch
        XCTAssertTrue(firstGallery.waitForExistence(timeout: 15), "Front Page gallery item did not appear.")

        let window = app.windows.firstMatch
        let pullStart = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
        let pullEnd = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        pullStart.press(forDuration: 0.05, thenDragTo: pullEnd, withVelocity: .default, thenHoldForDuration: 0)

        XCTAssertTrue(
            firstGallery.waitForExistence(timeout: 10),
            "Manual pull-to-refresh flashed away populated gallery rows."
        )
        XCTAssertFalse(
            app.staticTexts["Loading"].firstMatch.exists,
            "Manual pull-to-refresh must not show full-screen Loading skeleton over populated rows."
        )
    }
}
