import AutomationIdentifiers
import UIKit
import XCTest

@MainActor
final class FeedbackSheetUITests: XCTestCase {
    private enum Copy {
        static let about = "About"
        static let title = "Feedback"
        static let close = "Close"
        static let discardTitle = "Discard Feedback?"
        static let discard = "Discard Feedback"
        static let keepEditing = "Keep Editing"
    }

    private enum Way: CaseIterable {
        case close
        case swipe
        case escape
    }

    private static let topic = AccessibilityIdentifiers.feedbackTopic("connection")
    private static let maximumSwipes = 8

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testCloseAndSwipeAskTheSameQuestion() throws {
        let app = try launchAtAbout()
        let ways: [Way] = [.close, .swipe]

        for way in ways {
            openFeedback(in: app)
            leave(by: way, app)
            requireClosed(app, "\(way) with nothing chosen")
        }

        openFeedback(in: app)
        chooseTopic(in: app)
        for way in ways {
            leave(by: way, app)
            requireQuestion(in: app, "after \(way)")
            keepScreenshot("feedback-question-\(way)", app: app)
            keepEditing(in: app)
            requireKept(in: app, "Keep Editing after \(way)")
        }

        for way in ways {
            leave(by: way, app)
            requireQuestion(in: app, "after \(way)")
            app.buttons[Copy.discard].firstMatch.tapWhenHittable("Discard Feedback")
            requireClosed(app, "Discard Feedback after \(way)")
            openFeedback(in: app)
            XCTAssertFalse(app.buttons[Self.topic].isSelected, "The discarded topic is still chosen.")
            chooseTopic(in: app)
        }
        app.terminate()
    }

    func testEscAsksTheSameQuestionAsClose() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("Esc comes from the iPad's hardware keyboard.")
        }
        let app = try launchAtAbout()

        for way in Way.allCases {
            openFeedback(in: app)
            leave(by: way, app)
            requireClosed(app, "\(way) with nothing chosen")
        }

        openFeedback(in: app)
        chooseTopic(in: app)
        for way in Way.allCases {
            leave(by: way, app)
            requireQuestion(in: app, "after \(way)")
            keepScreenshot("feedback-ipad-question-\(way)", app: app)
            app.typeKey(.escape, modifierFlags: [])
            requireKept(in: app, "Esc in the question after \(way)")

            leave(by: way, app)
            requireQuestion(in: app, "after \(way)")
            tapOutsideTheQuestion(in: app)
            requireKept(in: app, "a tap outside the question after \(way)")
        }

        leave(by: .escape, app)
        requireQuestion(in: app, "after Esc")
        app.buttons[Copy.discard].firstMatch.tapWhenHittable("Discard Feedback")
        requireClosed(app, "Discard Feedback after Esc")
        app.terminate()
    }

    func testThePadSheetIsTheDesignedFormSheet() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("The form sheet of 580 x 660 is the iPad's.")
        }
        let app = try launchAtAbout()
        openFeedback(in: app)

        let window = app.windows.firstMatch.frame
        let sheet = SurfaceInventory.visibleBounds(in: try app.snapshot())
        let send = app.buttons[AccessibilityIdentifiers.feedbackSend].frame
        keepScreenshot("feedback-ipad-sheet", app: app)
        let measured = "sheet \(sheet), window \(window), Send \(send)"
        XCTContext.runActivity(named: "measured: \(measured)") { _ in }
        XCTAssertEqual(sheet.width, 580, accuracy: 1, "The width is not the designed one: \(measured).")
        XCTAssertEqual(sheet.height, 660, accuracy: 1, "The height is not the designed one: \(measured).")
        XCTAssertEqual(sheet.midX, window.midX, accuracy: 1, "The sheet is off center: \(measured).")
        XCTAssertEqual(sheet.midY, window.midY, accuracy: 1, "The sheet is off center: \(measured).")
        XCTAssertEqual(send.minX - sheet.minX, 16, accuracy: 1, "Send's leading margin: \(measured).")
        XCTAssertEqual(sheet.maxX - send.maxX, 16, accuracy: 1, "Send's trailing margin: \(measured).")

        leave(by: .close, app)
        requireClosed(app, "Close with nothing chosen")
        XCTAssertTrue(
            app.buttons[AccessibilityIdentifiers.aboutFeedbackRow].waitForExistence(timeout: 10),
            "About is not what the sheet opened from."
        )
        let behind = SurfaceInventory.visibleBounds(in: try app.snapshot())
        XCTAssertNotEqual(behind, window, "The Settings sheet is gone.")
        app.terminate()
    }
}

// MARK: Helpers

private extension FeedbackSheetUITests {
    func launchAtAbout() throws -> XCUIApplication {
        let app = XCUIApplication()
        try app.launchStubbed(extraEnvironment: [
            "EHPANDA_AUTOMATION_TAB": "setting",
            UITestConstants.feedbackEnvironmentKey: "sent"
        ])
        app.requireForeground()
        let about = app.buttons[Copy.about].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 15), "Settings has no About row.")
        var swipes = 0
        while !about.isHittable, swipes < Self.maximumSwipes {
            app.swipeUp()
            swipes += 1
        }
        about.tapWhenHittable("The About row")
        return app
    }

    func openFeedback(in app: XCUIApplication) {
        app.buttons[AccessibilityIdentifiers.aboutFeedbackRow].tapWhenHittable("Send Feedback")
        XCTAssertTrue(
            app.navigationBars[Copy.title].waitForExistence(timeout: 10), "Send Feedback opened no page."
        )
    }

    func chooseTopic(in app: XCUIApplication) {
        let topic = app.buttons[Self.topic]
        topic.tapWhenHittable("Connection or Loading Issue")
        XCTAssertTrue(topic.isSelected, "A tap did not choose the topic.")
    }

    private func leave(by way: Way, _ app: XCUIApplication) {
        let bar = app.navigationBars[Copy.title]
        switch way {
        case .close:
            bar.buttons[Copy.close].tapWhenHittable("Close")
        case .swipe:
            let start = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let distance = app.windows.firstMatch.frame.height * 0.6
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
        case .escape:
            app.typeKey(.escape, modifierFlags: [])
        }
    }

    func requireClosed(_ app: XCUIApplication, _ after: String) {
        XCTAssertTrue(
            app.navigationBars[Copy.title].waitForNonExistence(timeout: 10), "\(after) did not close the page."
        )
        XCTAssertFalse(app.staticTexts[Copy.discardTitle].exists, "\(after) asked a question.")
    }

    func requireQuestion(in app: XCUIApplication, _ after: String) {
        let title = app.staticTexts[Copy.discardTitle].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10), "No question \(after).")
        RunLoop.current.run(until: Date.now.addingTimeInterval(1))
        let named = NSPredicate(format: "label == %@", Copy.discardTitle)
        XCTAssertEqual(app.staticTexts.matching(named).count, 1, "Not exactly one question \(after).")
        let actions = app.buttons.matching(NSPredicate(format: "label == %@", Copy.discard))
        XCTAssertEqual(actions.count, 1, "Not exactly one Discard Feedback \(after).")
        XCTAssertTrue(app.navigationBars[Copy.title].exists, "The page left before the answer \(after).")
    }

    func keepEditing(in app: XCUIApplication) {
        let keep = app.buttons[Copy.keepEditing].firstMatch
        if keep.exists && keep.isHittable {
            keep.tap()
        } else {
            tapOutsideTheQuestion(in: app)
        }
    }

    func tapOutsideTheQuestion(in app: XCUIApplication) {
        let title = app.staticTexts[Copy.discardTitle].firstMatch.frame
        let action = app.buttons[Copy.discard].firstMatch.frame
        let question = title.union(action)
        let page = app.descendants(matching: .any)[AccessibilityIdentifiers.feedbackForm].frame
        let height = question.midY < page.midY ? 0.8 : 0.2
        app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: page.midX, dy: page.minY + page.height * height))
            .tap()
    }

    func requireKept(in app: XCUIApplication, _ after: String) {
        XCTAssertTrue(
            app.staticTexts[Copy.discardTitle].waitForNonExistence(timeout: 10), "The question stayed: \(after)."
        )
        let topic = app.buttons[Self.topic]
        XCTAssertTrue(topic.waitForExistence(timeout: 5), "The page closed: \(after).")
        XCTAssertTrue(topic.isSelected, "The chosen topic is gone: \(after).")
    }

    func keepScreenshot(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
