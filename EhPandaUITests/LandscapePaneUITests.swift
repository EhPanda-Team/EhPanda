import AutomationIdentifiers
import UIKit
import XCTest

@MainActor
final class LandscapePaneUITests: XCTestCase {
    nonisolated private var isDuo: Bool { ProcessInfo.processInfo.environment["EHPANDA_DUO_UI_TESTS"] == "1" }

    override func setUpWithError() throws {
        continueAfterFailure = false
        // The iPad's plan (`UITests-iPad.xctestplan`) sets `EHPANDA_IPAD_UI_TESTS`, and the Duo's runner
        // (`Scripts/run-duo-ui-tests.py`) sets `EHPANDA_DUO_UI_TESTS`: nobody has to remember either.
        try XCTSkipUnless(isDuo || ProcessInfo.processInfo.environment["EHPANDA_IPAD_UI_TESTS"] == "1")
    }

    private func prepareLandscape() throws {
        if isDuo {
            try DuoPose.set(.open)
            try DuoPose.set(.portrait)
        } else {
            XCUIDevice.shared.orientation = .landscapeLeft
        }
    }

    func testHomeAndNestedSheetsUseOppositeHalves() throws {
        try XCTSkipUnless(isDuo)
        try prepareLandscape()
        let app = XCUIApplication()
        try app.launchStubbed()
        let window = app.windows.firstMatch
        let left = app.requireElement(AccessibilityIdentifiers.homeLeftPane, matching: .scrollView)
        let right = app.requireElement(AccessibilityIdentifiers.homeRightPane, matching: .scrollView)
        XCTAssertGreaterThan(window.frame.width, window.frame.height)
        XCTAssertEqual(left.frame.maxX, window.frame.midX, accuracy: 1)
        XCTAssertEqual(right.frame.minX, window.frame.midX, accuracy: 1)
        print("CAPTURE_LANDSCAPE_HOME")
        let title = app.navigationBars["Home"].staticTexts["Home"]
        let titleFrame = title.frame
        right.swipeUp()
        XCTAssertEqual(title.frame, titleFrame)
        left.buttons["Show All"].firstMatch.tapWhenHittable("Front Page")
        let frontPage = app.navigationBars["Front Page"]
        XCTAssertTrue(frontPage.waitForExistence(timeout: 10))
        XCTAssertGreaterThanOrEqual(frontPage.frame.minX, window.frame.midX)
        print("CAPTURE_LANDSCAPE_SHEET")
        app.buttons.matching(UITestConstants.galleryItemPredicate).firstMatch.tapGalleryOutsideCover("Gallery")
        let detail = app.requireElement(AccessibilityIdentifiers.galleryView, matching: .scrollView)
        XCTAssertLessThanOrEqual(detail.frame.maxX, window.frame.midX)
        let sheetClose = try XCTUnwrap(app.buttons.matching(identifier: "Close").allElementsBoundByIndex.first {
            $0.isHittable && $0.frame.midX < window.frame.midX
        })
        sheetClose.tapWhenHittable("Detail Close")
        XCTAssertTrue(frontPage.exists)
    }

    func testPadHomeKeepsSinglePaneAcrossRotationAndTextSizes() throws {
        try XCTSkipUnless(!isDuo)
        let originalOrientation = XCUIDevice.shared.orientation
        addTeardownBlock { XCUIDevice.shared.orientation = originalOrientation }
        let sizes: [UIContentSizeCategory] = [
            .large, .accessibilityMedium, .accessibilityExtraLarge, .accessibilityExtraExtraExtraLarge
        ]
        for size in sizes {
            XCUIDevice.shared.orientation = .landscapeLeft
            let app = XCUIApplication()
            app.launchArguments = ["-UIPreferredContentSizeCategoryName", size.rawValue]
            try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "home"])
            defer { app.terminate() }
            assertSingleHomePane(in: app)
            if size == .large {
                let sections = app.scrollViews[AccessibilityIdentifiers.homeSections]
                let showAll = sections.buttons["Show All"].firstMatch
                for _ in 0..<6 where !showAll.isHittable { sections.swipeUp() }
                showAll.tapWhenHittable("Front Page from single-pane Home")
                let frontPage = app.navigationBars["Front Page"]
                XCTAssertTrue(frontPage.waitForExistence(timeout: 10))
                let window = app.windows.firstMatch.frame
                XCTAssertLessThan(frontPage.frame.minX, window.midX)
                XCTAssertGreaterThan(frontPage.frame.maxX, window.midX)
                frontPage.buttons["Home"].tapWhenHittable("Return to Home")
                assertSingleHomePane(in: app)
            }
            XCUIDevice.shared.orientation = .portrait
            assertSingleHomePane(in: app, landscape: false)
            XCUIDevice.shared.orientation = .landscapeLeft
            assertSingleHomePane(in: app)
            let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            screenshot.name = "iPad single-pane Home \(size.rawValue)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
            app.terminate()
        }
    }

    func testWideSlideshowRevealsNeighborsAndPreservesSelectionAcrossRotation() throws {
        try XCTSkipUnless(!isDuo)
        // `HomeSlideshowSizing` caps the card at the owner's 751-point reference in a wide window.
        let landscapeCardWidth: CGFloat = 751
        let originalOrientation = XCUIDevice.shared.orientation
        addTeardownBlock { XCUIDevice.shared.orientation = originalOrientation }
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        try app.launchStubbed(extraEnvironment: ["EHPANDA_AUTOMATION_TAB": "home"])
        let carousel = app.requireElement(AccessibilityIdentifiers.homeCarousel, matching: .scrollView)
        let landscape = try centeredSlideshowCard(in: carousel, width: landscapeCardWidth)
        let initialLabel = landscape.card.label
        let initialHeight = landscape.card.frame.height
        let carouselFrame = landscape.slideshow.frame
        let visible = landscape.slideshow.cards.map(\.frame).filter {
            $0.intersects(carouselFrame) && $0.width > 0
        }
        XCTAssertTrue(visible.contains {
            $0.midX < carouselFrame.midX && $0.maxX > carouselFrame.minX + 100
        })
        XCTAssertTrue(visible.contains {
            $0.midX > carouselFrame.midX && $0.minX < carouselFrame.maxX - 100
        })
        let landscapeShot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        landscapeShot.name = "Selected A landscape slideshow with neighboring cards"
        landscapeShot.lifetime = .keepAlways
        add(landscapeShot)

        XCUIDevice.shared.orientation = .portrait
        assertSingleHomePane(in: app, landscape: false)
        let portraitCard = try centeredSlideshowCard(in: carousel, width: app.windows.firstMatch.frame.width * 0.9)
        XCTAssertEqual(portraitCard.card.label, initialLabel)
        XCTAssertEqual(portraitCard.card.frame.height, initialHeight, accuracy: 1)
        let portrait = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        portrait.name = "Selected A preserves portrait slideshow"
        portrait.lifetime = .keepAlways
        add(portrait)

        XCUIDevice.shared.orientation = .landscapeLeft
        assertSingleHomePane(in: app)
        XCTAssertEqual(try centeredSlideshowCard(in: carousel, width: landscapeCardWidth).card.label, initialLabel)
        carousel.swipeLeft()
        let nextCard = try centeredSlideshowCard(in: carousel, width: landscapeCardWidth)
        XCTAssertNotEqual(nextCard.card.label, initialLabel)
        carousel.swipeRight()
        XCTAssertEqual(try centeredSlideshowCard(in: carousel, width: landscapeCardWidth).card.label, initialLabel)
    }

    private struct SlideshowCard {
        let label: String
        let frame: CGRect
    }

    private struct Slideshow {
        let frame: CGRect
        let cards: [SlideshowCard]
    }

    /// The carousel's frame and its cards' labels and frames, from one snapshot. A hierarchy that changes between
    /// the reads of an element-by-element query makes XCTest record a failure, and on a loaded runner each of those
    /// reads takes seconds. A snapshot that cannot be taken reads as nothing yet, so the caller's wait tries again.
    private func slideshow(of carousel: XCUIElement) -> Slideshow? {
        let snapshot: any XCUIElementSnapshot
        do {
            snapshot = try carousel.snapshot()
        } catch {
            return nil
        }
        func buttons(in element: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] {
            element.children.flatMap { child in
                (child.elementType == .button ? [child] : []) + buttons(in: child)
            }
        }
        return Slideshow(
            frame: snapshot.frame,
            cards: buttons(in: snapshot).map({ SlideshowCard(label: $0.label, frame: $0.frame) })
        )
    }

    /// The card centred in the carousel, with the reading it was found in. Polled for up to the time the hosted
    /// runner needs to settle a screen: a loaded runner takes seconds to read the carousel once.
    private func centeredSlideshowCard(
        in carousel: XCUIElement, width: CGFloat
    ) throws -> (card: SlideshowCard, slideshow: Slideshow) {
        var found: (card: SlideshowCard, slideshow: Slideshow)?
        let centered = Polling.wait(timeout: Polling.settleTimeout) {
            guard let slideshow = slideshow(of: carousel) else { return false }
            let card = slideshow.cards.first {
                !$0.frame.isEmpty && abs($0.frame.midX - slideshow.frame.midX) < 1 && abs($0.frame.width - width) < 1
            }
            found = card.map({ ($0, slideshow) })
            return card != nil
        }
        XCTAssertTrue(centered, "No slideshow card of width \(width) is centred in the carousel.")
        return try XCTUnwrap(found)
    }

    func testHomePreservesOriginalTitlesAndSectionLayout() throws {
        try XCTSkipUnless(!isDuo)
        let originalOrientation = XCUIDevice.shared.orientation
        addTeardownBlock { XCUIDevice.shared.orientation = originalOrientation }
        XCUIDevice.shared.orientation = .landscapeLeft
        let fixtures = try StubFixtureCopy(for: self, named: "HomeTitles")
        // Front Page intentionally deduplicates titles, so each fixture must keep its own title.
        let count = try fixtures.retitle(listNamed: "FrontPageList.html") { index, _ in
            "[Studio] Home Study \(index + 1) [English]"
        }
        XCTAssertGreaterThan(count, 1)
        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "home", UITestConstants.fixtureDirectoryEnvironmentKey: fixtures.root.path()
        ])
        assertSingleHomePane(in: app)
        let prefixes = [
            AccessibilityIdentifiers.homeSlideshowTitlePrefix,
            AccessibilityIdentifiers.homeFrontPageTitlePrefix,
            AccessibilityIdentifiers.homeRankingTitlePrefix
        ]
        for prefix in prefixes {
            let isFrontPage = prefix == AccessibilityIdentifiers.homeFrontPageTitlePrefix
            let type: XCUIElement.ElementType = isFrontPage ? .button : .staticText
            let title = app.descendants(matching: type)
                .matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
            XCTAssertTrue(title.waitForExistence(timeout: 10), prefix)
            let pattern = #"^\[Studio\] Home Study [0-9]+ \[English\](?:,|$)"#
            XCTAssertNotNil(
                title.label.range(of: pattern, options: .regularExpression), "\(prefix): \(title.label)"
            )
        }
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = "Home sections preserve original titles"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let covers = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", AccessibilityIdentifiers.homeFrontPageTitlePrefix)
        )
        let firstRow = covers.allElementsBoundByIndex.prefix(4).map(\.frame)
        XCTAssertEqual(firstRow.count, 4)
        let firstTop = try XCTUnwrap(firstRow.first).minY
        for frame in firstRow { XCTAssertEqual(frame.minY, firstTop, accuracy: 1) }
        let history = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "History")).firstMatch
        let sections = app.scrollViews[AccessibilityIdentifiers.homeSections]
        for _ in 0..<12 where !history.isHittable { sections.swipeUp() }
        XCTAssertTrue(history.isHittable)
        let window = app.windows.firstMatch.frame
        let historyFrame = history.frame
        for name in ["Popular", "Watched", "History"] {
            let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
            XCTAssertTrue(card.isHittable, name)
            let frame = card.frame
            XCTAssertEqual(frame.minY, historyFrame.minY, accuracy: 1, name)
            XCTAssertGreaterThanOrEqual(frame.minX, window.minX, name)
            XCTAssertLessThanOrEqual(frame.maxX, window.maxX + 1, name)
        }
        let lowerSections = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        lowerSections.name = "Home B Toplists and Other sections"
        lowerSections.lifetime = .keepAlways
        add(lowerSections)
    }

    private func assertSingleHomePane(in app: XCUIApplication, landscape: Bool = true) {
        let orientation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let frame = app.windows.firstMatch.frame
            return landscape ? frame.width > frame.height : frame.height > frame.width
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [orientation], timeout: 5), .completed)
        let sections = app.scrollViews[AccessibilityIdentifiers.homeSections]
        XCTAssertTrue(sections.waitForExistence(timeout: 15))
        XCTAssertFalse(app.scrollViews[AccessibilityIdentifiers.homeLeftPane].exists)
        XCTAssertFalse(app.scrollViews[AccessibilityIdentifiers.homeRightPane].exists)
        let window = app.windows.firstMatch.frame
        XCTAssertLessThan(sections.frame.minX, window.midX)
        XCTAssertGreaterThan(sections.frame.maxX, window.midX)
        XCTAssertTrue(app.navigationBars.staticTexts["Home"].firstMatch.waitForNonExistence(timeout: 5))
        let reload = app.navigationBars.buttons["Reload"].firstMatch
        XCTAssertTrue(reload.isHittable)
        // A controller beside Home's stack stops the top tab bar from hosting its bar in the same row.
        let tab = app.buttons["Home"].firstMatch.frame
        XCTAssertTrue((tab.minY...tab.maxY).contains(reload.frame.midY), "Reload \(reload.frame), tab \(tab)")
    }

    func testReaderControlsMoveAndKeepTheirSideAfterRotation() throws {
        try prepareLandscape()
        let app = XCUIApplication()
        try app.openReaderCold()
        ReaderPageProbe(app: app).showPanel()
        assertControls(in: app, onLeft: false)
        print("CAPTURE_READER_RIGHT")
        app.buttons[AccessibilityIdentifiers.readingMoveControls].tapWhenHittable("Move controls left")
        assertControls(in: app, onLeft: true)
        print("CAPTURE_READER_LEFT")
        if isDuo { try DuoPose.set(.landscape) } else { XCUIDevice.shared.orientation = .portrait }
        XCTAssertTrue(app.buttons[AccessibilityIdentifiers.readingMoveControls].waitForNonExistence(timeout: 5))
        if isDuo { try DuoPose.set(.portrait) } else { XCUIDevice.shared.orientation = .landscapeLeft }
        assertControls(in: app, onLeft: true)
        app.buttons[AccessibilityIdentifiers.readingMoveControls].tapWhenHittable("Move controls right")
        assertControls(in: app, onLeft: false)
    }

    private func assertControls(in app: XCUIApplication, onLeft: Bool) {
        ReaderPageProbe(app: app).showPanel()
        let panel = app.requireElement(AccessibilityIdentifiers.readingLowerPanel)
        let move = app.buttons[AccessibilityIdentifiers.readingMoveControls]
        XCTAssertTrue(move.waitForExistence(timeout: 5))
        let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            let middle = app.windows.firstMatch.frame.midX
            return onLeft ? panel.frame.maxX <= middle + 1 : panel.frame.minX >= middle - 1
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 5), .completed)
        let middle = app.windows.firstMatch.frame.midX
        if onLeft {
            XCTAssertGreaterThanOrEqual(move.frame.minX, middle)
        } else {
            XCTAssertLessThanOrEqual(move.frame.maxX, middle)
        }
        XCTAssertTrue(move.isHittable)
        XCTAssertEqual(move.label, onLeft ? "Move controls right" : "Move controls left")
        XCTAssertEqual(
            move.frame.height, app.otherElements[AccessibilityIdentifiers.readingSliderRow].frame.height, accuracy: 1
        )
        XCTAssertGreaterThanOrEqual(move.frame.height, 44)
        XCTAssertTrue(panel.sliders.firstMatch.isHittable)
        let close = panel.buttons["Close"]
        XCTAssertEqual(close.exists, !isDuo)
        if !isDuo {
            XCTAssertTrue(close.isHittable)
            XCTAssertEqual(
                close.frame.midX, app.otherElements[AccessibilityIdentifiers.readingSliderRow].frame.midX, accuracy: 1
            )
            XCTAssertLessThan(close.frame.maxY, app.otherElements[AccessibilityIdentifiers.readingSliderRow].frame.minY)
        }
        XCTAssertEqual(
            app.otherElements[AccessibilityIdentifiers.readingView].buttons.matching(identifier: "Close").count,
            isDuo ? 1 : 2
        )
    }
}
