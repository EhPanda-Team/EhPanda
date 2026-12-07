import AutomationIdentifiers
import XCTest

/// The native behaviour the snapshot matrix cannot see, because it lives in transitions (D-19, 17-09-T2): entry at
/// each text size the policy checks, a text size changed while the app runs, and rotation.
///
/// The text sizes are Large, AX1, AX3 and AX5 (AGENTS.md). A cold entry asks for its size with
/// `-UIPreferredContentSizeCategoryName`; a live change goes through the Settings app (`LiveTextSize`), so it needs a
/// launch without that argument. No screenshot from this class is a matrix picture (D-07).
@MainActor
final class NativeVisualPolicyUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        // A test that goes through Settings twice or more takes 760 to 860 seconds on the hosted iPad when nothing
        // goes wrong (run 3), past the default 600.
        executionTimeAllowance = 1200
    }

    // MARK: Cold entry

    func testColdEntryAtLarge() throws {
        try checkColdEntry(at: .large, named: "Large")
    }

    func testColdEntryAtAX1() throws {
        try checkColdEntry(at: .accessibilityMedium, named: "AX1")
    }

    func testColdEntryAtAX3() throws {
        try checkColdEntry(at: .accessibilityExtraLarge, named: "AX3")
    }

    func testColdEntryAtAX5() throws {
        try checkColdEntry(at: .accessibilityExtraExtraExtraLarge, named: "AX5")
    }

    // MARK: Live text size

    /// The Settings route reaches every size while the app runs. Every live row render must match an independent
    /// cold reference, not merely return to its initial layout. The fixed icon makes row height alone an invalid
    /// probe for Large versus AX1 (both 65 points); ink in the rendered label and icon distinguishes them.
    func testLiveTextSizeRouteReachesEverySize() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            LiveTextSize.reset()
        }
        var references: [String: RowProbe] = [:]
        for size in LiveTextSize.Size.allCases {
            app.launchArguments = ["-UIPreferredContentSizeCategoryName", size.category.rawValue]
            try app.launchStubbed(extraEnvironment: [Self.tabKey: "setting"])
            app.requireForeground()
            requireLaunchAutomation("Cold \(size.name)", in: app)
            references[size.name] = requireProbe("Cold \(size.name)", in: app)
            app.terminate()
        }
        let values = Array(references.values)
        for first in values {
            XCTAssertEqual(values.filter({ first.matches($0) }).count, 1,
                           "The render probe must distinguish all four categories: \(values).")
        }
        app.launchArguments = []
        try app.launchStubbed(extraEnvironment: [Self.tabKey: "setting"])
        app.requireForeground()
        requireLaunchAutomation("Initial live Large", in: app)
        let initial = try XCTUnwrap(references[LiveTextSize.Size.large.name])
        requireProbe("Initial live Large", in: app, matching: initial)
        for size in [LiveTextSize.Size.accessibility1, .accessibility3, .accessibility5, .large] {
            let expected = try XCTUnwrap(references[size.name])
            LiveTextSize.set(size, returningTo: app)
            requireProbe("Live \(size.name)", in: app, matching: expected)
            requireTitle("Settings", in: app, at: size.name)
        }
    }

    /// A change after Settings has quit at AX5 still reaches Large. The hosted runners lose Settings before the
    /// next change (run 3). Both live sizes must match independent native renders, not just a fixed row height.
    func testLiveTextSizeReachesLargeAfterSettingsQuitAtAX5() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            LiveTextSize.reset()
        }
        app.launchArguments = [
            "-UIPreferredContentSizeCategoryName", LiveTextSize.Size.accessibility5.category.rawValue
        ]
        try app.launchStubbed(extraEnvironment: [Self.tabKey: "setting"])
        app.requireForeground()
        requireLaunchAutomation("Cold AX5 before Settings quit", in: app)
        let ax5 = requireProbe("Cold AX5 before Settings quit", in: app)
        app.terminate()
        app.launchArguments = []
        try app.launchStubbed(extraEnvironment: [Self.tabKey: "setting"])
        app.requireForeground()
        requireLaunchAutomation("Initial live Large before Settings quit", in: app)
        requireTitle("Settings", in: app)
        let large = requireProbe("Initial live Large before Settings quit", in: app)
        XCTAssertFalse(large.matches(ax5), "The native render must distinguish Large from AX5.")
        LiveTextSize.set(.accessibility5, returningTo: app)
        requireProbe("Live AX5 before Settings quit", in: app, matching: ax5)
        XCUIApplication(bundleIdentifier: LiveTextSize.settingsBundleIdentifier).terminate()
        LiveTextSize.set(.large, returningTo: app)
        requireProbe("Live Large after Settings quit", in: app, matching: large)
    }

    /// A row's native render, measured without app diagnostics or launch arguments on the live app. A half-percent
    /// ink tolerance allows rasterization rounding, far below the differences between adjacent tested categories.
    private struct RowProbe: CustomStringConvertible {
        let height: CGFloat
        let ink: Int
        let image: UIImage?

        var description: String { "height=\(height), ink=\(ink)" }

        func matches(_ other: Self) -> Bool {
            ink > 0 && other.ink > 0
                && abs(height - other.height) < 1 && abs(ink - other.ink) <= max(2, other.ink / 200)
        }
    }

    private func rowProbe(in app: XCUIApplication) -> RowProbe {
        let row = app.buttons["Account"].firstMatch
        // One sample only: the caller owns the bounded wait and the sole terminal assertion.
        let unavailable = RowProbe(height: 0, ink: 0, image: nil)
        // No `isHittable` here: for a row whose layout is still moving XCTest does not answer false, it records a
        // failure ("Activation point invalid and no suggested hit points", hosted runs 3 and 4) that ends the test
        // at once. Whether the row is whole on screen is read from its frame instead, by the crop below, and what
        // it shows by its ink, which a row covered or still moving would not match.
        guard row.exists else { return unavailable }
        let frame = row.frame
        guard !frame.isEmpty, !frame.isInfinite, !frame.isNull else { return unavailable }
        // Crop the app render rather than requesting an element screenshot: a layout transition can empty the
        // element's frame between the query and screenshot request, which makes XCTest crash instead of retry.
        let image = app.screenshot().image
        let origin = app.frame.origin
        let crop = CGRect(x: (frame.minX - origin.x) * image.scale, y: (frame.minY - origin.y) * image.scale,
                          width: frame.width * image.scale, height: frame.height * image.scale)
        guard let raster = image.cgImage,
              CGRect(x: 0, y: 0, width: raster.width, height: raster.height).contains(crop),
              let source = raster.cropping(to: crop), source.width >= 2, source.height > 0 else {
            return unavailable
        }
        let width = source.width
        let height = source.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let ink = pixels.withUnsafeMutableBytes { bytes -> Int in
            guard let context = CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
            ) else {
                return 0
            }
            context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
            let rgba = bytes.bindMemory(to: UInt8.self)
            // The row's far-right midpoint is background in both appearances; the label is leading aligned.
            let background = (height / 2 * width + width - 2) * 4
            var count = 0
            for offset in stride(from: 0, to: rgba.count, by: 4) {
                let red = abs(Int(rgba[offset]) - Int(rgba[background]))
                let green = abs(Int(rgba[offset + 1]) - Int(rgba[background + 1]))
                let blue = abs(Int(rgba[offset + 2]) - Int(rgba[background + 2]))
                if max(red, green, blue) > 32 {
                    count += 1
                }
            }
            return count
        }
        return RowProbe(height: frame.height, ink: ink,
                        image: UIImage(cgImage: source, scale: image.scale, orientation: .up))
    }

    private func recordProbe(_ name: String, sample: RowProbe) {
        XCTContext.runActivity(named: "\(name): \(sample)") { activity in
            if let image = sample.image {
                let screenshot = XCTAttachment(image: image)
                screenshot.lifetime = .keepAlways
                activity.add(screenshot)
            }
        }
    }

    /// How long a launch gets to present the Settings sheet before a probe reads it, in seconds. A hosted runner
    /// starved of CPU took a cold launch about 100 seconds to get there (run 47319439408, AX5), well past the
    /// probe's own 60. The bound stays far below the 1200 second allowance and nothing is retried.
    private nonisolated static let launchAutomationTimeout: TimeInterval = 150

    /// Waits, once and for a bounded time, for the launch automation to present the Settings sheet that `tab: setting`
    /// asks for, so that a launch that stalled before it fails here, naming that cause, and not as a geometry
    /// failure in `requireProbe`. A launch that gets there in time changes nothing the probe measures.
    private func requireLaunchAutomation(
        _ name: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
    ) {
        let timeout = Self.launchAutomationTimeout
        let presented = Polling.wait(timeout: timeout) { app.navigationBars["Settings"].exists }
        XCTAssertTrue(
            presented, "\(name): launch automation never reached the Settings sheet within \(Int(timeout)) s.",
            file: file, line: line
        )
    }

    /// Poll for one valid cold render or a matching live render, retaining the exact measured crop for evidence.
    /// A cold render is taken when two samples in a row agree, so a row still laying out is not a reference; a live
    /// render must match its cold reference, which is the same condition with the reference given.
    @discardableResult
    private func requireProbe(
        _ name: String, in app: XCUIApplication, matching expected: RowProbe? = nil,
        file: StaticString = #filePath, line: UInt = #line
    ) -> RowProbe {
        var sample = RowProbe(height: 0, ink: 0, image: nil)
        var previous: RowProbe?
        let met = Polling.wait {
            previous = sample
            sample = self.rowProbe(in: app)
            guard sample.ink > 0 else { return false }
            if let expected {
                return sample.matches(expected)
            }
            return previous?.matches(sample) == true
        }
        recordProbe(name, sample: sample)
        XCTAssertTrue(met, "\(name): \(sample), expected \(expected.map({ $0.description }) ?? "a valid row render").",
                      file: file, line: line)
        return sample
    }

    // MARK: Preservation

    /// A typed, focused query on the Search tab keeps its text, focus, title and tab through live size changes
    /// and turns (17-09-T2 idempotency edge): each size is entered and each turn made more than once.
    func testSearchKeepsQueryFocusAndTabThroughSizesAndTurns() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            Self.resetOrientation()
            LiveTextSize.reset()
        }
        Self.resetOrientation()
        try app.launchStubbed(extraEnvironment: [Self.tabKey: "search"])
        app.requireForeground()
        let field = revealSearchField(in: app)
        field.tapWhenHittable("Search field")
        field.typeText(Self.query)
        let state = SearchState(app: app)
        state.require(at: "Large")
        for size in [LiveTextSize.Size.accessibility3, .accessibility5, .accessibility3, .large] {
            LiveTextSize.set(size, returningTo: app)
            state.require(at: size.name)
            for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
                turn(app, to: orientation)
                state.require(at: "\(size.name) \(orientation.isLandscape ? "landscape" : "portrait")")
            }
        }
    }

    /// A settings page's picker and toggle marks and its title survive live size changes and turns. On iPad the
    /// page is pushed inside the Settings sheet, whose title mode is `large`.
    func testSettingMarksAndTitleSurviveSizesAndTurns() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            Self.resetOrientation()
            LiveTextSize.reset()
        }
        Self.resetOrientation()
        try app.launchStubbed(extraEnvironment: [Self.tabKey: "setting"])
        app.requireForeground()
        requireTitle("Settings", in: app)
        let row = app.buttons["Appearance"].firstMatch
        revealElement(row, in: app)
        row.tapWhenHittable("Appearance")
        requireTitle("Appearance", in: app)
        let marks = Self.markLabels.map({ mark($0, in: app) })
        XCTAssertFalse(marks.contains(""), "Appearance shows no mark for one of \(Self.markLabels).")
        for size in [LiveTextSize.Size.accessibility5, .large] {
            LiveTextSize.set(size, returningTo: app)
            for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
                turn(app, to: orientation)
                let step = "\(size.name) \(orientation.isLandscape ? "landscape" : "portrait")"
                XCTAssertTrue(app.navigationBars["Appearance"].waitForExistence(timeout: 15),
                              "Appearance left at \(step).")
                let now = Self.markLabels.map({ mark($0, in: app) })
                XCTAssertEqual(now, marks, "The marks changed at \(step).")
            }
        }
    }

    // MARK: Toolbar overflow and anchors

    /// The reader keeps Close and the page indicator, its high-priority items, at every width, and its overflow
    /// keeps Reading Settings: the narrowest pinned width is the phone upright, the widest the pad turned.
    func testReaderToolbarKeepsPriorityAtEveryWidth() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            Self.resetOrientation()
        }
        Self.resetOrientation()
        let reader = try app.openReaderCold()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .portrait] {
            turn(app, to: orientation)
            let width = "\(Int(app.windows.firstMatch.frame.width)) points"
            showReaderPanel(in: app)
            let indicator = app.staticTexts
                .matching(identifier: AccessibilityIdentifiers.readingPageIndicator)
                .firstMatch
            XCTAssertTrue(indicator.waitUntilHittable(timeout: 10), "The page indicator overflowed at \(width).")
            XCTAssertTrue(
                reader.buttons["Close"].firstMatch.waitUntilHittable(timeout: 10), "Close overflowed at \(width)."
            )
            let more = reader.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
            XCTAssertTrue(more.waitUntilHittable(timeout: 10), "More overflowed at \(width).")
            // The open menu covers the bar, so More is read before it opens.
            let source = more.frame
            more.tapWhenHittable("The reader's More at \(width)")
            let settings = app.buttons["Reading Settings"].firstMatch
            XCTAssertTrue(settings.waitForExistence(timeout: 15), "More lost Reading Settings at \(width).")
            requireAnchored(settings.frame, to: source, named: "More at \(width)")
            dismissPopover(in: app, outside: indicator, until: settings)
        }
    }

    /// The action-source dialog (Search's Remove All) and the overflow menu stay with their controls through a
    /// turn: on iPad both are popovers whose arrow points at the control (AGENTS.md dialog placement).
    func testDialogAndMenuStayAnchoredThroughTurns() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            Self.resetOrientation()
        }
        Self.resetOrientation()
        try app.launchStubbed(extraEnvironment: [Self.tabKey: "search"])
        app.requireForeground()
        let field = revealSearchField(in: app)
        field.tapWhenHittable("Search field")
        field.typeText(Self.query + "\n")
        // The results page's overflow menu. Dismiss onto the bar's own non-interactive title rather than over the
        // results list, because iPadOS forwards a context-menu outside tap to the gallery row beneath it.
        let resultsHeading = app.navigationBars[Self.query].staticTexts[Self.query].firstMatch
        XCTAssertTrue(resultsHeading.waitForExistence(timeout: 15), "Search results did not open.")
        let more = app.navigationBars.buttons.matching(UITestConstants.overflowButtonPredicate).firstMatch
        checkAnchorThroughTurns(
            of: app.buttons["Quick Search"].firstMatch, from: more, isDialog: false, named: "More",
            outside: resultsHeading, in: app
        )
        // Back on the Search root, the query is a recent search that Remove All can clear.
        app.buttons["BackButton"].firstMatch.tapWhenHittable("Back to Search")
        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: 15), "Search did not come back.")
        let source = app.buttons[AccessibilityIdentifiers.searchRemoveAllKeywords].firstMatch
        revealElement(source, in: app)
        let confirm = app.buttons.matching(
            // Not either section's own Remove All, which open the dialogs.
            NSPredicate(format: "label == %@ AND NOT identifier BEGINSWITH %@", "Remove All", "search-remove-all")
        ).firstMatch
        checkAnchorThroughTurns(of: confirm, from: source, isDialog: true, named: "Remove All", in: app)
        XCTAssertTrue(app.staticTexts[Self.query].firstMatch.exists, "Dismissing the dialog removed the search.")
    }

    // MARK: Support

    /// A root with a designed `inlineLarge` title, which the tab bar or launch opens (the scroll-edge inventory's
    /// tab roots). On iPad, Settings opens as a sheet, whose title is `large`.
    struct Root {
        let tab: String
        let title: String
        /// Favorites and Downloads title the Library root: the source is the title beside a sidebar, and the
        /// subtitle under Library's source menu without one.
        let isLibrarySource: Bool
        let isSearchable: Bool
        var environment: [String: String] = [:]
    }

    static let tabKey = "EHPANDA_AUTOMATION_TAB"

    static let roots = [
        Root(tab: "home", title: "Home", isLibrarySource: false, isSearchable: false),
        Root(tab: "search", title: "Search", isLibrarySource: false, isSearchable: true),
        Root(tab: "favorites", title: "Favorites", isLibrarySource: true, isSearchable: true, environment: [
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session"
        ]),
        Root(tab: "downloads", title: "Downloads", isLibrarySource: true, isSearchable: true),
        Root(tab: "setting", title: "Settings", isLibrarySource: false, isSearchable: false)
    ]

    /// Launches every root at `category`, named `size` in failures, and checks its title is up and its search
    /// field, where it has one, can be reached.
    private func checkColdEntry(at category: UIContentSizeCategory, named size: String) throws {
        for root in Self.roots {
            let app = XCUIApplication()
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", category.rawValue]
            try app.launchStubbed(extraEnvironment: root.environment.merging([Self.tabKey: root.tab]) { $1 })
            app.requireForeground()
            let label = "\(root.title) at \(size)"
            if root.isLibrarySource {
                app.requireLibraryNavigationTitle(root.title)
            } else {
                requireTitle(root.title, in: app, at: size)
            }
            if root.isSearchable {
                XCTAssertTrue(
                    revealSearchField(in: app).waitUntilHittable(timeout: XCUIElement.hittableTimeout),
                    "\(label) has no search field to reach."
                )
            }
            app.terminate()
        }
    }

    /// Checks the page titled `title` is up, with its title on screen.
    func requireTitle(
        _ title: String, in app: XCUIApplication, at size: String = "launch",
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let bar = app.navigationBars[title]
        XCTAssertTrue(bar.waitForExistence(timeout: 15), "\(title) is not up at \(size).", file: file, line: line)
        let heading = bar.staticTexts[title]
        if UIDevice.current.userInterfaceIdiom == .pad, !heading.waitForExistence(timeout: 2) {
            // An iPad tab bar sits at the top in the navigation bar's place, which then shows no title: the
            // selected tab names the page. At AX3 a query of the tab bar took about 30 seconds on the hosted iPad
            // (run 3), so the tab gets the long wait.
            let tab = Self.tab(title, in: app)
            let isHittable = tab.waitUntilHittable(timeout: XCUIElement.hittableTimeout)
            XCTAssertTrue(
                isHittable && tab.isSelected,
                "\(title)'s tab is \(isHittable ? "not selected" : tab.exists ? "off screen" : "missing") at \(size).",
                file: file, line: line
            )
        } else {
            XCTAssertTrue(
                heading.waitUntilHittable(timeout: XCUIElement.hittableTimeout), "\(title) is off screen at \(size).",
                file: file, line: line
            )
        }
    }

    /// The tab named `title`. A phone's tab bar is a tab bar; an iPad's floats at the top as plain buttons, ahead
    /// of the keyboard's in the hierarchy.
    static func tab(_ title: String, in app: XCUIApplication) -> XCUIElement {
        // The iPad floating tabs are ordinary buttons, not a TabBar. Avoid an expensive, known-absent query
        // before the Home button's own wait; the hosted AX3 snapshot previously exhausted that wait here.
        if UIDevice.current.userInterfaceIdiom == .pad {
            let identifier = title == "Home" ? "house.circle" : title
            return app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", identifier, title))
                .firstMatch
        }
        let bar = app.tabBars.firstMatch
        let buttons = bar.exists ? bar.buttons : app.buttons
        return buttons.matching(NSPredicate(format: "label == %@", title)).firstMatch
    }

    nonisolated static let query = "panda"

    /// The Appearance marks read before and after each change: a menu picker's choice and two toggles.
    nonisolated static let markLabels = ["Theme", "Show Tags in List", "Show Japanese Titles"]

    /// What the Search tab must keep: the title, the typed query and its focus, and the selected tab.
    struct SearchState {
        let app: XCUIApplication

        @MainActor
        func require(at step: String, file: StaticString = #filePath, line: UInt = #line) {
            XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: 10), "Search left at \(step).",
                          file: file, line: line)
            let field = app.searchFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 10), "The search field left at \(step).",
                          file: file, line: line)
            let query = NativeVisualPolicyUITests.query
            XCTAssertEqual(field.value as? String, query, "The query changed at \(step).", file: file, line: line)
            XCTAssertEqual(field.value(forKey: "hasKeyboardFocus") as? Bool, true,
                           "The search field lost focus at \(step).", file: file, line: line)
            // An iPad's tab bar, floating at the top, hides while a search is active: the Search page stands for
            // its tab then.
            guard app.tabBars.firstMatch.exists
                || NativeVisualPolicyUITests.tab("Home", in: app).waitUntilHittable(timeout: 2)
            else {
                return
            }
            let tab = NativeVisualPolicyUITests.tab("Search", in: app)
            XCTAssertTrue(tab.exists && tab.isSelected, "The Search tab is not selected at \(step).",
                          file: file, line: line)
        }
    }

    /// Restores portrait only when the device was left turned: on a newly booted simulator the reported orientation is
    /// `.unknown` before an app launches, and setting `.portrait` then pokes SpringBoard's AX server before bootstrap.
    static func resetOrientation() {
        if XCUIDevice.shared.orientation.isLandscape {
            XCUIDevice.shared.orientation = .portrait
        }
    }

    /// Turns the device and waits until the window has turned with it.
    func turn(_ app: XCUIApplication, to orientation: UIDeviceOrientation) {
        if XCUIDevice.shared.orientation != orientation {
            XCUIDevice.shared.orientation = orientation
        }
        let turned = Polling.wait {
            let frame = app.windows.firstMatch.frame
            return !frame.isEmpty && (frame.width > frame.height) == orientation.isLandscape
        }
        XCTAssertTrue(turned, "The window did not turn.")
    }

    /// Reads the mark of the switch or menu picker labelled `label`, scrolling it into view: a switch's 0 or 1, a
    /// picker's choice. Returns an empty string when there is none.
    func mark(_ label: String, in app: XCUIApplication) -> String {
        let predicate = NSPredicate(format: "label BEGINSWITH %@ AND elementType IN %@", label,
                                    [XCUIElement.ElementType.switch, .button].map(\.rawValue))
        let element = app.descendants(matching: .any).matching(predicate).firstMatch
        revealElement(element, in: app)
        guard element.exists else { return "" }
        // A menu picker's button carries its choice as a value, or after its label.
        let value = element.value as? String ?? ""
        return value.isEmpty
            ? String(element.label.dropFirst(label.count).drop(while: { $0 == "," || $0 == " " }))
            : value
    }

    /// Scrolls the page until `element` can be tapped: towards it when it is built, and otherwise down the page first
    /// and back to the top after, since an off-screen row is not in the hierarchy until scrolled near.
    ///
    /// On iPad, Settings opens in a sheet over `HomeView`: `lists.firstMatch` is `HomeView`'s background scroll view,
    /// whose swipe lands on the dimming scrim outside the sheet, so the frontmost collection view is chosen once before
    /// scrolling, and an unbuilt row takes one `exists` look per swipe rather than a multi-sample hittability wait.
    func revealElement(_ element: XCUIElement, in app: XCUIApplication) {
        if element.exists && element.waitUntilHittable(timeout: 5) {
            return
        }
        let collections = app.collectionViews
        let count = collections.count
        let lists = app.descendants(matching: .any).matching(Self.listPredicate)
        let host: XCUIElement
        if count > 0 {
            host = collections.element(boundBy: count - 1)
        } else if lists.firstMatch.exists {
            host = lists.firstMatch
        } else {
            host = app.windows.firstMatch
        }
        for scroll in 0..<Self.maximumScrolls {
            let isAbove = element.exists
                ? element.frame.midY < host.frame.midY
                : scroll >= Self.downwardScrolls
            if isAbove {
                host.swipeDown(velocity: .slow)
            } else {
                host.swipeUp(velocity: .slow)
            }
            if element.exists && element.waitUntilHittable(timeout: 2) {
                return
            }
        }
    }

    private static let downwardScrolls = 4
    private static let maximumScrolls = 10

    /// Shows the reader's panel, which carries the toolbar, with a tap in the middle of the page.
    func showReaderPanel(in app: XCUIApplication) {
        let indicator = app.staticTexts.matching(identifier: AccessibilityIdentifiers.readingPageIndicator).firstMatch
        guard !indicator.waitForExistence(timeout: 2) else { return }
        app.requireElement(AccessibilityIdentifiers.readingPages)
            .coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .tap()
        XCTAssertTrue(indicator.waitForExistence(timeout: 15), "The reader did not show its panel.")
    }

    /// Checks `item`, opened from `source`, is beside its source upright, turned and upright again. A dialog is
    /// opened before each turn and must stay up through it. A menu may close in a turn, so it is opened after each
    /// turn: a menu reopened right after a turn once left the app animating for minutes on an iPhone simulator.
    /// An open menu or popover covers its source, so the item is read open and the source after it closes.
    func checkAnchorThroughTurns(
        of item: XCUIElement, from source: XCUIElement, isDialog: Bool, named name: String,
        outside: XCUIElement? = nil, in app: XCUIApplication
    ) {
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft, .portrait] {
            if !isDialog {
                turn(app, to: orientation)
            }
            source.tapWhenHittable(name)
            XCTAssertTrue(item.waitForExistence(timeout: 15), "\(name) did not open.")
            if isDialog {
                turn(app, to: orientation)
                XCTAssertTrue(item.waitForExistence(timeout: 15), "\(name) closed in a turn.")
            }
            let itemFrame = item.frame
            dismissPopover(in: app, outside: outside, until: item)
            XCTAssertTrue(source.waitForExistence(timeout: 15), "\(name)'s control left.")
            let side = orientation.isLandscape ? "landscape" : "portrait"
            if !(isDialog && UIDevice.current.userInterfaceIdiom == .phone) {
                // A phone shows a dialog as a sheet along the bottom edge, not beside its control.
                requireAnchored(itemFrame, to: source.frame, named: "\(name) in \(side)")
            }
        }
    }

    /// On iPad a dialog or menu is a popover beside its source, and a menu is beside it on a phone too.
    func requireAnchored(
        _ item: CGRect, to source: CGRect, named name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        let reach = source.insetBy(dx: -Self.anchorReach, dy: -Self.anchorReach)
        XCTAssertTrue(
            reach.intersects(item), "\(name) at \(item) left its source at \(source).", file: file, line: line
        )
    }

    /// How far a popover's nearest item may sit from its source: the arrow and the popover's margin.
    private static let anchorReach: CGFloat = 160

    /// Closes an open menu, popover or dialog without choosing anything: a menu by a tap on an inert `outside` view
    /// (since iPadOS forwards a context-menu outside tap to the control beneath it), and a confirmation dialog by its
    /// dimming region away from the edges, where a turned phone's camera housing takes no taps.
    func dismissPopover(in app: XCUIApplication, outside: XCUIElement? = nil, until item: XCUIElement) {
        if let outside {
            outside.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5)).tap()
        } else {
            let window = app.windows.firstMatch.frame
            let isInUpperHalf = item.exists && item.frame.midY < window.midY
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: isInUpperHalf ? 0.8 : 0.2)).tap()
        }
        XCTAssertTrue(item.waitForNonExistence(timeout: 15), "The popover did not close.")
    }

    /// Returns the page's search field, pulling the list down when its drawer is closed.
    func revealSearchField(in app: XCUIApplication) -> XCUIElement {
        let field = app.searchFields.firstMatch
        if field.waitUntilHittable(timeout: 10) {
            return field
        }
        for _ in 0..<Self.maximumPulls where !field.waitUntilHittable(timeout: 2) {
            let list = app.descendants(matching: .any).matching(Self.listPredicate).firstMatch
            (list.exists ? list : app.windows.firstMatch).swipeDown(velocity: .slow)
        }
        return field
    }

    private static let maximumPulls = 3

    private static let listPredicate = NSPredicate(
        format: "elementType IN %@",
        [XCUIElement.ElementType.collectionView, .table, .scrollView].map(\.rawValue)
    )
}
