import AutomationIdentifiers
import XCTest

@MainActor
final class VisionReaderAndSettingsUITests: VisionAppTestCase {
    func testReaderOrnamentMinimalTopBarAndEscapeDismissal() throws {
        let app = try launchStubbedApp()
        let reader = openStubbedReader(in: app)

        let closeButton = reader.buttons["Close"].firstMatch
        let appCloseButton = app.buttons["Close"].firstMatch
        if !closeButton.exists && !appCloseButton.exists {
            reader.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }

        let resolvedClose = closeButton.exists ? closeButton : appCloseButton
        XCTAssertTrue(
            resolvedClose.waitForExistence(timeout: Self.settleTimeout),
            "Reader Close button did not appear."
        )

        let dualPageButton = app.buttons["Dual-Page Mode"].firstMatch
        let readingSettingsButton = app.buttons["Reading Settings"].firstMatch
        XCTAssertTrue(dualPageButton.waitForExistence(timeout: Self.settleTimeout))
        XCTAssertTrue(readingSettingsButton.waitForExistence(timeout: Self.settleTimeout))
        XCTAssertFalse(app.buttons["Live Text"].exists)
        XCTAssertFalse(app.buttons["Translate"].exists)

        let ornament = app.descendants(matching: .any)[AccessibilityIdentifiers.readingLowerPanel].firstMatch
        XCTAssertTrue(
            ornament.waitForExistence(timeout: Self.settleTimeout),
            "VisionReaderOrnament did not appear for multi-page stubbed gallery."
        )
        attachScreenshot(named: "Vision Reader - Controls and Ornament")

        tapWhenHittable(readingSettingsButton, name: "Reader Reading Settings button")
        let maxZoom = app.descendants(matching: .any)["Maximum Zoom"].firstMatch
        XCTAssertTrue(
            maxZoom.waitForExistence(timeout: Self.settleTimeout),
            "Reading Settings sheet did not appear."
        )
        XCTAssertFalse(app.descendants(matching: .any)["Turn Pages with Volume Buttons"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["Automatic Layout"].exists)
        attachScreenshot(named: "Vision Reader - Reading Settings")

        app.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(
            maxZoom.waitForNonExistence(timeout: Self.settleTimeout),
            "First Escape did not dismiss Reading Settings sheet before closing reader."
        )
        XCTAssertTrue(reader.exists, "Reader must stay open after first Escape dismisses Reading Settings.")

        app.typeKey(XCUIKeyboardKey.escape.rawValue, modifierFlags: [])
        XCTAssertTrue(
            reader.waitForNonExistence(timeout: Self.settleTimeout),
            "Second Escape did not close the reader."
        )
        let galleryDetail = mainWindow(in: app).descendants(matching: .any)[
            AccessibilityIdentifiers.galleryView
        ].firstMatch
        XCTAssertTrue(galleryDetail.exists, "Gallery Detail should remain visible after closing reader.")
    }

    func testSettingsSplitViewAndVisionExclusions() throws {
        let app = try launchStubbedApp()
        let window = mainWindow(in: app)

        tapWhenHittable(tabButton(named: "Settings", in: app), name: "Settings tab")

        let sidebarItems = ["Account", "General", "Appearance", "Downloads", "Reading", "Laboratory", "About"]
        for item in sidebarItems {
            let row = window.descendants(matching: .any)[item].firstMatch
            XCTAssertTrue(
                row.waitForExistence(timeout: Self.settleTimeout),
                "Settings split sidebar did not expose \(item)."
            )
        }

        tapWhenHittable(window.descendants(matching: .any)["Appearance"].firstMatch, name: "Appearance row")
        XCTAssertTrue(
            window.descendants(matching: .any)["Show Tags in List"].firstMatch.waitForExistence(
                timeout: Self.settleTimeout
            )
        )
        XCTAssertFalse(window.descendants(matching: .any)["Theme"].exists)
        XCTAssertFalse(window.descendants(matching: .any)["App Icon"].exists)
        XCTAssertFalse(window.descendants(matching: .any)["Privacy Mask"].exists)
        attachScreenshot(named: "Vision Settings - Appearance")

        tapWhenHittable(window.descendants(matching: .any)["Downloads"].firstMatch, name: "Downloads row")
        XCTAssertTrue(
            window.descendants(matching: .any)["Simultaneous Downloads"].firstMatch.waitForExistence(
                timeout: Self.settleTimeout
            )
        )
        XCTAssertFalse(window.descendants(matching: .any)["Allow Cellular Downloads"].exists)
        attachScreenshot(named: "Vision Settings - Downloads")

        tapWhenHittable(window.descendants(matching: .any)["Reading"].firstMatch, name: "Reading row")
        XCTAssertTrue(
            window.descendants(matching: .any)["Maximum Zoom"].firstMatch.waitForExistence(
                timeout: Self.settleTimeout
            )
        )
        XCTAssertFalse(window.descendants(matching: .any)["Automatic Layout"].exists)
        XCTAssertFalse(window.descendants(matching: .any)["Turn Pages with Volume Buttons"].exists)
        attachScreenshot(named: "Vision Settings - Reading")
    }
}
