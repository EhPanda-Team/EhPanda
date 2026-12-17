import AutomationIdentifiers
import UIKit
import XCTest

@MainActor
final class GallerySheetResizePadUITests: XCTestCase {
    private enum Copy {
        static let showAll = "Show All"
        static let galleryInfo = "Gallery Info"
        static let tagChip = "non-h imageset"
        static let findSimilar = "Find Similar"
        static let layout = "Layout"
        static let grid = "Grid"
        static let backButton = "BackButton"
        static let accessibility5 = "UICTContentSizeCategoryAccessibilityXXXL"
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testGallerySheetGrowsForTagSearchStaysAcrossNestedPushAndShrinksAfterBack() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("Gallery sheet resizing requires a regular-width iPad window.")
        }

        let originalOrientation = XCUIDevice.shared.orientation
        addTeardownBlock { XCUIDevice.shared.orientation = originalOrientation }
        XCUIDevice.shared.orientation = .landscapeLeft

        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        try app.launchStubbed()
        app.requireForeground()

        let rootDetail = openTabModalGallery(in: app)
        let initialWidth = try settledWidth(of: rootDetail, label: "initial form sheet")
        XCTAssertGreaterThan(initialWidth, 300, "Form sheet width was unexpectedly narrow: \(initialWidth).")
        keepScreenshot("01-initial-form-sheet")

        // Non-search pushes keep the form size (D-11).
        let galleryInfoButton = app.buttons[Copy.galleryInfo].firstMatch
        revealElement(galleryInfoButton, in: rootDetail)
        galleryInfoButton.tapWhenHittable(Copy.galleryInfo)
        XCTAssertTrue(
            app.navigationBars[Copy.galleryInfo].waitForExistence(timeout: 15),
            "Gallery Info did not push."
        )
        let infoBarWidth = try settledWidth(of: app.navigationBars[Copy.galleryInfo], label: "Gallery Info sheet")
        XCTAssertEqual(infoBarWidth, initialWidth, accuracy: 2, "Non-search push changed sheet width.")

        tapBack(in: app)
        app.requireLoadedGalleryDetail()

        // Pushing Detail Search via a tag chip grows the sheet to page size (D-10, D-13).
        pushTagSearch(in: app, from: rootDetail)
        let firstResult = app.buttons.matching(UITestConstants.galleryItemPredicate).firstMatch
        XCTAssertTrue(firstResult.waitForExistence(timeout: 15), "Detail Search did not render gallery results.")

        let expandedWidth = try waitForSheetWidth(
            of: searchNavigationBar(in: app),
            label: "expanded page sheet",
            matching: { $0 > initialWidth + 150 }
        )
        keepScreenshot("02-expanded-search-sheet")

        // Nested push onto a gallery keeps the page size while a search remains in the path (D-11).
        firstResult.tapGalleryOutsideCover("Detail Search result")
        let nestedDetail = app.requireLoadedGalleryDetail()
        let nestedWidth = try settledWidth(of: nestedDetail, label: "nested gallery inside expanded sheet")
        XCTAssertEqual(nestedWidth, expandedWidth, accuracy: 2, "Nested gallery push shrank the expanded sheet.")
        keepScreenshot("03-nested-gallery-sheet")

        // Popping back to Detail Search keeps the page size (D-11).
        tapBack(in: app)
        XCTAssertTrue(firstResult.waitForExistence(timeout: 15), "Back did not return to Detail Search.")
        let returnedSearchWidth = try settledWidth(of: searchNavigationBar(in: app), label: "returned Detail Search")
        XCTAssertEqual(returnedSearchWidth, expandedWidth, accuracy: 2, "Returning to search changed sheet width.")

        // Popping the last search shrinks the sheet back to form size after Back finishes (D-11).
        tapBack(in: app)
        let finalDetail = app.requireLoadedGalleryDetail()
        let finalWidth = try waitForSheetWidth(
            of: finalDetail,
            label: "shrunk form sheet",
            matching: { abs($0 - initialWidth) <= 2 }
        )
        XCTAssertEqual(finalWidth, initialWidth, accuracy: 2, "Sheet did not return to form width after Back.")
        keepScreenshot("04-shrunk-form-sheet")
    }

    func testDetailSearchGridAtAccessibilitySizeKeepsPinnedNavBarAndCellLayout() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("Detail Search iPad grid check requires an iPad window.")
        }

        let originalOrientation = XCUIDevice.shared.orientation
        addTeardownBlock { XCUIDevice.shared.orientation = originalOrientation }
        XCUIDevice.shared.orientation = .landscapeLeft

        let app = XCUIApplication()
        addTeardownBlock { app.terminate() }
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", Copy.accessibility5]
        let galleryURL = try XCTUnwrap(UITestConstants.galleryURL(scheme: "ehpanda"))
        try app.openCold(galleryURL)
        app.requireForeground()

        let rootDetail = app.requireLoadedGalleryDetail()
        let initialWidth = try settledWidth(of: rootDetail, label: "AX5 initial form sheet")

        pushTagSearch(in: app, from: rootDetail)
        let firstResult = app.buttons.matching(UITestConstants.galleryItemPredicate).firstMatch
        XCTAssertTrue(firstResult.waitForExistence(timeout: 15), "AX5 Detail Search did not render gallery results.")

        _ = try waitForSheetWidth(
            of: searchNavigationBar(in: app),
            label: "AX5 expanded page sheet",
            matching: { $0 > initialWidth + 150 }
        )

        switchSearchToGridMode(in: app)

        let titlePredicate = NSPredicate(format: "identifier BEGINSWITH %@", "gallery-grid-title-")
        let firstTitle = app.staticTexts.matching(titlePredicate).firstMatch
        XCTAssertTrue(firstTitle.waitForExistence(timeout: 15), "AX5 Detail Search grid did not render a title.")

        let navBar = searchNavigationBar(in: app)
        let navMinYBefore = navBar.frame.minY
        let sheetMinX = navBar.frame.minX
        let sheetMaxX = navBar.frame.maxX

        let titleFrame = firstTitle.frame
        XCTAssertGreaterThan(titleFrame.height, 0, "AX5 grid title has zero height.")
        XCTAssertGreaterThanOrEqual(titleFrame.minX, sheetMinX - 1, "AX5 grid title clipped past leading edge.")
        XCTAssertLessThanOrEqual(titleFrame.maxX, sheetMaxX + 1, "AX5 grid title clipped past trailing edge.")

        // Scroll the grid and verify the navigation bar stays pinned at the top of the sheet.
        let scrollStart = navBar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
            .withOffset(CGVector(dx: 0, dy: 300))
        scrollStart.press(
            forDuration: 0.05,
            thenDragTo: scrollStart.withOffset(CGVector(dx: 0, dy: -240)),
            withVelocity: .slow,
            thenHoldForDuration: 0.1
        )
        let navMinYAfter = try settledMinY(of: navBar, label: "AX5 nav bar after scroll")
        XCTAssertEqual(navMinYAfter, navMinYBefore, accuracy: 1, "AX5 Detail Search nav bar moved while scrolling.")
        keepScreenshot("05-ax5-detail-search-grid")
    }

    // MARK: Helpers

    private func openTabModalGallery(in app: XCUIApplication) -> XCUIElement {
        let showAllButton = app.buttons[Copy.showAll].firstMatch
        XCTAssertTrue(showAllButton.waitForExistence(timeout: 15), "Home did not render its Front Page section.")
        showAllButton.tapWhenHittable(Copy.showAll)

        let firstGalleryRow = app.buttons.matching(UITestConstants.galleryItemPredicate).firstMatch
        XCTAssertTrue(firstGalleryRow.waitForExistence(timeout: 15), "Front Page list did not render a gallery row.")
        firstGalleryRow.tapGalleryOutsideCover("Front Page gallery")
        return app.requireLoadedGalleryDetail()
    }

    private func pushTagSearch(in app: XCUIApplication, from detail: XCUIElement) {
        let tagButton = app.buttons[Copy.tagChip].firstMatch
        revealElement(tagButton, in: detail)
        if tagButton.exists {
            tagButton.tapWhenHittable(Copy.tagChip)
        } else {
            let findSimilar = app.buttons[Copy.findSimilar].firstMatch
            revealElement(findSimilar, in: detail)
            findSimilar.tapWhenHittable(Copy.findSimilar)
        }
    }

    private func revealElement(_ element: XCUIElement, in container: XCUIElement) {
        for _ in 0..<8 {
            guard element.exists, !element.frame.isEmpty else {
                dragVertically(in: container, upward: true)
                continue
            }
            let frame = element.frame
            let bounds = container.frame
            let safeTop = bounds.minY + 64
            let safeBottom = bounds.maxY - 24
            if frame.maxY > safeBottom {
                dragVertically(in: container, upward: true)
            } else if frame.minY < safeTop {
                dragVertically(in: container, upward: false)
            } else if frame.maxX > bounds.maxX - 16 {
                let normalizedY = min(0.85, max(0.15, (frame.midY - bounds.minY) / bounds.height))
                let start = container.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: normalizedY))
                let end = container.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: normalizedY))
                start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            } else if frame.minX < bounds.minX + 16 {
                let normalizedY = min(0.85, max(0.15, (frame.midY - bounds.minY) / bounds.height))
                let start = container.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: normalizedY))
                let end = container.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: normalizedY))
                start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            } else {
                return
            }
        }
    }

    private func dragVertically(in container: XCUIElement, upward: Bool) {
        let start = container.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: upward ? 0.72 : 0.28))
        let end = container.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: upward ? 0.28 : 0.72))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
    }

    private func keepScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func switchSearchToGridMode(in app: XCUIApplication) {
        let navBar = searchNavigationBar(in: app)
        let overflow = navBar.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
        if overflow.waitForExistence(timeout: 5) {
            overflow.tapWhenHittable("Detail Search overflow menu")
        }
        let layoutByID = app.buttons[AccessibilityIdentifiers.galleryLayout(scope: "search")].firstMatch
        let layoutByLabel = app.buttons[Copy.layout].firstMatch
        if layoutByID.waitForExistence(timeout: 3) {
            layoutByID.tapWhenHittable("Search layout picker")
        } else if layoutByLabel.waitForExistence(timeout: 5) {
            layoutByLabel.tapWhenHittable(Copy.layout)
        }
        let gridButton = app.buttons[Copy.grid].firstMatch
        gridButton.tapWhenHittable(Copy.grid)
    }

    private func searchNavigationBar(in app: XCUIApplication) -> XCUIElement {
        let tagBar = app.navigationBars.containing(
            NSPredicate(format: "identifier CONTAINS %@", Copy.tagChip)
        ).firstMatch
        if tagBar.exists {
            return tagBar
        }
        let count = app.navigationBars.count
        return count > 0 ? app.navigationBars.element(boundBy: count - 1) : app.navigationBars.firstMatch
    }

    private func tapBack(in app: XCUIApplication) {
        let back = app.buttons[Copy.backButton].firstMatch
        if back.waitForExistence(timeout: 5) {
            back.tapWhenHittable("Back")
            return
        }
        let navBar = app.navigationBars.element(boundBy: max(0, app.navigationBars.count - 1))
        navBar.buttons.firstMatch.tapWhenHittable("Back")
    }

    private func settledWidth(
        of element: XCUIElement,
        label: String,
        timeout: TimeInterval = 15,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> CGFloat {
        var previous: CGFloat?
        var resolved: CGFloat?
        let settled = Polling.wait(timeout: timeout, minimumSamples: 2, interval: 0.25) {
            guard element.exists else { return false }
            let width = element.frame.width
            guard width > 0 else { return false }
            defer { previous = width }
            guard let previous, abs(width - previous) <= 0.5 else { return false }
            resolved = width
            return true
        }
        XCTAssertTrue(settled, "Width of \(label) did not settle.", file: file, line: line)
        return try XCTUnwrap(resolved, file: file, line: line)
    }

    private func settledMinY(
        of element: XCUIElement,
        label: String,
        timeout: TimeInterval = 15,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> CGFloat {
        var previous: CGFloat?
        var resolved: CGFloat?
        let settled = Polling.wait(timeout: timeout, minimumSamples: 2, interval: 0.25) {
            guard element.exists else { return false }
            let minY = element.frame.minY
            defer { previous = minY }
            guard let previous, abs(minY - previous) <= 0.5 else { return false }
            resolved = minY
            return true
        }
        XCTAssertTrue(settled, "minY of \(label) did not settle.", file: file, line: line)
        return try XCTUnwrap(resolved, file: file, line: line)
    }

    private func waitForSheetWidth(
        of element: XCUIElement,
        label: String,
        matching predicate: @escaping (CGFloat) -> Bool,
        timeout: TimeInterval = 15,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> CGFloat {
        var previous: CGFloat?
        var resolved: CGFloat?
        let matched = Polling.wait(timeout: timeout, minimumSamples: 2, interval: 0.25) {
            guard element.exists else { return false }
            let width = element.frame.width
            guard width > 0, predicate(width) else {
                previous = width
                return false
            }
            defer { previous = width }
            guard let previous, abs(width - previous) <= 0.5 else { return false }
            resolved = width
            return true
        }
        let lastWidth = previous.map({ String(format: "%.1f", $0) }) ?? "nil"
        XCTAssertTrue(
            matched,
            "Width of \(label) did not reach expected size (last: \(lastWidth)).",
            file: file,
            line: line
        )
        return try XCTUnwrap(resolved, file: file, line: line)
    }
}
