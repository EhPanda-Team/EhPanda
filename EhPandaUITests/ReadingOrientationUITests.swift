import AutomationIdentifiers
import UIKit
import XCTest

@MainActor
final class ReadingOrientationUITests: XCTestCase {
    private nonisolated var isDuo: Bool {
        ProcessInfo.processInfo.environment["EHPANDA_DUO_UI_TESTS"] == "1"
    }

    private var usesDuoCoverDisplay: Bool {
        ProcessInfo.processInfo.environment["EHPANDA_DUO_COVER_DISPLAY"] == "1"
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
        let isDuo = isDuo
        addTeardownBlock {
            if isDuo {
                try DuoPose.set(.portrait)
            } else {
                XCUIDevice.shared.orientation = .portrait
            }
        }
    }

    func testAutomaticLayoutPreservesThePageOnRotationAndReentry() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad || isDuo)
        try setOrientation(landscape: false)
        let app = try openReader(matchesScreenOrientation: true)
        requireViewport(in: app, landscape: false)
        try requirePages(in: app, dual: false)
        let reader = ReaderPageProbe(app: app)
        reader.dragSlider(toNormalizedPosition: 0.4)
        try reader.requirePage("After dragging the slider", where: { $0 > 10 })
        // The page to keep is read in a new reader session. The slider goes on reporting values after the drag has
        // returned, and each one turns the reader (DD-01). On a loaded runner they came for 2.7 s after the drag
        // (2026-12-06), so a page read in the dragging session can still change, even one the indicator and the
        // screen agree on. Reading again ends the slider's session and resumes on the saved page, which nothing turns.
        readAgain(in: app)
        let resumedPage = try reader.requirePage("On reading again after the drag", where: { $0 > 10 })

        try setOrientation(landscape: true)
        requireViewport(in: app, landscape: true)
        try requirePages(in: app, dual: true, containing: resumedPage)
        assertDirection("Right to Left", in: app)
        readAgain(in: app)
        try requirePages(in: app, dual: true, containing: resumedPage)

        try setOrientation(landscape: false)
        requireViewport(in: app, landscape: false)
        try requirePages(in: app, dual: false)
        XCTAssertLessThanOrEqual(abs(try indicatedPage(in: app) - resumedPage), 1)
        assertDirection("Vertical", in: app)

        // An explicit manual change survives until the next orientation or reader entry.
        try setOrientation(landscape: true)
        try requirePages(in: app, dual: true)
        ReaderPageProbe(app: app).setDirection(.vertical)
        try requirePages(in: app, dual: false)
        let beforeReentry = try indicatedPage(in: app)
        readAgain(in: app)
        try requirePages(in: app, dual: true, containing: beforeReentry)
    }

    func testDisablingAutomationKeepsManualDirectionAfterRotation() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad || isDuo)
        try setOrientation(landscape: false)
        let app = try openReader(matchesScreenOrientation: false)
        requireViewport(in: app, landscape: false)
        ReaderPageProbe(app: app).setDirection(.vertical)
        try setOrientation(landscape: true)
        requireViewport(in: app, landscape: true)
        try requirePages(in: app, dual: false)
        assertDirection("Vertical", in: app)
        readAgain(in: app)
        try requirePages(in: app, dual: false)
        // The one step whose subject is the switch: turning it on brings the two pages back.
        ReaderPageProbe(app: app).setMatchesScreenOrientation(true)
        try requirePages(in: app, dual: true)
    }

    func testOrdinaryPhoneOffersTwoPagesWithoutAutomaticRotation() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone && !isDuo)
        try setOrientation(landscape: false)
        let app = try openReader(matchesScreenOrientation: true)
        requireViewport(in: app, landscape: false)
        ReaderPageProbe(app: app).setDirection(.vertical)
        try setOrientation(landscape: true)
        requireViewport(in: app, landscape: true)
        try requirePages(in: app, dual: false)
        let menu = app.buttons["Dual-Page Mode"].firstMatch
        menu.tapWhenHittable("Landscape two-page menu")
        try XCTUnwrap(app.buttons.matching(identifier: "Dual-Page Mode").allElementsBoundByIndex.last)
            .tapWhenHittable("Enable two pages")
        ReaderPageProbe(app: app).showPanel()
        try requirePages(in: app, dual: true)
        assertDirection("Right to Left", in: app)
        try setOrientation(landscape: false)
        try requirePages(in: app, dual: false)
        assertDirection("Right to Left", in: app)
    }

    private func setOrientation(landscape: Bool) throws {
        if isDuo {
            // Inner and cover displays have opposite aspect ratios in the same hardware pose.
            let hardwareLandscape = usesDuoCoverDisplay ? landscape : !landscape
            try DuoPose.set(hardwareLandscape ? .landscape : .portrait)
        } else {
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
        }
    }

    /// Opens the reader in a launch that starts with Match Screen Orientation as asked, so no test has to press the
    /// switch to get there.
    private func openReader(matchesScreenOrientation: Bool) throws -> XCUIApplication {
        let app = XCUIApplication()
        try app.openReaderCold(extraEnvironment: [
            UITestConstants.matchScreenOrientationEnvironmentKey: matchesScreenOrientation ? "1" : "0"
        ])
        ReaderPageProbe(app: app).showPanel()
        return app
    }

    private func requireViewport(in app: XCUIApplication, landscape: Bool) {
        let predicate = NSPredicate { _, _ in
            let frame = app.windows.firstMatch.frame
            return (frame.width > frame.height) == landscape
        }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 10),
                       .completed)
    }

    private func requirePages(in app: XCUIApplication, dual: Bool, containing page: Int? = nil) throws {
        let element = app.requireElement(AccessibilityIdentifiers.readingPages)
        let predicate = NSPredicate { _, _ in
            let value = element.value as? String ?? ""
            let position = value.components(separatedBy: " of ").first ?? ""
            let numbers = position.split(whereSeparator: { !$0.isNumber }).compactMap({ Int($0) })
            guard numbers.count == (dual ? 2 : 1) else { return false }
            return page.map({ numbers.contains($0) }) ?? true
        }
        let result = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: 10)
        XCTAssertEqual(result, .completed, "Unexpected reader position: \(element.value ?? "missing")")
        if !isDuo || usesDuoCoverDisplay {
            let position = (element.value as? String ?? "").components(separatedBy: " of ")[0]
            let expected = position.split(whereSeparator: { !$0.isNumber }).compactMap({ Int($0) })
            try ReaderPageProbe(app: app).requireRenderedPages(expected)
        }
    }

    private func indicatedPage(in app: XCUIApplication) throws -> Int {
        let text = app.staticTexts[AccessibilityIdentifiers.readingPageIndicator].label
        return try XCTUnwrap(text.split(separator: "/").first.flatMap({
            Int($0.trimmingCharacters(in: .whitespaces))
        }))
    }

    private func readAgain(in app: XCUIApplication) {
        app.requireElement(AccessibilityIdentifiers.readingView)
            .buttons["Close"]
            .firstMatch
            .tapWhenHittable("Reader Close")
        app.buttons["Read"].firstMatch.tapWhenHittable("Read again")
        app.requireElement(AccessibilityIdentifiers.readingView)
        ReaderPageProbe(app: app).showPanel()
    }

    private func openSettings(in app: XCUIApplication) {
        let reader = app.requireElement(AccessibilityIdentifiers.readingView)
        reader.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
            .tapWhenHittable("Reader More")
        app.buttons["Reading Settings"].firstMatch.tapWhenHittable("Reading Settings")
        XCTAssertTrue(app.navigationBars["Reading"].waitForExistence(timeout: 5))
    }

    private func dismissSettings(in app: XCUIApplication) {
        let title = app.navigationBars["Reading"].firstMatch
        if title.buttons["Close"].exists {
            title.buttons["Close"].tapWhenHittable("Settings Close")
        } else {
            title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
                forDuration: 0.05,
                thenDragTo: app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
            )
        }
        XCTAssertTrue(title.waitForNonExistence(timeout: 5))
    }

    private func assertDirection(_ expected: String, in app: XCUIApplication) {
        openSettings(in: app)
        let direction = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Direction'"))
            .firstMatch
        XCTAssertTrue(direction.label.contains(expected), "Unexpected direction: \(direction.label)")
        dismissSettings(in: app)
    }
}
