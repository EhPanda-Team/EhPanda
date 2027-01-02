import AutomationIdentifiers
import Foundation
import XCTest

@MainActor
class VisionAppTestCase: XCTestCase {
    static let primaryGID = "3103480"
    static let frontPageGID = "2668617"
    static let settleTimeout: TimeInterval = 30

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func launchStubbedApp(extraEnvironment: [String: String] = [:]) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += [
            "-ApplePersistenceIgnoreState", "YES",
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US"
        ]
        var environment: [String: String] = [
            "EHPANDA_UITEST_STUB_NETWORK": "1",
            "EHPANDA_UITEST_FIXTURE_DIR": "@bundle/UITestFixtures",
            "EHPANDA_UITEST_FIRST_LAUNCH": "answered",
            "EHPANDA_UITEST_READER_PAGES": "1",
            "EHPANDA_UITEST_DOWNLOAD_ROOT": "~/tmp/EhPandaVisionUITests-\(UUID().uuidString)"
        ]
        for (key, value) in extraEnvironment {
            environment[key] = value
        }
        app.launchEnvironment = environment
        app.launch()

        addTeardownBlock {
            app.terminate()
        }

        let window = mainWindow(in: app)
        XCTAssertTrue(
            window.waitForExistence(timeout: Self.settleTimeout),
            "Main EhPanda visionOS window did not appear."
        )
        return app
    }

    func mainWindow(in app: XCUIApplication) -> XCUIElement {
        app.windows.firstMatch
    }

    func waitForCondition(
        timeout: TimeInterval = VisionAppTestCase.settleTimeout,
        interval: TimeInterval = 0.25,
        _ condition: () -> Bool
    ) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() {
                return true
            }
            Thread.sleep(forTimeInterval: interval)
        } while Date() < deadline
        return false
    }

    func tapWhenHittable(
        _ element: XCUIElement,
        name: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            element.waitForExistence(timeout: Self.settleTimeout),
            "\(name) did not appear.",
            file: file,
            line: line
        )
        XCTAssertTrue(
            waitForCondition { element.exists && element.isHittable },
            "\(name) never became hittable.",
            file: file,
            line: line
        )
        element.tap()
    }

    func attachScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func tabButton(named title: String, in app: XCUIApplication) -> XCUIElement {
        let tabBarButton = app.tabBars.buttons[title].firstMatch
        if tabBarButton.exists {
            return tabBarButton
        }
        return app.buttons[title].firstMatch
    }

    @discardableResult
    func openStubbedGalleryDetail(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let window = mainWindow(in: app)
        let homeSections = window.descendants(matching: .any)[AccessibilityIdentifiers.homeSections].firstMatch
        XCTAssertTrue(
            homeSections.waitForExistence(timeout: Self.settleTimeout),
            "Home sections did not load.",
            file: file,
            line: line
        )

        let frontPageGridCard = window.staticTexts[
            AccessibilityIdentifiers.galleryGridTitle(id: Self.frontPageGID)
        ].firstMatch
        let frontPageButton = window.buttons[
            AccessibilityIdentifiers.homeFrontPageTitle(id: Self.frontPageGID)
        ].firstMatch
        let frontPageGroup = window.groups[
            AccessibilityIdentifiers.homeFrontPageTitle(id: Self.frontPageGID)
        ].firstMatch
        let frontPageAny = window.descendants(matching: .any)[
            AccessibilityIdentifiers.homeFrontPageTitle(id: Self.frontPageGID)
        ].firstMatch

        var targetCard: XCUIElement?
        let foundCard = waitForCondition {
            for candidate in [frontPageButton, frontPageGridCard, frontPageGroup, frontPageAny]
            where candidate.exists && candidate.isHittable {
                targetCard = candidate
                return true
            }
            return false
        }
        XCTAssertTrue(
            foundCard,
            "Stubbed Home gallery card did not become hittable. Window tree:\n\(window.debugDescription)",
            file: file,
            line: line
        )
        targetCard?.tap()

        let detail = window.descendants(matching: .any)[AccessibilityIdentifiers.galleryView].firstMatch
        XCTAssertTrue(
            detail.waitForExistence(timeout: Self.settleTimeout),
            "GalleryView did not push onto the active NavigationStack.",
            file: file,
            line: line
        )
        let readButton = window.buttons["Read"].firstMatch
        XCTAssertTrue(
            waitForCondition { readButton.exists && readButton.isHittable },
            "Gallery Read button did not become ready.",
            file: file,
            line: line
        )
        return detail
    }

    @discardableResult
    func openStubbedReader(
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        openStubbedGalleryDetail(in: app, file: file, line: line)
        let readButton = mainWindow(in: app).buttons["Read"].firstMatch
        tapWhenHittable(readButton, name: "Gallery Read button", file: file, line: line)

        let reader = app.descendants(matching: .any)[AccessibilityIdentifiers.readingView].firstMatch
        XCTAssertTrue(
            reader.waitForExistence(timeout: Self.settleTimeout),
            "Reader view did not appear.",
            file: file,
            line: line
        )
        return reader
    }
}
