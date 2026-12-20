import AutomationIdentifiers
import XCTest

@MainActor
final class FilterRulesTitleLayoutUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTitleAtColdLaunchLarge() throws {
        try checkColdTitle(at: .large)
    }

    func testTitleAtColdLaunchAX1() throws {
        try checkColdTitle(at: .accessibility1)
    }

    func testTitleAtColdLaunchAX3() throws {
        try checkColdTitle(at: .accessibility3)
    }

    func testTitleAtColdLaunchAX5() throws {
        try checkColdTitle(at: .accessibility5)
    }

    func testTitleSurvivesALiveSizeChange() throws {
        let app = XCUIApplication()
        addTeardownBlock { @MainActor in
            LiveTextSize.reset()
        }
        try openFilterRules(in: app, rules: Self.oneRuleOfEachKind, size: nil)
        for size in [LiveTextSize.Size.accessibility5, .large] {
            LiveTextSize.set(size, returningTo: app)
            requireTitle(in: app, at: "live \(size.name)")
            keepScreenshot("filter-rules-live-\(size.name)", of: app)
        }
    }

    func testEmptyStateTitleAndAddRuleAreReachableAtAX5() throws {
        let app = XCUIApplication()
        try openFilterRules(in: app, rules: "[]", size: .accessibility5)
        let title = app.staticTexts[Copy.emptyTitle]
        XCTAssertTrue(title.waitForExistence(timeout: 15), "The empty state has no No Rules Yet title at AX5.")
        let button = emptyStateAddButton(in: app)
        var swipes = 0
        while !button.isHittable, swipes < Self.maximumSwipes {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(
            button.waitUntilHittable(timeout: XCUIElement.hittableTimeout),
            "The empty state's Add Rule button is out of reach at AX5."
        )
        keepScreenshot("filter-rules-empty-AX5", of: app)
    }

    func testAddRuleOpensNewRuleWithTheKeywordFieldFocused() throws {
        let app = XCUIApplication()
        try openFilterRules(in: app, rules: Self.oneRuleOfEachKind, size: nil)
        app.navigationBars[Copy.title].buttons[Copy.addRule].tapWhenHittable("Add Rule")
        XCTAssertTrue(
            app.navigationBars[Copy.newRule].waitForExistence(timeout: 15),
            "Add Rule did not open New Rule."
        )
        let field = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ AND (elementType == %d OR elementType == %d)",
                                  Copy.keyword, XCUIElement.ElementType.textField.rawValue,
                                  XCUIElement.ElementType.textView.rawValue))
            .firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15), "New Rule has no Keyword field.")
        let focused = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field
        )
        XCTAssertEqual(
            XCTWaiter.wait(for: [focused], timeout: 10), .completed, "The Keyword field has no keyboard focus."
        )
        keepScreenshot("filter-rules-new-rule", of: app)
    }
}

// MARK: Helpers

private extension FilterRulesTitleLayoutUITests {
    enum Copy {
        static let account = "Account"
        static let title = "Filter Rules"
        static let emptyTitle = "No Rules Yet"
        static let addRule = "Add Rule"
        static let newRule = "New Rule"
        static let keyword = "Keyword"
    }

    static let maximumSwipes = 8
    static let oneRuleOfEachKind = """
        [{"kind":"titleKeyword","value":"Full Color"},{"kind":"uploader","value":"hobohobo"},\
        {"kind":"tag","value":"f:catgirl"},{"kind":"namespace","value":"parody"}]
        """

    func checkColdTitle(at size: LiveTextSize.Size) throws {
        let app = XCUIApplication()
        try openFilterRules(in: app, rules: Self.oneRuleOfEachKind, size: size)
        keepScreenshot("filter-rules-\(size.name)", of: app)
        app.terminate()
    }

    func openFilterRules(in app: XCUIApplication, rules: String, size: LiveTextSize.Size?) throws {
        app.launchArguments = size.map({ ["-UIPreferredContentSizeCategoryName", $0.category.rawValue] }) ?? []
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "setting",
            UITestConstants.filterRulesEnvironmentKey: rules
        ])
        app.requireForeground()
        let sizeName = size?.name ?? "launch"

        let account = app.buttons[Copy.account].firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: 15), "Settings has no Account row at \(sizeName).")
        reveal(account, in: app)
        account.tapWhenHittable("The Account row")

        let row = app.buttons[AccessibilityIdentifiers.settingFilterRules]
        XCTAssertTrue(row.waitForExistence(timeout: 15), "Account has no Filter Rules row at \(sizeName).")
        reveal(row, in: app)
        row.tapWhenHittable("The Filter Rules row")
        requireTitle(in: app, at: sizeName)
    }

    func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        var swipes = 0
        while !element.isHittable, swipes < Self.maximumSwipes {
            app.swipeUp()
            swipes += 1
        }
    }

    func requireTitle(in app: XCUIApplication, at size: String) {
        let bar = app.navigationBars[Copy.title]
        XCTAssertTrue(bar.waitForExistence(timeout: 15), "Filter Rules is not up at \(size).")
        XCTAssertTrue(
            bar.staticTexts[Copy.title].waitForExistence(timeout: 15)
                || app.staticTexts[Copy.title].waitForExistence(timeout: 5),
            "Filter Rules shows no title at \(size)."
        )
    }

    func emptyStateAddButton(in app: XCUIApplication) -> XCUIElement {
        let toolbarButton = app.navigationBars[Copy.title].buttons[Copy.addRule]
        let buttons = app.buttons.matching(NSPredicate(format: "label == %@", Copy.addRule))
        let toolbarFrame = toolbarButton.exists ? toolbarButton.frame : .null
        return buttons.allElementsBoundByIndex.first(where: { $0.frame != toolbarFrame }) ?? buttons.firstMatch
    }

    func keepScreenshot(_ name: String, of app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
