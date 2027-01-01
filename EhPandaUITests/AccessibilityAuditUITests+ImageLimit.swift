import AutomationIdentifiers
import XCTest

extension AccessibilityAuditUITests {
    func testAccountImageLimitAudit() throws {
        for size: UIContentSizeCategory in [.large, .accessibilityExtraExtraExtraLarge] {
            let sizeName = size == .large ? "Large" : "AX5"
            let app = try launch(
                tab: "setting",
                preferredContentSizeCategory: size,
                environment: [
                    "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
                    "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session",
                    UITestConstants.imageLimitModeEnvironmentKey: "normal"
                ]
            )
            defer { app.terminate() }
            try pushSettingRow("Account", in: app)
            let usageRow = app.descendants(matching: .any)[AccessibilityIdentifiers.imageLimitUsageRow].firstMatch
            XCTAssertTrue(usageRow.waitForExistence(timeout: 15), "Image Limit row did not appear.")
            try scrollUntilHittable(usageRow, in: app, of: app, direction: .upward)
            try audit(app, surface: "Settings › Account › Image Limit (\(sizeName))")
        }
    }

    func testReadingImageLimitAudit() throws {
        for size: UIContentSizeCategory in [.large, .accessibilityExtraExtraExtraLarge] {
            let sizeName = size == .large ? "Large" : "AX5"
            let app = XCUIApplication()
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", size.rawValue]
            let galleryURL = try XCTUnwrap(UITestConstants.galleryURL(scheme: "ehpanda"))
            try app.openCold(galleryURL, extraEnvironment: [
                "EHPANDA_AUTOMATION_IPB_MEMBER_ID": "fixture-member",
                "EHPANDA_AUTOMATION_IPB_PASS_HASH": "fixture-session",
                UITestConstants.imageLimitModeEnvironmentKey: "normal",
                UITestConstants.reader509sEnvironmentKey: "1"
            ])
            defer { app.terminate() }
            app.requireForeground()
            app.requireLoadedGalleryDetail()
            app.buttons["Read"].firstMatch.tapWhenHittable("Read")
            app.requireElement(AccessibilityIdentifiers.readingView)
            let blockedView = app.descendants(matching: .any)[
                AccessibilityIdentifiers.readerImageLimitView
            ].firstMatch
            XCTAssertTrue(
                blockedView.waitForExistence(timeout: 20),
                "ReaderImageLimitView did not appear for accessibility audit."
            )
            try audit(app, surface: "Reading › Image Limit (\(sizeName))")
        }
    }
}
