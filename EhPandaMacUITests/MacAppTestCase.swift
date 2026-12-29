import AutomationIdentifiers
import Foundation
import XCTest

@MainActor
class MacAppTestCase: XCTestCase {
    static let primaryGID = "3103480"
    static let frontPageGID = "2668617"
    static let primaryMarkerTitle = "EhPanda UITest Fixture"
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
            "EHPANDA_UITEST_DOWNLOAD_ROOT": "~/tmp/EhPandaMacUITests-\(UUID().uuidString)"
        ]
        for (key, value) in extraEnvironment {
            environment[key] = value
        }
        app.launchEnvironment = environment
        app.launch()

        addTeardownBlock {
            app.terminate()
        }

        let main = mainWindow(in: app)
        XCTAssertTrue(
            main.waitForExistence(timeout: Self.settleTimeout),
            "Main EhPanda window did not appear."
        )
        app.activate()
        return app
    }

    func mainWindow(in app: XCUIApplication) -> XCUIElement {
        app.windows.matching(identifier: "main").firstMatch
    }

    func sidebarOutline(in window: XCUIElement) -> XCUIElement {
        window.outlines.firstMatch
    }

    func waitForCondition(
        timeout: TimeInterval = MacAppTestCase.settleTimeout,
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

    func clickWhenHittable(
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
        element.click()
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
        targetCard?.click()

        let detail = window.descendants(matching: .any)[AccessibilityIdentifiers.galleryView].firstMatch
        XCTAssertTrue(
            detail.waitForExistence(timeout: Self.settleTimeout),
            "GalleryView did not push in the main window.",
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
        clickWhenHittable(readButton, name: "Gallery Read button", file: file, line: line)

        let reader = app.descendants(matching: .any)[AccessibilityIdentifiers.readingView].firstMatch
        XCTAssertTrue(
            reader.waitForExistence(timeout: Self.settleTimeout),
            "Reader view did not appear.",
            file: file,
            line: line
        )
        return reader
    }

    func waitForReaderPage(
        in reader: XCUIElement,
        timeout: TimeInterval = MacAppTestCase.settleTimeout,
        matching predicate: (Int) -> Bool
    ) -> Int? {
        let indicator = reader.staticTexts[AccessibilityIdentifiers.readingPageIndicator].firstMatch
        let deadline = Date().addingTimeInterval(timeout)
        var lastRevealAttempt = Date.distantPast

        while Date() < deadline {
            if let page = currentReaderPage(in: reader), predicate(page) {
                return page
            }
            if !indicator.exists, Date().timeIntervalSince(lastRevealAttempt) >= 0.8 {
                reader.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).click()
                lastRevealAttempt = Date()
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        if let page = currentReaderPage(in: reader), predicate(page) {
            return page
        }
        return nil
    }

    func currentReaderPage(in reader: XCUIElement) -> Int? {
        let pages = reader.descendants(matching: .any)[AccessibilityIdentifiers.readingPages].firstMatch
        if pages.exists, let value = pages.value as? String, let parsed = Self.firstPageNumber(in: value) {
            return parsed
        }
        let indicator = reader.staticTexts[AccessibilityIdentifiers.readingPageIndicator].firstMatch
        if indicator.exists {
            let text = indicator.label.isEmpty ? (indicator.value as? String ?? "") : indicator.label
            if let parsed = Self.firstPageNumber(in: text) {
                return parsed
            }
        }
        return nil
    }

    private static func firstPageNumber(in text: String) -> Int? {
        let components = text.split(whereSeparator: { !$0.isNumber })
        return components.first.flatMap({ Int($0) })
    }
}
