import AutomationIdentifiers
import XCTest

/// Taps on a Live Text group over a loaded page, made with real touches. A tap on the group is the group's: it
/// presents the system's translation and leaves the panel as it is. A double tap on it still zooms the page, and a
/// tap on the page away from the group still toggles the panel.
///
/// The stub's numbered page (`EHPANDA_UITEST_READER_PAGES`) has its number centred, so the centre of the page is the
/// centre of its one group. The page's children are one accessibility element, so the group cannot be found as an
/// element; the page's frame gives its place, and the highlight Live Text draws once it has recognized the group
/// tells that the group is there.
@MainActor
final class ReaderLiveTextTapUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testATapOnAGroupIsTheGroupsAndATapOffItTogglesThePanel() throws {
        let app = XCUIApplication()
        try app.openReaderCold(extraEnvironment: ["EHPANDA_UITEST_READER_PAGES": "1"])
        app.requireForeground()
        let window = app.descendants(matching: .window).firstMatch
        let liveText = app.buttons["Live Text"]
        if !liveText.exists {
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(liveText.waitForExistence(timeout: 30), "The reader did not show its panel.")
        liveText.tap()

        // A page has the frame this looks for only once its image has loaded, which takes seconds on a loaded runner,
        // so the lookup is polled.
        var foundCenter: CGPoint?
        let pageLoaded = Polling.wait(timeout: 120) {
            foundCenter = pageCenter(in: app)
            return foundCenter != nil
        }
        XCTAssertTrue(pageLoaded, "No page is centred on the screen.")
        let center = try XCTUnwrap(foundCenter)
        let group = window.coordinate(withNormalizedOffset: normalized(center, in: window))
        let awayPoint = CGPoint(x: center.x / 2, y: center.y)
        let away = window.coordinate(withNormalizedOffset: normalized(awayPoint, in: window))
        let recognized = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in Self.highlightsAGroup(app.screenshot().image, around: center) },
            object: nil
        )
        XCTAssertEqual(XCTWaiter.wait(for: [recognized], timeout: 120), .completed, "Live Text found no group.")

        // Away from the group, the page's tap hides the panel.
        away.tap()
        let hidden = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: liveText)
        XCTAssertEqual(XCTWaiter.wait(for: [hidden], timeout: 30), .completed, "A tap off the group left the panel.")

        // A double tap on the group zooms the page, and another zooms it back.
        let width = window.frame.width
        group.doubleTap()
        XCTAssertEqual(XCTWaiter.wait(for: [pageWidth(in: app, exceeds: width)], timeout: 30), .completed)
        group.doubleTap()
        XCTAssertEqual(
            XCTWaiter.wait(for: [pageWidth(in: app, exceeds: width, equals: true)], timeout: 30), .completed
        )

        // A single tap on the group presents the translation, and the panel stays hidden.
        let translation = app.navigationBars.matching(NSPredicate(format: "identifier CONTAINS 'TranslationUI'"))
        XCTAssertFalse(translation.firstMatch.exists, "The translation showed before the group was tapped.")
        group.tap()
        XCTAssertTrue(translation.firstMatch.waitForExistence(timeout: 30), "A tap on the group showed no translation.")
        XCTAssertFalse(liveText.exists, "A tap on the group also showed the panel.")
    }

    // MARK: Page

    private func normalized(_ point: CGPoint, in window: XCUIElement) -> CGVector {
        CGVector(dx: point.x / window.frame.width, dy: point.y / window.frame.height)
    }

    /// The frames of the reader's page elements: the page's width is the window's until the page is zoomed.
    private func pageFrames(in app: XCUIApplication) -> [CGRect] {
        let reader = app.descendants(matching: .any)
            .matching(identifier: AccessibilityIdentifiers.readingView).firstMatch
        let window = app.descendants(matching: .window).firstMatch.frame
        let frames = reader.scrollViews.firstMatch.descendants(matching: .other).allElementsBoundByIndex
            .map(\.frame)
        return frames.filter({ abs($0.height - $0.width * 1.5) < 1 && $0.width >= window.width })
    }

    /// The centre of the page the screen's centre line crosses first, in window points.
    private func pageCenter(in app: XCUIApplication) -> CGPoint? {
        let window = app.descendants(matching: .window).firstMatch.frame
        return pageFrames(in: app)
            .map({ CGPoint(x: $0.midX, y: $0.midY) })
            .first(where: { window.contains($0) })
    }

    private func pageWidth(in app: XCUIApplication, exceeds width: CGFloat, equals: Bool = false) -> XCTestExpectation {
        XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                let widest = self.pageFrames(in: app).map(\.width).max() ?? 0
                return equals ? widest == width : widest > width
            },
            object: nil
        )
    }

    // MARK: Highlight

    /// Whether the screenshot shows a group's highlight near `center`. Live Text dims the page, and a recognized
    /// group is cut out of the dimming, so a pixel around the group is brighter than the page's edge pixel beside
    /// it, which the dimming alone covers.
    private static func highlightsAGroup(_ screenshot: UIImage, around center: CGPoint) -> Bool {
        guard let image = screenshot.cgImage else { return false }
        let scale = screenshot.scale
        func brightness(atX column: CGFloat, y row: CGFloat) -> Int? {
            let rect = CGRect(x: (column * scale).rounded(), y: (row * scale).rounded(), width: 1, height: 1)
            guard let pixel = image.cropping(to: rect), let data = pixel.dataProvider?.data,
                  let bytes = CFDataGetBytePtr(data), CFDataGetLength(data) >= 3 else { return nil }
            return Int(bytes[0]) + Int(bytes[1]) + Int(bytes[2])
        }
        guard let reference = brightness(atX: 6, y: center.y) else { return false }
        for dyPoint in stride(from: -60.0, through: 60.0, by: 6.0) {
            for dxPoint in stride(from: -90.0, through: 90.0, by: 6.0) {
                if let value = brightness(atX: center.x + dxPoint, y: center.y + dyPoint), value > reference + 24 {
                    return true
                }
            }
        }
        return false
    }
}
