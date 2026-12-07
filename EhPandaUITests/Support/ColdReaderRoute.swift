import AutomationIdentifiers
import XCTest

/// The route from a cold page link to the reader: launch, the link's reverse fetch, the Detail sheet, Detail's own
/// fetch, then the reader. Each of the last two transitions gets its own wait, so each has the suite's per-transition
/// budget and a failure names the stage that stalled. One wait for the whole route started whenever XCTest first saw
/// the app idle, which on a hosted runner was 9 to 20 s after the open, and the route itself took 13 to 42 s.
@MainActor
extension XCUIApplication {
    /// Opens the fixture gallery's page link on a terminated app and returns the reader once it is presented.
    @discardableResult
    func openReaderCold(
        extraEnvironment: [String: String] = [:], file: StaticString = #filePath, line: UInt = #line
    ) throws -> XCUIElement {
        try openCold(XCTUnwrap(UITestConstants.singlePageURL(scheme: "ehpanda")), extraEnvironment: extraEnvironment)
        return requireReaderRoute(file: file, line: line)
    }

    /// Waits for the Detail screen (`gallery_view`), then for the reader (`reading_view`), after a page link opened.
    /// The reader is returned even when a wait gave up, like `requireElement`, so the test goes on to its own checks.
    @discardableResult
    func requireReaderRoute(file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let detail = descendants(matching: .scrollView)
            .matching(identifier: AccessibilityIdentifiers.galleryView).firstMatch
        let reader = descendants(matching: .any)
            .matching(identifier: AccessibilityIdentifiers.readingView).firstMatch

        let detailStart = Date()
        let detailPresented = XCTContext.runActivity(named: "Cold link: wait for the Detail screen") { _ in
            detail.waitForExistence(timeout: Self.coldRouteStageTimeout)
        }
        guard detailPresented else {
            // The message is built only when the wait has given up.
            XCTFail(
                "The cold link did not present the Detail screen (gallery_view) within "
                    + "\(Self.seconds(since: detailStart)) s. " + coldRouteState(detail: detail, reader: reader),
                file: file, line: line
            )
            return reader
        }
        let detailSeconds = Self.seconds(since: detailStart)

        let readerStart = Date()
        let readerPresented = XCTContext.runActivity(named: "Cold link: wait for the reader") { _ in
            reader.waitForExistence(timeout: Self.coldRouteStageTimeout)
        }
        XCTAssertTrue(
            readerPresented,
            "The Detail screen was presented (after \(detailSeconds) s) but the reader (reading_view) did not follow "
                + "within \(Self.seconds(since: readerStart)) s. " + coldRouteState(detail: detail, reader: reader),
            file: file, line: line
        )
        return reader
    }

    /// The per-transition budget the suite's `requireElement` allows.
    private static let coldRouteStageTimeout: TimeInterval = 15

    private static func seconds(since start: Date) -> String {
        String(format: "%.1f", Date().timeIntervalSince(start))
    }

    /// What was on screen when a stage gave up: whether Detail exists and still shows its loading indicator (which
    /// carries Detail's identifier), whether the reader exists, and whether the launch got as far as its tabs (a tab
    /// bar on the phone, the Home tab button on the pad). The loading indicator is shown when it takes touches: a
    /// query enumerates it after the load too, hidden, so its existence says nothing (`requireLoadedGalleryDetail`).
    private func coldRouteState(detail: XCUIElement, reader: XCUIElement) -> String {
        let indicator = activityIndicators.matching(identifier: AccessibilityIdentifiers.galleryView).firstMatch
        let detailLoading = indicator.exists && indicator.isHittable
        let tabs = tabBars.firstMatch.exists || buttons["Home"].firstMatch.exists
        return "gallery_view exists: \(detail.exists); Detail still shows its loading state: \(detailLoading); "
            + "reading_view exists: \(reader.exists); tabs exist: \(tabs)."
    }
}
