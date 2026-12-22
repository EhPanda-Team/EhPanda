import AutomationIdentifiers
import UIKit
import XCTest

@MainActor
final class FeedbackUITests: XCTestCase {
    private enum Copy {
        static let about = "About"
        static let aboutTitle = "EhPanda"
        static let website = "Website"
        static let aboutFooter = "Feedback is anonymous, so the developers can’t reply. For a response"
        static let title = "Feedback"
        static let close = "Close"
        static let sending = "Sending feedback"
        static let detailsTitle = "Include Device Details?"
        static let withDetails = "Send with Details"
        static let wordsOnly = "Send Without Details"
        static let discardTitle = "Discard Feedback?"
        static let discard = "Discard Feedback"
        static let failedTitle = "Couldn’t Send Feedback"
        static let offline = "You appear to be offline."
        static let refused = "Your feedback wasn’t delivered."
        static let sent = "Feedback sent. Thank you."
        static let anonymity = "Feedback is anonymous, so the developers can’t reply."
    }

    private static let topics = ["crash", "actionFailed", "connection", "wrongInfo", "idea", "other"]
    private static let longNote = (1...30).map({ "Line \($0)" }).joined(separator: "\n")
    private static let maximumSwipes = 16
    private static let outsideDistance: CGFloat = 80

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAboutHasNoFeedbackRowWithoutTheLaunchKey() throws {
        let app = try launchAtAbout(answers: nil)
        let website = NSPredicate(format: "label BEGINSWITH %@", Copy.website)
        XCTAssertTrue(
            app.descendants(matching: .any).matching(website).firstMatch.waitForExistence(timeout: 10),
            "About did not list its links."
        )
        XCTAssertFalse(
            app.buttons[AccessibilityIdentifiers.aboutFeedbackRow].waitForExistence(timeout: 3),
            "About offers Send Feedback without the launch key."
        )
        let footer = NSPredicate(format: "label BEGINSWITH %@", Copy.aboutFooter)
        XCTAssertFalse(app.staticTexts.matching(footer).firstMatch.exists, "The feedback footer is there.")
        keepScreenshot("feedback-about-without-row", app: app)
        app.terminate()
    }

    func testAnOfflineSendKeepsEverythingAndSendsAgainWithoutAsking() throws {
        let app = try launchAtAbout(answers: "offline,sent")
        openFeedback(in: app)
        choose("connection", in: app)
        let typed = type("The page stays blank", in: app)

        sendWithoutDetails(in: app)
        requireFailure(Copy.offline, in: app)
        requireKept(topic: "connection", note: typed, in: app)
        keepScreenshot("feedback-offline", app: app)

        send(in: app).tapWhenHittable("Send again")
        requireSent(in: app)
        openFeedback(in: app)
        requireEmpty(in: app)
        app.terminate()
    }

    func testAChangeAfterARefusalAsksAboutTheDetailsAgain() throws {
        let app = try launchAtAbout(answers: "refused")
        openFeedback(in: app)
        choose("crash", in: app)

        sendWithoutDetails(in: app)
        requireFailure(Copy.refused, in: app)
        keepScreenshot("feedback-refused", app: app)

        choose("idea", in: app)
        send(in: app).tapWhenHittable("Send after a change")
        requireDetailsDialog(in: app)
        app.terminate()
    }

    func testATapOutsideTheDetailsDialogLeavesTheFormAsItWas() throws {
        let app = try launchAtAbout(answers: "sent")
        openFeedback(in: app)
        choose("wrongInfo", in: app)
        let typed = type("The title is wrong", in: app)

        send(in: app).tapWhenHittable("Send")
        requireDetailsDialog(in: app)
        keepScreenshot("feedback-details", app: app)
        tapOutsideTheDialog(titled: Copy.detailsTitle, action: Copy.wordsOnly, in: app)

        XCTAssertTrue(
            app.buttons[Copy.wordsOnly].firstMatch.waitForNonExistence(timeout: 10), "The details dialog stayed."
        )
        pause(for: 2)
        XCTAssertFalse(toast(in: app).exists, "A tap outside the dialog sent the report.")
        requireKept(topic: "wrongInfo", note: typed, in: app)
        app.terminate()
    }

    func testATypedNoteIsNotLostWithoutAQuestion() throws {
        let app = try launchAtAbout(answers: "sent")
        openFeedback(in: app)
        let typed = type("Please keep these words", in: app)

        close(in: app).tapWhenHittable("Close")
        requireDiscardQuestion(in: app)
        tapOutsideTheDialog(titled: Copy.discardTitle, action: Copy.discard, in: app)
        XCTAssertTrue(app.staticTexts[Copy.discardTitle].waitForNonExistence(timeout: 10), "The question stayed.")
        XCTAssertEqual(note(in: app).value as? String, typed, "The note changed after Close.")

        swipeDown(in: app)
        requireDiscardQuestion(in: app)
        keepScreenshot("feedback-discard-note", app: app)
        app.buttons[Copy.discard].firstMatch.tapWhenHittable("Discard Feedback")
        requireClosed(in: app)
        openFeedback(in: app)
        requireEmpty(in: app)
        app.terminate()
    }

    func testNothingCanBeChangedOrClosedWhileSending() throws {
        let app = try launchAtAbout(answers: "hold")
        openFeedback(in: app)
        choose("connection", in: app)

        sendWithoutDetails(in: app)
        let button = send(in: app)
        XCTAssertTrue(Polling.wait(timeout: 10) { button.label == Copy.sending }, "Send never read as sending.")
        XCTAssertFalse(button.isEnabled, "Send can be tapped while sending.")
        XCTAssertFalse(topic("connection", in: app).isEnabled, "A chosen topic can be changed while sending.")
        XCTAssertFalse(topic("idea", in: app).isEnabled, "Another topic can be chosen while sending.")
        XCTAssertFalse(note(in: app).isEnabled, "The note can be changed while sending.")
        XCTAssertFalse(close(in: app).isEnabled, "Close can be tapped while sending.")
        keepScreenshot("feedback-sending", app: app)

        swipeDown(in: app)
        pause(for: 2)
        XCTAssertTrue(app.navigationBars[Copy.title].exists, "A swipe closed the page while sending.")
        XCTAssertFalse(app.staticTexts[Copy.discardTitle].exists, "A swipe asked a question while sending.")
        app.terminate()
    }

    func testSendClosesTheKeyboardBeforeAskingAboutTheDetails() throws {
        let app = try launchAtAbout(answers: "sent")
        openFeedback(in: app)
        choose("idea", in: app)
        type("A short note", in: app)
        let keyboard = app.keyboards.firstMatch
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertTrue(keyboard.waitForExistence(timeout: 10), "There is no keyboard for Send to close.")
            XCTAssertLessThanOrEqual(
                send(in: app).frame.maxY, keyboard.frame.minY + 1, "Send is not above the keyboard."
            )
        }

        send(in: app).tapWhenHittable("Send")
        requireDetailsDialog(in: app)
        XCTAssertTrue(keyboard.waitForNonExistence(timeout: 5), "The keyboard is up beside the details dialog.")
        let field = note(in: app)
        XCTAssertTrue(
            Polling.wait(timeout: 5) { !hasKeyboardFocus(field) }, "The note kept the keyboard focus."
        )
        app.terminate()
    }

    func testTheCaretAndTheFailureMessageStayInViewOfALongNote() throws {
        let app = try launchAtAbout(answers: "offline")
        openFeedback(in: app)
        type(Self.longNote, in: app)
        let field = note(in: app)
        let button = send(in: app)
        XCTAssertTrue(
            Polling.wait(timeout: 10) { field.frame.maxY <= button.frame.minY + 1 },
            "The caret's line is not above Send: note \(field.frame), Send \(button.frame)."
        )
        keepScreenshot("feedback-long-note", app: app)

        sendWithoutDetails(in: app)
        let message = requireFailure(Copy.offline, in: app)
        XCTAssertTrue(
            Polling.wait(timeout: 10) { isInView(message, in: app) },
            "The failure message is out of view: \(message.frame), Send \(button.frame)."
        )
        keepScreenshot("feedback-long-note-failure", app: app)
        app.terminate()
    }

    func testColdLaunchAtLarge() throws {
        try checkColdLaunch(at: .large)
    }

    func testColdLaunchAtAX1() throws {
        try checkColdLaunch(at: .accessibility1)
    }

    func testColdLaunchAtAX3() throws {
        try checkColdLaunch(at: .accessibility3)
    }

    func testColdLaunchAtAX5() throws {
        try checkColdLaunch(at: .accessibility5)
    }

    func testThePadSheetSendsWithCommandReturnAndAsksOnASwipe() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("The sheet over Settings and Command-Return are the iPad's.")
        }
        let app = try launchAtAbout(answers: "offline,sent")
        openFeedback(in: app)
        let window = app.windows.firstMatch.frame
        let sheet = SurfaceInventory.visibleBounds(in: try app.snapshot())
        XCTAssertLessThan(sheet.width, window.width - 100, "The page fills the screen: \(sheet) in \(window).")

        app.typeKey("\n", modifierFlags: .command)
        pause(for: 2)
        XCTAssertFalse(app.buttons[Copy.wordsOnly].exists, "Command-Return asked with nothing to send.")

        choose("connection", in: app)
        let typed = type("The page stays blank", in: app)
        app.typeKey("\n", modifierFlags: .command)
        requireDetailsDialog(in: app)
        app.buttons[Copy.wordsOnly].firstMatch.tapWhenHittable("Send Without Details")
        requireFailure(Copy.offline, in: app)
        requireKept(topic: "connection", note: typed, in: app)
        keepScreenshot("feedback-ipad-offline", app: app)

        app.typeKey("\n", modifierFlags: .command)
        requireSent(in: app)

        openFeedback(in: app)
        requireEmpty(in: app)
        choose("idea", in: app)
        swipeDown(in: app)
        requireDiscardQuestion(in: app)
        tapOutsideTheDialog(titled: Copy.discardTitle, action: Copy.discard, in: app)
        XCTAssertTrue(app.staticTexts[Copy.discardTitle].waitForNonExistence(timeout: 10), "The question stayed.")
        XCTAssertTrue(topic("idea", in: app).isSelected, "The swipe lost the chosen topic.")
        app.terminate()
    }

    func testThePadAnonymityLineCanBeReached() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("The anonymity line below the sheet's visible part is the iPad's.")
        }
        let app = try launchAtAbout(answers: "sent")
        openFeedback(in: app)
        choose("connection", in: app)
        choose("idea", in: app)

        let line = app.staticTexts[Copy.anonymity].firstMatch
        var swipes = 0
        while !isInView(line, in: app), swipes < Self.maximumSwipes {
            app.swipeUp(velocity: .slow)
            swipes += 1
        }
        keepScreenshot("feedback-ipad-anonymity", app: app)
        XCTAssertTrue(isInView(line, in: app), "The anonymity line is not whole above Send.")
        app.terminate()
    }
}

private extension FeedbackUITests {
    func checkColdLaunch(at size: LiveTextSize.Size) throws {
        let app = try launchAtAbout(answers: "sent", size: size)
        openFeedback(in: app)
        XCTAssertTrue(
            app.navigationBars[Copy.title].staticTexts[Copy.title].waitForExistence(timeout: 10),
            "The page has no title at \(size.name)."
        )
        keepScreenshot("feedback-cold-\(size.name)", app: app)
        for name in Self.topics {
            let row = topic(name, in: app)
            reveal(row, in: app)
            XCTAssertTrue(row.exists && row.isHittable, "The topic \(name) is out of reach at \(size.name).")
        }
        choose("other", in: app)

        let button = send(in: app)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(button.frame), "Send runs off at \(size.name).")
        XCTAssertTrue(button.isEnabled, "Send stays disabled at \(size.name).")
        button.tapWhenHittable("Send at \(size.name)")
        requireDetailsDialog(in: app)
        keepScreenshot("feedback-cold-details-\(size.name)", app: app)
        app.terminate()
    }

    func launchAtAbout(answers: String?, size: LiveTextSize.Size = .large) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UIPreferredContentSizeCategoryName", size.category.rawValue]
        var environment = ["EHPANDA_AUTOMATION_TAB": "setting"]
        environment[UITestConstants.feedbackEnvironmentKey] = answers
        try app.launchStubbed(extraEnvironment: environment)
        app.requireForeground()
        let about = app.buttons[Copy.about].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 15), "Settings has no About row at \(size.name).")
        reveal(about, in: app)
        about.tapWhenHittable("The About row")
        XCTAssertTrue(
            app.navigationBars[Copy.aboutTitle].waitForExistence(timeout: 10), "About did not open at \(size.name)."
        )
        return app
    }

    func openFeedback(in app: XCUIApplication) {
        let row = app.buttons[AccessibilityIdentifiers.aboutFeedbackRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "About has no Send Feedback row.")
        reveal(row, in: app)
        row.tapWhenHittable("Send Feedback")
        XCTAssertTrue(app.navigationBars[Copy.title].waitForExistence(timeout: 10), "Send Feedback opened no page.")
    }

    func choose(_ name: String, in app: XCUIApplication) {
        let row = topic(name, in: app)
        reveal(row, in: app)
        row.tapWhenHittable("The topic \(name)")
        XCTAssertTrue(row.isSelected, "A tap did not choose the topic \(name).")
    }

    @discardableResult
    func type(_ text: String, in app: XCUIApplication) -> String {
        let field = note(in: app)
        reveal(field, in: app)
        field.tapWhenHittable("The note")
        XCTAssertTrue(Polling.wait(timeout: 10) { hasKeyboardFocus(field) }, "The note has no keyboard focus.")
        field.typeText(text)
        let typed = field.value as? String ?? ""
        XCTAssertFalse(typed.isEmpty || typed == field.placeholderValue, "The note did not take the text.")
        return typed
    }

    func sendWithoutDetails(in app: XCUIApplication) {
        send(in: app).tapWhenHittable("Send")
        requireDetailsDialog(in: app)
        app.buttons[Copy.wordsOnly].firstMatch.tapWhenHittable("Send Without Details")
    }

    func swipeDown(in app: XCUIApplication) {
        let bar = app.navigationBars[Copy.title]
        let start = bar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let distance = app.windows.firstMatch.frame.height * 0.6
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)))
    }

    func tapOutsideTheDialog(titled title: String, action: String, in app: XCUIApplication) {
        let dialog = app.staticTexts[title].firstMatch.frame.union(app.buttons[action].firstMatch.frame)
        let above = dialog.minY - Self.outsideDistance
        let height = above > Self.outsideDistance ? above : dialog.maxY + Self.outsideDistance
        app.windows.firstMatch
            .coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: dialog.midX, dy: height))
            .tap()
    }

    func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        var swipes = 0
        while swipes < Self.maximumSwipes {
            let window = app.windows.firstMatch.frame
            if element.exists && window.contains(element.frame) && element.isHittable {
                return
            }
            if element.exists && element.frame.midY < window.midY {
                app.swipeDown(velocity: .slow)
            } else {
                app.swipeUp(velocity: .slow)
            }
            swipes += 1
        }
    }
}

private extension FeedbackUITests {
    func topic(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons[AccessibilityIdentifiers.feedbackTopic(name)]
    }

    func note(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: AccessibilityIdentifiers.feedbackNote).firstMatch
    }

    func send(in app: XCUIApplication) -> XCUIElement {
        app.buttons[AccessibilityIdentifiers.feedbackSend]
    }

    func close(in app: XCUIApplication) -> XCUIElement {
        app.navigationBars[Copy.title].buttons[Copy.close]
    }

    func toast(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: AccessibilityIdentifiers.toastMessage).firstMatch
    }

    func hasKeyboardFocus(_ element: XCUIElement) -> Bool {
        NSPredicate(format: "hasKeyboardFocus == true").evaluate(with: element)
    }

    func isInView(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        guard element.exists else { return false }
        let bar = app.navigationBars[Copy.title].frame
        let button = send(in: app).frame
        return element.frame.minY >= bar.maxY - 1 && element.frame.maxY <= button.minY + 1
    }

    func requireDetailsDialog(in app: XCUIApplication) {
        XCTAssertTrue(
            app.buttons[Copy.wordsOnly].firstMatch.waitForExistence(timeout: 10),
            "Send did not ask about the device details."
        )
        XCTAssertTrue(app.buttons[Copy.withDetails].firstMatch.exists, "The dialog cannot send the details.")
    }

    func requireDiscardQuestion(in app: XCUIApplication) {
        XCTAssertTrue(app.buttons[Copy.discard].firstMatch.waitForExistence(timeout: 10), "No question was asked.")
        pause(for: 1)
        XCTAssertTrue(app.staticTexts[Copy.discardTitle].firstMatch.exists, "The question has no title.")
    }

    @discardableResult
    func requireFailure(_ text: String, in app: XCUIApplication) -> XCUIElement {
        let matching = NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@ AND label CONTAINS %@",
            AccessibilityIdentifiers.feedbackFailure, Copy.failedTitle, text
        )
        let message = app.descendants(matching: .any).matching(matching).firstMatch
        XCTAssertTrue(message.waitForExistence(timeout: 10), "No failure message reads: \(text)")
        return message
    }

    func requireKept(topic name: String, note typed: String, in app: XCUIApplication) {
        let row = topic(name, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The page closed.")
        XCTAssertTrue(row.isSelected, "The chosen topic \(name) is gone.")
        XCTAssertEqual(note(in: app).value as? String, typed, "The note changed.")
    }

    func requireClosed(in app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars[Copy.title].waitForNonExistence(timeout: 10), "The page did not close.")
    }

    func requireSent(in app: XCUIApplication) {
        let matching = NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@", AccessibilityIdentifiers.toastMessage, Copy.sent
        )
        XCTAssertTrue(
            app.descendants(matching: .any).matching(matching).firstMatch.waitForExistence(timeout: 10),
            "No toast says the report was sent."
        )
        requireClosed(in: app)
    }

    func requireEmpty(in app: XCUIApplication) {
        for name in Self.topics {
            let row = topic(name, in: app)
            XCTAssertFalse(row.exists && row.isSelected, "The topic \(name) is still chosen.")
        }
        let field = note(in: app)
        let value = field.value as? String ?? ""
        XCTAssertTrue(value.isEmpty || value == field.placeholderValue, "The note still holds: \(value)")
        XCTAssertFalse(
            app.descendants(matching: .any)[AccessibilityIdentifiers.feedbackFailure].exists,
            "The failure message is still there."
        )
    }

    func pause(for seconds: TimeInterval) {
        RunLoop.current.run(until: Date.now.addingTimeInterval(seconds))
    }

    func keepScreenshot(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
