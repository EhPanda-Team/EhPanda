import AutomationIdentifiers
import UIKit
import XCTest

/// Reads the reader's two answers to "which page is this?" and drives the ways of changing it.
///
/// The panel's indicator is computed from the page model, so a test that reads the indicator
/// alone only proves the model agrees with itself. Phase 16 W-38 was the model and the screen
/// disagreeing (VoiceOver on page 51 under an indicator reading `44 / 52`), and no assertion on
/// the indicator could have seen it. Every check here therefore reads both sides: the page the
/// indicator names, and the page that is actually under the center of the reader.
///
/// The second reading leans on the hermetic fixture. Its images never load: the stub serves the
/// reader's pages only to a launch that sets `EHPANDA_UITEST_READER_PAGES`, and a test that reads
/// the page this way must not set it. So every page is the reader's failure placeholder: a page
/// number followed by a Reload button in a stack centered in the page's first screen
/// (`UnloadedPage`), the whole page when the page is shorter than the screen.
/// The pages are one accessibility element, so VoiceOver has no page to scroll to as the reader
/// opens, and the stack is read from a screenshot instead (`ScreenPixels`). The number alone sits
/// above the stack's center. Measuring the whole stack keeps the page reading accurate near the
/// boundary between two placeholders. This does not hold for loaded images, which carry no number.
///
/// The stack nearest the center belongs to the page under the center while that page is shorter
/// than the screen, as in portrait, or positioned at the top of the screen. A landscape strip page
/// is taller than the screen, and once it is scrolled past its first screen the nearest stack can be
/// the next page's; no test reads the screen there.
@MainActor
struct ReaderPageProbe {
    /// The reading directions the tests run under, named as the Reading Setting picker names them.
    enum Direction: String, CaseIterable {
        case vertical = "Vertical"
        case leftToRight = "Left to Right"
        case rightToLeft = "Right to Left"

        /// The directions `ReaderPageSyncUITests` runs every route under. Right to left is left out: its routes
        /// mirror left to right's, and `ReaderRebuildUITests` switches into and out of it on its own.
        static var allCases: [Direction] { [.vertical, .leftToRight] }
    }

    /// Where the reader stands: what the panel says, and what the screen shows.
    struct Standing: Equatable {
        let indicated: Int?
        let shown: Int?

        /// Both sides read, and they agree.
        var page: Int? {
            guard let indicated, indicated == shown else { return nil }
            return indicated
        }
    }

    let app: XCUIApplication

    private var readingView: XCUIElement {
        app.descendants(matching: .any).matching(identifier: AccessibilityIdentifiers.readingView).firstMatch
    }

    private var pages: XCUIElement {
        readingView.descendants(matching: .any).matching(identifier: AccessibilityIdentifiers.readingPages).firstMatch
    }

    private var indicator: XCUIElement {
        app.staticTexts.matching(identifier: AccessibilityIdentifiers.readingPageIndicator).firstMatch
    }

    private var slider: XCUIElement {
        readingView.descendants(matching: .slider).firstMatch
    }

    private var moreMenuButton: XCUIElement {
        let navigationBars = readingView.navigationBars.containing(
            .staticText,
            identifier: AccessibilityIdentifiers.readingPageIndicator
        )
        XCTAssertEqual(
            navigationBars.count,
            1,
            "The reader page indicator did not identify exactly one navigation bar."
        )
        // The Duo puts More in a vertical toolbar beside the navigation bar. Both bars belong to
        // reading_view, which excludes the More buttons of screens behind the reader.
        let buttons = readingView.buttons.matching(UITestConstants.overflowButtonPredicate)
        XCTAssertEqual(
            buttons.count,
            1,
            "The reader did not expose exactly one More button."
        )
        return buttons.element(boundBy: 0)
    }

    // MARK: Reading

    /// Where the reader stands. The screen is read only once the indicator names a page that
    /// satisfies `condition`, as reading it matches each drawn number against every page number.
    private func standing(where condition: (Int) -> Bool) throws -> Standing {
        guard let indicated = indicatedPage(), condition(indicated) else {
            return Standing(indicated: indicatedPage(), shown: nil)
        }
        return Standing(indicated: indicated, shown: try shownPage())
    }

    /// The leading number of the indicator's `12 / 156`. SwiftUI may expose the text as the
    /// element's label or as its value.
    private func indicatedPage() -> Int? {
        indicatorText().split(separator: "/").first
            .flatMap({ Int($0.trimmingCharacters(in: .whitespaces)) })
    }

    private func indicatorText() -> String {
        guard indicator.exists else { return "" }
        return indicator.label.isEmpty ? (indicator.value as? String ?? "") : indicator.label
    }

    /// The placeholder stack nearest the center of the pages.
    private func shownPage() throws -> Int? {
        try screenReading().page
    }

    /// The placeholder stacks on screen, read from one screenshot so all of them belong to the same moment. A stack's
    /// number is identified among every page the indicator counts.
    private func screenReading(pageColumns: Int = 1) throws -> ScreenReading {
        let viewport = pages.frame
        let screenshot = XCUIScreen.main.screenshot().image
        let pixels = try ScreenPixels(screenshot)
        let pageCount = indicatorText().split(separator: "/").last
            .flatMap({ Int($0.trimmingCharacters(in: .whitespaces)) }) ?? 0
        let columnWidth = viewport.width / CGFloat(pageColumns)
        let stacks = try (0..<pageColumns).flatMap { column in
            let frame = CGRect(
                x: viewport.minX + CGFloat(column) * columnWidth, y: viewport.minY,
                width: columnWidth, height: viewport.height
            )
            return try pixels.stacks(in: frame, pages: 1...max(pageCount, 1))
        }
        return ScreenReading(viewport: viewport, stacks: stacks, screenshot: screenshot)
    }

    /// Waits for the indicator and the screen to agree on a page that satisfies `condition`, and
    /// returns that page. A page turn is not instantaneous (the pager slides, the strip settles),
    /// so the two sides are allowed to disagree on the way and are required to agree at rest.
    @discardableResult
    func requirePage(
        _ expectation: String,
        timeout: TimeInterval = 10,
        where condition: (Int) -> Bool = { _ in true },
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> Int {
        let deadline = Date.now.addingTimeInterval(timeout)
        var last = try standing(where: condition)
        while Date.now < deadline {
            if let page = last.page, condition(page) { return page }
            RunLoop.current.run(until: .now + 0.25)
            last = try standing(where: condition)
        }
        if let page = last.page, condition(page) { return page }
        let indicated = indicatedPage()
        let reading = try screenReading()
        XCTContext.runActivity(named: "Reader page failure diagnostics") { activity in
            let screenshot = XCTAttachment(image: reading.screenshot)
            screenshot.name = "reader-failure-screen"
            screenshot.lifetime = .keepAlways
            activity.add(screenshot)

            var lines = ["Viewport frame: \(reading.viewport)", "", "Placeholder stacks:"]
            lines += reading.stacks.map({ "  \($0)" })
            let text = XCTAttachment(string: lines.joined(separator: "\n"))
            text.name = "reader-failure-geometry"
            text.lifetime = .keepAlways
            activity.add(text)
        }
        XCTFail(
            "\(expectation): the indicator names \(Self.describe(indicated)) and the screen shows "
                + "\(Self.describe(reading.page)).",
            file: file,
            line: line
        )
        throw ProbeFailure()
    }

    /// Waits for the indicator alone to name a page that satisfies `condition`, and returns that page: the wait for
    /// a reader that auto-play is turning.
    ///
    /// `requirePage` cannot wait there. It reads the indicator and then the screen, and auto-play at its shortest
    /// interval leaves less than a second of rest between two turns. On a loaded machine one reading takes longer
    /// than that, so a reading meets the pager in mid-turn, the indicator already on the next page and that page
    /// still sliding in (2026-11-15, five clones: 15 seconds of readings found the two in agreement not once). The
    /// indicator says that auto-play turned the pages; whether it names the page shown is read with `requirePage`
    /// once auto-play has stopped and the reader rests.
    @discardableResult
    func requireIndicatedPage(
        _ expectation: String,
        where condition: (Int) -> Bool,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> Int {
        var indicated: Int?
        let reached = Polling.wait {
            indicated = indicatedPage()
            return indicated.map(condition) ?? false
        }
        guard reached, let indicated else {
            XCTFail("\(expectation): the indicator names \(Self.describe(indicated)).", file: file, line: line)
            throw ProbeFailure()
        }
        return indicated
    }

    /// Waits for the indicator and the screen to agree on `page`, for the page's load to fail, and for the number of
    /// its failure placeholder to hold still between two screenshots, and returns the number's frame in points on the
    /// screen. The number lies in a fixed place on the page, so two placements of the page that put the number in one
    /// place put the page in one place.
    ///
    /// The Reload glyph below the number is left out, as the screen can draw it a pixel apart where SwiftUI lays it
    /// out in one place: turned to landscape and resumed in landscape on the iPhone, the page and its first screen had
    /// identical frames, at scroll offsets of 32580 and 70362 pt, and the screenshots showed the number in one place
    /// and the glyph a pixel apart in 7 of 7 runs (measured 2026-10-12 on the iOS 27 simulator).
    func requirePlaceholderNumber(
        of page: Int,
        _ expectation: String,
        timeout: TimeInterval = 10,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws -> CGRect {
        try requirePage(expectation, timeout: timeout, where: { $0 == page }, file: file, line: line)
        let deadline = Date.now.addingTimeInterval(timeout)
        let failed = failedValue(of: page)
        while pages.value as? String != failed, Date.now < deadline {
            RunLoop.current.run(until: .now + 0.25)
        }
        XCTAssertEqual(pages.value as? String, failed, "\(expectation): the page's load", file: file, line: line)
        var last = try placeholderNumberFrame(of: page)
        while Date.now < deadline {
            RunLoop.current.run(until: .now + 0.25)
            let next = try placeholderNumberFrame(of: page)
            if let next, next == last { return next }
            last = next
        }
        XCTFail(
            "\(expectation): page \(page)'s number did not hold still; it last lay at "
                + "\(String(describing: last)).",
            file: file,
            line: line
        )
        throw ProbeFailure()
    }

    /// The frame of the number of `page`'s placeholder in points on the screen, `nil` when the screen shows none.
    private func placeholderNumberFrame(of page: Int) throws -> CGRect? {
        try screenReading().stacks.first(where: { $0.page == page }).map(\.number)
    }

    /// Requires the pages to be one accessibility element that reads `page`, with no element of a
    /// page's own beneath it: a page element draws VoiceOver's first focus to a page the lazy
    /// stack built above the resume page. The fixture's pages never load, so the element also
    /// reads that the page failed.
    func requireOnePagesElement(reading page: Int, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(pages.label, "Page", file: file, line: line)
        let expected = failedValue(of: page)
        let deadline = Date.now.addingTimeInterval(5)
        while pages.value as? String != expected, Date.now < deadline {
            RunLoop.current.run(until: .now + 0.25)
        }
        XCTAssertEqual(pages.value as? String, expected, file: file, line: line)
        // The scroll view's own containers stay beneath the element; a page's number, Reload button
        // or image would not.
        for type in [XCUIElement.ElementType.staticText, .button, .image] {
            XCTAssertEqual(
                pages.descendants(matching: type).count,
                0,
                "The pages element has \(type) elements of its own beneath it.",
                file: file,
                line: line
            )
        }
    }

    /// What the pages element reads while it shows `page` alone and the page's load failed.
    private func failedValue(of page: Int) -> String {
        let pageCount = indicatorText().split(separator: "/").last
            .map({ $0.trimmingCharacters(in: .whitespaces) }) ?? "?"
        return "\(page) of \(pageCount), failed to load"
    }

    private struct ProbeFailure: Error {}

    private static func describe(_ page: Int?) -> String {
        page.map({ "page \($0)" }) ?? "no page"
    }

    /// Checks the actual failure placeholders, including both sides of a landscape spread.
    /// Reading the accessibility value alone cannot detect a pager displayed at a stale position.
    func requireRenderedPages(_ expected: [Int], timeout: TimeInterval = 10) throws {
        let deadline = Date.now.addingTimeInterval(timeout)
        var rendered: [Int] = []
        repeat {
            let viewport = pages.frame
            let reading = try screenReading(pageColumns: expected.count)
            rendered = reading.stacks.filter({ viewport.contains($0.center) }).compactMap(\.page).sorted()
            if expected.allSatisfy({ rendered.contains($0) }) { return }
            RunLoop.current.run(until: .now + 0.25)
        } while Date.now < deadline
        XCTFail("Expected visible pages \(expected), rendered placeholders \(rendered)")
    }

    // MARK: Driving

    /// Shows the panel, which carries the indicator and the slider. A tap in the middle of the
    /// reader toggles the panel under every reading direction; the side fifths turn the pager.
    func showPanel() {
        guard !indicator.exists else { return }
        pages.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(indicator.waitForExistence(timeout: 5), "The reader did not show its panel.")
    }

    /// Scrolls towards the following pages: up the strip, to the left of a left-to-right pager, or to the right of a
    /// right-to-left one.
    func scrollForward(under direction: Direction) {
        switch direction {
        case .vertical:
            // XCTest's default swipe can stop short of half a full-height iPad page. A drag held
            // still at its end crosses that boundary and stops where the finger does, without a
            // fling. Starting above the panel and crossing 72% of the screen, it leaves the page
            // now under the center with its stack clear of the panel's controls on the iPad and
            // the iPhone alike, where the screen reading can see it.
            pages.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                .press(
                    forDuration: 0.05,
                    thenDragTo: pages.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)),
                    withVelocity: .default,
                    thenHoldForDuration: 0.3
                )
        case .leftToRight: pages.swipeLeft()
        case .rightToLeft: pages.swipeRight()
        }
    }

    /// Taps a pager's "next page" zone: the trailing fifth of a left-to-right pager, the leading fifth of a right to
    /// left one.
    func tapNextPageZone(under direction: Direction = .leftToRight) {
        let viewport = pages.frame
        let controls = readingView.buttons.allElementsBoundByIndex.filter(\.isHittable)
            .map({ $0.frame.insetBy(dx: -8, dy: -8) })
        let zone = direction == .rightToLeft ? 0.1 : 0.9
        let locations = [0.5, 0.25, 0.75].map {
            CGPoint(x: viewport.minX + viewport.width * zone, y: viewport.minY + viewport.height * $0)
        }
        guard let location = locations.first(where: { point in
            !controls.contains(where: { $0.contains(point) })
        }) else {
            XCTFail("The pager's next-page tap zone is covered by controls.")
            return
        }
        pages.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: location.x - viewport.minX, dy: location.y - viewport.minY))
            .tap()
    }

    /// Uses SpringBoard's explicit scroll-to-top region when available: the Duo's status-bar frame
    /// covers its whole display. Classic bars expose a narrow frame; its leading part avoids the Dynamic Island.
    func tapStatusBar() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let region = springboard.otherElements["Scroll To Top Region"].firstMatch
        if region.exists {
            region.tapWhenHittable("SpringBoard's scroll-to-top region")
        } else {
            let statusBar = springboard.statusBars.firstMatch
            XCTAssertTrue(statusBar.waitForExistence(timeout: 5), "SpringBoard did not expose the status bar.")
            statusBar.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        }
    }

    func dragSlider(toNormalizedPosition position: CGFloat) {
        XCTAssertTrue(slider.waitForExistence(timeout: 5), "The panel did not expose its page slider.")
        slider.adjust(toNormalizedSliderPosition: position)
    }

    /// Picks an auto-play interval from the toolbar's menu, by the title the menu lists it under.
    func selectAutoPlay(_ title: String) {
        app.buttons["Auto-Play"].firstMatch.tapWhenHittable("The toolbar's Auto-Play menu")
        let option = app.buttons[title].firstMatch
        option.tapWhenHittable("Auto-Play's \(title)")
        XCTAssertTrue(
            option.waitForNonExistence(timeout: 5),
            "The Auto-Play menu did not dismiss after selecting \(title)."
        )
    }

    /// Picks Reload All Images from the toolbar's More menu, which builds the reader's pages anew.
    func reloadAllImages() {
        // A turn rebuilds the toolbar, so More can be missing for a moment right after one.
        _ = readingView.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
            .waitForExistence(timeout: 5)
        moreMenuButton.tapWhenHittable("The reader toolbar's More menu")
        let reload = app.buttons["Reload All Images"].firstMatch
        reload.tapWhenHittable("More's Reload All Images")
        XCTAssertTrue(reload.waitForNonExistence(timeout: 5), "The More menu did not dismiss after Reload All Images.")
    }

    /// Sets the reading direction through the Reading Setting sheet, the way a reader does, and
    /// leaves the sheet dismissed. The setting persists between launches, so every test states
    /// the direction it runs under instead of inheriting one.
    func setDirection(_ direction: Direction) {
        let sheetTitle = openReadingSetting()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Direction'"))
            .firstMatch.tapWhenHittable("The sheet's Direction picker")
        app.buttons[direction.rawValue].firstMatch.tapWhenHittable("Direction's \(direction.rawValue)")
        dismissReadingSetting(sheetTitle)
    }

    /// Sets Match Screen Orientation through the Reading Setting sheet, for a test whose subject is the switch. On iPad
    /// it is on by default and turns a landscape reader into two pages right to left. A test that only needs a starting
    /// state seeds it with `UITestConstants.matchScreenOrientationEnvironmentKey` instead: a press can be lost on a
    /// starved runner.
    func setMatchesScreenOrientation(_ enabled: Bool) {
        let sheetTitle = openReadingSetting()
        let toggle = app.switches["Match Screen Orientation"].firstMatch
        // The press goes to a point inside the switch's frame, so the sheet has to have finished presenting: a frame
        // read while the sheet still slides in puts the press beside the switch.
        XCTAssertTrue(
            toggle.waitUntilHittable(timeout: XCUIElement.hittableTimeout),
            "The sheet did not expose a hittable Match Screen Orientation."
        )
        if (toggle.value as? String == "1") != enabled {
            // SwiftUI exposes the whole row; stay inside the switch, away from its trailing margin.
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).press(forDuration: 0.05)
        }
        let changed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", enabled ? "1" : "0"), object: toggle
        )
        let result = XCTWaiter.wait(for: [changed], timeout: XCUIElement.hittableTimeout)
        if result != .completed {
            toggle.attachScreenState("Match Screen Orientation unchanged")
        }
        XCTAssertEqual(result, .completed, "Match Screen Orientation did not change.")
        dismissReadingSetting(sheetTitle)
    }

    private func openReadingSetting() -> XCUIElement {
        // A turn rebuilds the toolbar, so More can be missing for a moment right after one.
        _ = readingView.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
            .waitForExistence(timeout: 5)
        moreMenuButton.tapWhenHittable("The reader toolbar's More menu")
        app.buttons["Reading Settings"].firstMatch.tapWhenHittable("More's Reading Setting")

        let sheetTitle = app.navigationBars["Reading"].firstMatch
        XCTAssertTrue(sheetTitle.waitForExistence(timeout: 5), "The Reading Setting sheet did not appear.")
        return sheetTitle
    }

    private func dismissReadingSetting(_ sheetTitle: XCUIElement) {
        // Compact-height presentations provide Close; other sheets dismiss by dragging their title.
        let closeButton = sheetTitle.buttons["Close"].firstMatch
        if closeButton.exists {
            closeButton.tapWhenHittable("Reading Setting Close")
        } else {
            sheetTitle.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        }
        XCTAssertTrue(
            sheetTitle.waitForNonExistence(timeout: 5),
            "The Reading Setting sheet did not dismiss."
        )
    }
}

/// The placeholder stacks a screenshot shows over the reader's pages.
private struct ScreenReading {
    let viewport: CGRect
    let stacks: [PlaceholderStack]
    let screenshot: UIImage

    /// The page whose stack lies nearest the center of the pages, as the reader's own page is the
    /// one under that center.
    var page: Int? {
        let center = CGPoint(x: viewport.midX, y: viewport.midY)
        let nearest = stacks
            .compactMap { stack in
                stack.page.map({ (page: $0, distance: hypot(stack.center.x - center.x, stack.center.y - center.y)) })
            }
            .min(by: { $0.distance < $1.distance })
        guard let nearest, nearest.distance < max(viewport.width, viewport.height) / 2 else { return nil }
        return nearest.page
    }
}

/// A failure placeholder's number above its Reload glyph, in points in the screen's coordinate space.
private struct PlaceholderStack: CustomStringConvertible {
    let number: CGRect
    let glyph: CGRect
    /// The page whose number matches the drawn one, if any matches.
    let page: Int?
    /// How much of the drawn number and the best matching number overlap, as a share of either.
    let overlap: Double

    var center: CGPoint {
        CGPoint(x: number.midX, y: (number.minY + glyph.maxY) / 2)
    }

    var description: String {
        "page=\(page.map(String.init) ?? "none") overlap=\(String(format: "%.2f", overlap)) "
            + "number=\(number) glyph=\(glyph)"
    }
}

/// A screenshot drawn upright into 8-bit sRGB pixels at the screen's scale, so its pixels lie
/// where the screen shows them whatever the orientation.
///
/// Placeholder numbers are told apart by their ink: each is matched against every page number drawn
/// as the placeholder draws it, in the bold large title style, in this process on the same screen.
/// Text recognition is no use here, as it drops a lone digit.
@MainActor
private struct ScreenPixels {
    private struct Color: Hashable {
        let red: UInt8
        let green: UInt8
        let blue: UInt8
    }

    private let scale: CGFloat
    private let width: Int
    private let height: Int
    /// Keeps `pixels` alive.
    private let context: CGContext
    /// Each pixel's red, green, blue and alpha bytes, in that order in memory.
    private let pixels: UnsafeBufferPointer<UInt32>

    init(_ screenshot: UIImage) throws {
        scale = screenshot.scale
        width = Int((screenshot.size.width * scale).rounded())
        height = Int((screenshot.size.height * scale).rounded())
        context = try ScreenPixels.context(width: width, height: height)
        // UIKit draws top down in points and honors the screenshot's orientation.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        UIGraphicsPushContext(context)
        screenshot.draw(at: .zero)
        UIGraphicsPopContext()
        pixels = UnsafeBufferPointer(
            start: try XCTUnwrap(context.data).assumingMemoryBound(to: UInt32.self),
            count: width * height
        )
    }

    /// The placeholder stacks in a band down the middle of `viewport`, where the placeholders
    /// center their stacks: runs of ink rows, a number's followed by its glyph's 10 to 60 points
    /// below. Ink is any pixel unlike the background, the commonest color at the band's edges.
    func stacks(in viewport: CGRect, pages: ClosedRange<Int>) throws -> [PlaceholderStack] {
        let middle = Int((viewport.midX * scale).rounded())
        let columns = max(middle - Int(60 * scale), 0)..<min(middle + Int(60 * scale), width)
        let rows = max(Int(viewport.minY * scale), 0)..<min(Int(viewport.maxY * scale), height)
        guard let first = columns.first, let last = columns.last, !rows.isEmpty else { return [] }
        let background = commonestColor(in: [first, last], rows: rows)
        let runs = inkRuns(columns: columns, rows: rows, background: background)
        let templates = try PageNumberTemplates.shared.templates(for: pages, scale: scale)
        return zip(runs, runs.dropFirst()).compactMap { number, glyph -> PlaceholderStack? in
            let gap = CGFloat(glyph.minY - number.maxY) / scale
            guard (10...60).contains(gap) else { return nil }
            let mask = inkMask(of: number, background: background)
            // A number of another width or height cannot be the one drawn; this spares most of the matching.
            let best = templates
                .filter({ abs($0.mask.width - mask.width) <= 4 && abs($0.mask.height - mask.height) <= 4 })
                .map({ (page: $0.page, overlap: $0.mask.overlap(with: mask)) })
                .max(by: { $0.overlap < $1.overlap })
            return PlaceholderStack(
                number: points(of: number),
                glyph: points(of: glyph),
                page: best.flatMap({ $0.overlap >= 0.8 ? $0.page : nil }),
                overlap: best?.overlap ?? 0
            )
        }
    }

    private func points(of pixels: CGRect) -> CGRect {
        pixels.applying(CGAffineTransform(scaleX: 1 / scale, y: 1 / scale))
    }

    /// The pixel's color; black outside the screenshot.
    private func color(column: Int, row: Int) -> Color {
        let pixel = row * width + column
        guard (0..<width).contains(column), pixels.indices.contains(pixel) else {
            return Color(red: 0, green: 0, blue: 0)
        }
        let rgba = UInt32(bigEndian: pixels[pixel])
        return Color(
            red: UInt8(truncatingIfNeeded: rgba >> 24),
            green: UInt8(truncatingIfNeeded: rgba >> 16),
            blue: UInt8(truncatingIfNeeded: rgba >> 8)
        )
    }

    private func isInk(column: Int, row: Int, background: Color) -> Bool {
        let pixel = color(column: column, row: row)
        let difference = abs(Int(pixel.red) - Int(background.red))
            + abs(Int(pixel.green) - Int(background.green))
            + abs(Int(pixel.blue) - Int(background.blue))
        return difference > 48
    }

    private func commonestColor(in columns: [Int], rows: Range<Int>) -> Color {
        var counts = [Color: Int]()
        for column in columns {
            for row in stride(from: rows.lowerBound, to: rows.upperBound, by: 4) {
                counts[color(column: column, row: row), default: 0] += 1
            }
        }
        return counts.max(by: { $0.value < $1.value })?.key ?? Color(red: 0, green: 0, blue: 0)
    }

    /// Each run of rows with ink, joined across gaps of up to two rows, with the columns its ink
    /// spans.
    private func inkRuns(columns: Range<Int>, rows: Range<Int>, background: Color) -> [CGRect] {
        var runs = [(top: Int, bottom: Int, left: Int, right: Int)]()
        for row in rows {
            guard let left = columns.first(where: { isInk(column: $0, row: row, background: background) }),
                  let right = columns.last(where: { isInk(column: $0, row: row, background: background) })
            else { continue }
            if let run = runs.last, row - run.bottom <= 3 {
                runs[runs.count - 1] = (run.top, row, min(run.left, left), max(run.right, right))
            } else {
                runs.append((row, row, left, right))
            }
        }
        return runs.map { run in
            CGRect(x: run.left, y: run.top, width: run.right - run.left + 1, height: run.bottom - run.top + 1)
        }
    }

    private func inkMask(of rect: CGRect, background: Color) -> InkMask {
        let columns = Int(rect.minX)..<Int(rect.maxX)
        let rows = Int(rect.minY)..<Int(rect.maxY)
        return InkMask(width: columns.count, height: rows.count, ink: rows.flatMap { row in
            columns.map({ isInk(column: $0, row: row, background: background) })
        })
    }

    fileprivate static func context(width: Int, height: Int) throws -> CGContext {
        try XCTUnwrap(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
    }
}

/// Which pixels of a rectangle carry ink, row by row, cropped to the ink.
private struct InkMask {
    let width: Int
    let height: Int
    let ink: [Bool]

    /// The pixels inked in both masks as a share of those inked in either, with the masks aligned
    /// at their top left corners.
    func overlap(with other: InkMask) -> Double {
        var both = 0
        var either = 0
        for row in 0..<max(height, other.height) {
            for column in 0..<max(width, other.width) {
                let mine = isInk(column: column, row: row)
                let theirs = other.isInk(column: column, row: row)
                both += mine && theirs ? 1 : 0
                either += mine || theirs ? 1 : 0
            }
        }
        return either == 0 ? 0 : Double(both) / Double(either)
    }

    private func isInk(column: Int, row: Int) -> Bool {
        column < width && row < height && ink[row * width + column]
    }
}

/// Page numbers drawn as the failure placeholder draws them, black on white, cropped to their ink.
/// Ink is any pixel at least a quarter dark, about as much coverage as the screen's ink threshold
/// asks of the gray number on the gray placeholder.
@MainActor
private final class PageNumberTemplates {
    static let shared = PageNumberTemplates()

    private var cache = [Int: (scale: CGFloat, mask: InkMask)]()

    func templates(for pages: ClosedRange<Int>, scale: CGFloat) throws -> [(page: Int, mask: InkMask)] {
        try pages.map { page in
            if let cached = cache[page], cached.scale == scale {
                return (page, cached.mask)
            }
            let mask = try render(page, scale: scale)
            cache[page] = (scale, mask)
            return (page, mask)
        }
    }

    private func render(_ page: Int, scale: CGFloat) throws -> InkMask {
        let largeTitle = UIFont.preferredFont(forTextStyle: .largeTitle)
        let bold = try XCTUnwrap(largeTitle.fontDescriptor.withSymbolicTraits(.traitBold))
        let text = NSAttributedString(string: String(page), attributes: [
            .font: UIFont(descriptor: bold, size: 0),
            .foregroundColor: UIColor.black
        ])
        let size = text.size()
        let width = Int((size.width * scale).rounded(.up))
        let height = Int((size.height * scale).rounded(.up))
        let context = try ScreenPixels.context(width: width, height: height)
        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        UIGraphicsPushContext(context)
        text.draw(at: .zero)
        UIGraphicsPopContext()
        let pixels = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        let ink = (0..<width * height).map({ Int(pixels[$0 * 4]) < 192 })
        let inked = ink.indices.filter({ ink[$0] })
        let top = try XCTUnwrap(inked.first) / width
        let bottom = try XCTUnwrap(inked.last) / width
        let columns = inked.map({ $0 % width })
        let left = try XCTUnwrap(columns.min())
        let right = try XCTUnwrap(columns.max())
        let rows = top...bottom
        let span = left...right
        return InkMask(width: span.count, height: rows.count, ink: rows.flatMap { row in
            span.map({ ink[row * width + $0] })
        })
    }
}
