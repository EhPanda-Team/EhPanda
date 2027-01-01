import AutomationIdentifiers
import XCTest

@MainActor
final class ImageLimitUITests: XCTestCase {
    private enum Copy {
        static let settings = "Settings"
        static let account = "Account"
        static let imageLimitSectionTitle = "Image Limit"
        static let resetButton = "Reset Image Limit"
        static let resetConfirmAction = "Reset Limit"
        static let unlockButton = "Unlock for 24 Hours"
        static let unlockConfirmAction = "Unlock"
        static let cancel = "Cancel"
        static let retry = "Retry"
        static let read = "Read"
        static let limitReached = "Limit Reached"
        static let restricted = "Restricted"
        static let unrestricted = "Unrestricted"
        static let fetchFailed = "Couldn’t load image limit details."
        static let insufficientFunds = "Not enough Gallery Points and Credits to cover the cost."
        static let purchaseSucceeded = "Your image limit has been updated, so you can keep viewing images."
    }

    private let requestLogURL = FileManager.default.temporaryDirectory
        .appending(path: "image-limit-requests-\(UUID().uuidString).log")

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: requestLogURL.path()) {
            try FileManager.default.removeItem(at: requestLogURL)
        }
    }

    func testSignedOutAccountOmitsImageLimitSection() throws {
        let app = try launchAccountSettings(signedIn: false)
        defer { app.terminate() }

        let section = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitSection].firstMatch
        XCTAssertFalse(section.exists, "Signed-out Account must omit the Image Limit section.")
        XCTAssertFalse(
            app.staticTexts[Copy.imageLimitSectionTitle].exists,
            "Signed-out Account must omit the Image Limit header."
        )
        XCTAssertFalse(
            app.buttons[AccessibilityIdentifiers.imageLimitPurchaseButton].exists,
            "Signed-out Account must omit the purchase button."
        )
        let logContents = try readRequestLog()
        XCTAssertFalse(logContents.contains("/home.php"), "Signed-out Account must not request home.php.")
        XCTAssertFalse(logContents.contains("/exchange.php"), "Signed-out Account must not request exchange.php.")
    }

    func testSignedInAccountDisplaysBalancesConfirmsAndRefreshes() throws {
        let app = try launchAccountSettings(signedIn: true, mode: "normal")
        defer { app.terminate() }

        let usageRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitUsageRow].firstMatch
        try scrollIntoReach(usageRow, in: app)
        let gpRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitGalleryPointsRow].firstMatch
        let creditsRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitCreditsRow].firstMatch
        let purchaseButton = app.buttons[AccessibilityIdentifiers.imageLimitPurchaseButton].firstMatch

        XCTAssertTrue(gpRow.waitForExistence(timeout: 10), "Gallery Points row is missing.")
        XCTAssertTrue(creditsRow.waitForExistence(timeout: 10), "Credits row is missing.")
        try scrollIntoReach(purchaseButton, in: app)
        XCTAssertTrue(purchaseButton.isEnabled, "Reset Image Limit button should be enabled when affordable.")

        // Tap -> live re-read -> confirmation dialog -> Cancel leaves balances unchanged.
        purchaseButton.tapWhenHittable("Reset Image Limit")
        let confirmAction = app.buttons[Copy.resetConfirmAction].firstMatch
        XCTAssertTrue(confirmAction.waitForExistence(timeout: 15), "Reset confirmation dialog did not appear.")
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "1,240 GP")).firstMatch.exists,
            "Confirmation dialog must state the live GP cost."
        )
        XCTAssertTrue(
            app.staticTexts.containing(
                NSPredicate(format: "label CONTAINS %@", "Credits may be converted")
            ).firstMatch.exists,
            "Confirmation dialog must explain automatic Credits conversion."
        )

        dismissConfirmationDialog(in: app)
        XCTAssertTrue(confirmAction.waitForNonExistence(timeout: 10), "Confirmation dialog did not dismiss.")
        XCTAssertFalse(try hasHomePurchasePost(), "Canceling must not issue a purchase POST to home.php.")

        // Confirm destructive Reset Limit -> updated balances + success toast.
        purchaseButton.tapWhenHittable("Reset Image Limit")
        XCTAssertTrue(
            confirmAction.waitForExistence(timeout: 15),
            "Reset confirmation dialog did not reopen on second tap."
        )
        confirmAction.tapWhenHittable("Confirm Reset Limit")

        let toast = app.descendants(matching: .any)[AccessibilityIdentifiers.toastMessage].firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 15), "Success toast did not appear after purchase.")
        XCTAssertTrue(
            toast.label.contains(Copy.purchaseSucceeded)
                || app.staticTexts[Copy.purchaseSucceeded].exists,
            "Success toast should describe the updated image limit."
        )
        XCTAssertTrue(try hasHomePurchasePost(), "Confirmed purchase must send POST to home.php.")
    }

    func testOverLimitShowsUnclampedNumbersAndLimitReached() throws {
        let app = try launchAccountSettings(signedIn: true, mode: "over_limit")
        defer { app.terminate() }

        let usageRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitUsageRow].firstMatch
        try scrollIntoReach(usageRow, in: app)
        let badgePredicate = NSPredicate(format: "value CONTAINS %@", Copy.limitReached)
        let badgeExpectation = XCTNSPredicateExpectation(predicate: badgePredicate, object: usageRow)
        let badgeResult = XCTWaiter.wait(for: [badgeExpectation], timeout: 10)
        XCTAssertTrue(
            badgeResult == .completed || app.staticTexts[Copy.limitReached].exists,
            "Over-limit state must show an explicit non-color Limit Reached badge."
        )
        let hasUnclampedCount = app.staticTexts
            .containing(NSPredicate(format: "label CONTAINS %@", "5,120"))
            .firstMatch.exists
            || (usageRow.value as? String)?.contains("5,120") == true
        XCTAssertTrue(hasUnclampedCount, "Over-limit state must display the un-clamped 5,120 count.")
    }

    func testIPRestrictedModeShowsNoNumbersAndUnlockOffer() throws {
        let app = try launchAccountSettings(signedIn: true, mode: "ip_restricted")
        defer { app.terminate() }

        let usageRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitUsageRow].firstMatch
        try scrollIntoReach(usageRow, in: app)
        let restrictedPredicate = NSPredicate(format: "value CONTAINS %@", Copy.restricted)
        let restrictedExpectation = XCTNSPredicateExpectation(predicate: restrictedPredicate, object: usageRow)
        let restrictedMatch = XCTWaiter.wait(for: [restrictedExpectation], timeout: 10) == .completed
            || app.staticTexts[Copy.restricted].exists
        XCTAssertTrue(restrictedMatch, "IP-restricted mode must show Restricted status.")
        XCTAssertFalse(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "/ 5,000")).firstMatch.exists,
            "IP-based mode must not show numeric usage fractions."
        )

        let unlockButton = app.buttons[AccessibilityIdentifiers.imageLimitPurchaseButton].firstMatch
        try scrollIntoReach(unlockButton, in: app)
        XCTAssertTrue(
            unlockButton.label.contains(Copy.unlockButton) || app.buttons[Copy.unlockButton].exists,
            "IP-restricted mode must expose the 24-Hour Unlock button."
        )

        unlockButton.tapWhenHittable("Unlock for 24 Hours")
        let confirmUnlock = app.buttons[Copy.unlockConfirmAction].firstMatch
        XCTAssertTrue(confirmUnlock.waitForExistence(timeout: 15), "Unlock confirmation dialog did not appear.")
        confirmUnlock.tapWhenHittable("Confirm Unlock")

        let unrestrictedPredicate = NSPredicate(format: "value CONTAINS %@", Copy.unrestricted)
        let unrestrictedExpectation = XCTNSPredicateExpectation(predicate: unrestrictedPredicate, object: usageRow)
        let unrestrictedMatch = XCTWaiter.wait(for: [unrestrictedExpectation], timeout: 15) == .completed
            || app.staticTexts[Copy.unrestricted].exists
        XCTAssertTrue(
            unrestrictedMatch,
            "Confirmed 24-hour unlock did not refresh to Unrestricted."
        )
    }

    func testInsufficientFundsDisablesPurchaseButtonWithReason() throws {
        let app = try launchAccountSettings(signedIn: true, mode: "insufficient")
        defer { app.terminate() }

        let purchaseButton = app.buttons[AccessibilityIdentifiers.imageLimitPurchaseButton].firstMatch
        try scrollIntoReach(purchaseButton, in: app)
        XCTAssertFalse(purchaseButton.isEnabled, "Insufficient funds must disable the purchase button.")

        let reason = app.descendants(matching: .any)[
            AccessibilityIdentifiers.imageLimitInsufficientFundsReason
        ].firstMatch
        try scrollIntoReach(reason, in: app, requireHittable: false)
        XCTAssertTrue(
            reason.exists || app.staticTexts[Copy.insufficientFunds].exists,
            "Insufficient funds reason text must appear beneath the disabled button."
        )
    }

    func testFetchErrorShowsRetryAndRecovers() throws {
        let app = try launchAccountSettings(signedIn: true, mode: "error")
        defer { app.terminate() }

        let retryButton = app.buttons[AccessibilityIdentifiers.imageLimitRetryButton].firstMatch
        try scrollIntoReach(retryButton, in: app)
        XCTAssertTrue(
            app.staticTexts[Copy.fetchFailed].exists,
            "Initial fetch error must show the localized failure message."
        )
        XCTAssertFalse(
            app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitUsageRow].exists,
            "Initial fetch error must never show placeholder zeros."
        )

        retryButton.tapWhenHittable("Retry image limit fetch")
        let usageRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitUsageRow].firstMatch
        XCTAssertTrue(
            usageRow.waitForExistence(timeout: 15),
            "Tapping Retry did not recover and load the Image Limit rows."
        )
    }

    func testReader509BlockedPageRecoveryReloadsBlockedPageOnce() throws {
        let app = XCUIApplication()
        let galleryURL = try XCTUnwrap(UITestConstants.galleryURL(scheme: "ehpanda"))
        try app.openCold(galleryURL, extraEnvironment: [
            "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
            "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session",
            UITestConstants.imageLimitModeEnvironmentKey: "normal",
            UITestConstants.reader509sEnvironmentKey: "1",
            UITestConstants.requestLogEnvironmentKey: requestLogURL.path()
        ])
        defer { app.terminate() }
        app.requireForeground()
        app.requireLoadedGalleryDetail()

        let readButton = app.buttons[Copy.read].firstMatch
        readButton.tapWhenHittable("Read")
        app.requireElement(AccessibilityIdentifiers.readingView)

        let blockedView = app.descendants(matching: .any)[AccessibilityIdentifiers.readerImageLimitView].firstMatch
        XCTAssertTrue(
            blockedView.waitForExistence(timeout: 20),
            "509 placeholder did not surface ReaderImageLimitView."
        )

        let purchaseButton = blockedView.buttons[AccessibilityIdentifiers.readerImageLimitPurchaseButton].firstMatch
        XCTAssertTrue(purchaseButton.waitForExistence(timeout: 10), "Reader purchase button missing.")
        purchaseButton.tapWhenHittable("Reader Reset Image Limit")

        let confirmAction = app.buttons[Copy.resetConfirmAction].firstMatch
        XCTAssertTrue(confirmAction.waitForExistence(timeout: 15), "Reader confirmation dialog did not appear.")
        confirmAction.tapWhenHittable("Confirm Reader Reset Limit")

        XCTAssertTrue(
            blockedView.waitForNonExistence(timeout: 20),
            "ReaderImageLimitView did not clear after confirmed purchase and page reload."
        )
        XCTAssertTrue(
            try hasHomePurchasePost(),
            "Reader purchase confirmation must send POST to home.php."
        )
        XCTAssertTrue(
            app.descendants(matching: .any)[AccessibilityIdentifiers.readingView].exists,
            "Reader must stay open after recovering the blocked page."
        )
    }
}

// MARK: Helpers

private extension ImageLimitUITests {
    func launchAccountSettings(signedIn: Bool, mode: String = "normal") throws -> XCUIApplication {
        let app = XCUIApplication()
        var environment: [String: String] = [
            "EHPANDA_AUTOMATION_TAB": "setting",
            UITestConstants.imageLimitModeEnvironmentKey: mode,
            UITestConstants.requestLogEnvironmentKey: requestLogURL.path()
        ]
        if signedIn {
            environment["EHPANDA_AUTOMATION_IPB_MEMBER_ID"] = "fixture-member"
            environment["EHPANDA_AUTOMATION_IPB_PASS_HASH"] = "fixture-session"
        }
        try app.launchStubbed(extraEnvironment: environment)
        app.requireForeground()
        XCTAssertTrue(
            app.navigationBars[Copy.settings].waitForExistence(timeout: 15),
            "Settings navigation bar did not appear."
        )

        let accountButton = app.buttons[Copy.account].firstMatch
        try scrollIntoReach(accountButton, in: app)
        accountButton.tapWhenHittable("Account")
        XCTAssertTrue(
            app.navigationBars[Copy.account].waitForExistence(timeout: 15),
            "Account navigation bar did not appear."
        )
        return app
    }

    func scrollIntoReach(
        _ element: XCUIElement,
        in app: XCUIApplication,
        requireHittable: Bool = true,
        line: UInt = #line
    ) throws {
        let list = app.collectionViews.firstMatch
        var swipes = 0
        while !element.exists, swipes < 8 {
            list.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(element.waitForExistence(timeout: 15), "\(element) did not appear.", line: line)
        if requireHittable {
            while !element.isHittable, swipes < 8 {
                list.swipeUp()
                swipes += 1
            }
            XCTAssertTrue(element.isHittable, "\(element) never came into reach.", line: line)
        }
    }

    func dismissConfirmationDialog(in app: XCUIApplication) {
        let cancel = app.buttons[Copy.cancel].firstMatch
        if cancel.exists && cancel.isHittable {
            cancel.tapWhenHittable("Cancel confirmation dialog")
            return
        }
        let popoverDismiss = app.otherElements["PopoverDismissRegion"].firstMatch
        if popoverDismiss.exists {
            popoverDismiss.tap()
            return
        }
        app.navigationBars[Copy.account].staticTexts[Copy.account].firstMatch.tap()
    }

    func readRequestLog() throws -> String {
        guard FileManager.default.fileExists(atPath: requestLogURL.path()) else {
            return ""
        }
        return try String(contentsOf: requestLogURL, encoding: .utf8)
    }

    func loggedRequests() throws -> [String] {
        try readRequestLog().split(separator: "\n").map(String.init)
    }

    func hasHomePurchasePost() throws -> Bool {
        try loggedRequests().contains(where: { $0.hasPrefix("POST ") && $0.hasSuffix("/home.php") })
    }
}
