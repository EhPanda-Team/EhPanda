import AutomationIdentifiers
import XCTest

/// Comment moderation end to end (UI-SPEC C-4 to C-8): the comments list's `…` menu and context menu, Report opening
/// the Report form (C-13, whose states `ReportFormUITests` covers), the Block alert, the collapsed and revealed rows,
/// the Detail strip's cards and the posting warning over the comment editor.
///
/// XCUITest does not read accessibility custom actions, so the cell's and the card's named moderation actions are
/// read from the rendered accessibility tree in `CommentAccessibilityActionsTests` instead.
///
/// Every launch is stubbed: the gallery and its comments come from the bundled fixtures, the Report form never loads
/// the live site, and sign-in uses the launch automation's cookie keys with placeholder values. Each case presets its
/// own block list through `EHPANDA_UITEST_BLOCKED_USERS`, so no case depends on another's storage. Blocks match the
/// poster's E-Hentai member ID, never the name (owner decision).
@MainActor
final class CommentModerationUITests: XCTestCase {
    private enum Copy {
        /// The fixture's last comment, opened by the comment link; its author has one comment in the fixture.
        static let author = "黑锋血色"
        /// The fixture's second comment, inside the Detail strip's first six cards.
        static let stripAuthor = "Roobubba"
        /// `stripAuthor`'s member ID in the fixture's contact link.
        static let stripAuthorMemberID = "990213"
        /// A name `stripAuthor` no longer goes by: a block stored under it still collapses the card, by member ID.
        static let stripAuthorStaleName = "Roobubba-old"
        static let stripCommentID = "5143504"
        static let reportOnSite = "Report on E-Hentai"
        static let close = "Close"
        static let block = "Block"
        static let blockTitle = "Block \(author)?"
        static let blockedRow = "Comment from a user you've blocked"
        static let show = "Show"
        static let hide = "Hide"
        static let unblock = "Unblock"
        static let voteUp = "Vote Up"
        static let filterTitle = "Post this comment?"
        static let edit = "Edit"
        static let postAnyway = "Post Anyway"
        static let largestTextSize = "UICTContentSizeCategoryAccessibilityXXXL"

        static func blockAuthor(_ author: String) -> String { "Block \(author)" }
        static func unblockAuthor(_ author: String) -> String { "Unblock \(author)" }
    }

    private enum Identifier {
        static let blockedRow = AccessibilityIdentifiers.blockedComment(id: UITestConstants.commentID)
        static let stripCard = AccessibilityIdentifiers.commentCard(id: Copy.stripCommentID)
        static let blockedCard = AccessibilityIdentifiers.blockedCommentCard(id: Copy.stripCommentID)
    }

    /// This case's own request log: XCTest makes one instance of the class for each test method. A constant, so
    /// that the set-up and tear-down overrides, which XCTest declares outside the main actor, never write main-actor
    /// state and may read it.
    private let requestLogURL = FileManager.default.temporaryDirectory
        .appending(path: "comment-moderation-requests-\(UUID().uuidString).log")

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: requestLogURL.path()) {
            try FileManager.default.removeItem(at: requestLogURL)
        }
    }

    // MARK: Comments list

    func testTheMenuOffersReportThenBlockAndReportOpensTheReportForm() throws {
        let app = try openComments(blockedUsers: [], signedIn: true)
        let cell = requireCell(in: app)

        openMenu(of: cell, in: app)
        let report = app.buttons[Copy.reportOnSite].firstMatch
        let block = app.buttons[Copy.blockAuthor(Copy.author)].firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 10), "The menu holds no Report.")
        XCTAssertTrue(block.exists, "The menu holds no Block.")
        XCTAssertLessThan(report.frame.minY, block.frame.minY, "Report does not come before Block.")
        keepScreenshot("comments-menu-open", app: app)

        // Report opens the form directly (18.1 D-01): no confirmation comes first.
        report.tapWhenHittable("Report")
        app.requireElement(AccessibilityIdentifiers.reportForm)
        XCTAssertTrue(app.navigationBars[Copy.reportOnSite].exists, "The form is not titled \(Copy.reportOnSite).")
        XCTAssertEqual(app.alerts.count, 0, "Report raised an alert before the form.")
        keepScreenshot("comments-report-form", app: app)
        app.navigationBars[Copy.reportOnSite].buttons[Copy.close].tapWhenHittable("Close the form")
        XCTAssertTrue(
            app.descendants(matching: .any)[AccessibilityIdentifiers.reportForm].waitForNonExistence(timeout: 10),
            "The form did not close."
        )
        app.terminate()
    }

    func testBlockCollapsesTheAuthorsCommentsAndShowHideAndUnblockWork() throws {
        let app = try openComments(blockedUsers: [], signedIn: false)
        let cell = requireCell(in: app)

        openMenu(of: cell, in: app)
        app.buttons[Copy.blockAuthor(Copy.author)].firstMatch.tapWhenHittable("Block in the menu")
        let alert = app.alerts[Copy.blockTitle]
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "Block raised no confirmation.")
        keepScreenshot("comments-block-alert", app: app)
        alert.buttons[Copy.block].tapWhenHittable("Block in the alert")

        let row = app.descendants(matching: .any)[Identifier.blockedRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The comment did not collapse.")
        XCTAssertTrue(row.staticTexts[Copy.blockedRow].exists, "The collapsed row does not say what it is.")
        XCTAssertFalse(nameIsOnScreen(Copy.author, in: app), "The collapsed list still names the blocked user.")
        keepScreenshot("comments-blocked-row", app: app)

        row.buttons[Copy.show].tapWhenHittable("Show")
        XCTAssertTrue(app.staticTexts[Copy.author].waitForExistence(timeout: 10), "Show did not reveal the comment.")
        let hide = app.buttons[Copy.hide].firstMatch
        XCTAssertTrue(hide.exists, "The revealed comment has no Hide.")
        keepScreenshot("comments-revealed-row", app: app)
        hide.tapWhenHittable("Hide")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Hide did not collapse the comment again.")

        row.buttons[Copy.unblock].tapWhenHittable("Unblock")
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "Unblock did not expand the comment.")
        XCTAssertTrue(app.staticTexts[Copy.author].exists, "The unblocked comment does not name its author.")
        app.terminate()
    }

    /// A comment link opened at the largest text size lands on the linked comment, with no scrolling by the reader
    /// (18-UAT). The comment is the gallery's last, so the list ends before it can reach the top: its top edge must be
    /// in the upper part of the list, under the navigation bar, and its author in reach.
    func testACommentLinkAtTheLargestTextSizeLandsOnTheComment() throws {
        let app = try openComments(blockedUsers: [], signedIn: false, contentSizeCategory: Copy.largestTextSize)
        let list = app.collectionViews[AccessibilityIdentifiers.commentsView]
        let cell = app.descendants(matching: .any)[AccessibilityIdentifiers.commentCell(id: UITestConstants.commentID)]
        // The link's scroll starts 0.75 s after the list appears and the row fades for two seconds after that.
        Thread.sleep(forTimeInterval: 4)
        keepScreenshot("comments-link-landed-ax5", app: app)

        let navigationBar = app.navigationBars.firstMatch.frame
        XCTAssertTrue(cell.exists, "The linked comment's row was never built: the scroll stopped well short.")
        let top = cell.frame.minY
        XCTAssertTrue(
            top >= navigationBar.maxY - 1 && top < list.frame.midY,
            "The linked comment starts at \(top), outside \(navigationBar.maxY)..<\(list.frame.midY)."
        )
        XCTAssertTrue(app.staticTexts[Copy.author].isHittable, "The linked comment's author is out of reach.")
        app.terminate()
    }

    /// At the largest text size a revealed comment's header lays out as it did before the block: the date wraps
    /// under the author rather than ending in "…" (18-UAT, UI review top fix 1). Measured on the date's own text.
    func testARevealedCommentsDateWrapsAsBeforeTheBlockAtTheLargestTextSize() throws {
        let app = try openComments(blockedUsers: [], signedIn: false, contentSizeCategory: Copy.largestTextSize)
        let cell = requireCell(in: app)
        let before = try dateText(of: cell).frame

        openMenu(of: cell, in: app)
        app.buttons[Copy.blockAuthor(Copy.author)].firstMatch.tapWhenHittable("Block in the menu")
        app.alerts[Copy.blockTitle].buttons[Copy.block].tapWhenHittable("Block in the alert")
        let row = app.descendants(matching: .any)[Identifier.blockedRow]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The comment did not collapse.")
        row.buttons[Copy.show].tapWhenHittable("Show")
        let revealed = app.staticTexts
            .matching(identifier: AccessibilityIdentifiers.commentCell(id: UITestConstants.commentID))
            .matching(NSPredicate(format: "label BEGINSWITH %@", Copy.author)).firstMatch
        XCTAssertTrue(revealed.waitForExistence(timeout: 10), "Show did not reveal the comment.")
        Thread.sleep(forTimeInterval: 1)
        let after = try dateText(of: revealed).frame
        keepScreenshot("comments-revealed-row-ax5", app: app)

        XCTAssertGreaterThanOrEqual(
            after.height, before.height - 1,
            "The revealed date is \(after.size), against \(before.size) before the block: it lost a line."
        )
        app.terminate()
    }

    func testTheCellOffersReportAndBlockInItsContextMenu() throws {
        let app = try openComments(blockedUsers: [], signedIn: false)
        let cell = requireCell(in: app)

        cell.press(forDuration: 1.2)
        XCTAssertTrue(
            app.buttons[Copy.reportOnSite].firstMatch.waitForExistence(timeout: 10),
            "The context menu holds no Report."
        )
        XCTAssertTrue(app.buttons[Copy.blockAuthor(Copy.author)].firstMatch.exists, "The context menu holds no Block.")
        app.terminate()
    }

    /// Every comment's menu leads with the two votes, the user's own too, so the own comment has its `…` button.
    /// What it leaves out is the moderation: no Report and no Block.
    func testTheUsersOwnCommentOffersNoModeration() throws {
        let app = try openComments(blockedUsers: [], signedIn: true, displayName: Copy.author)
        let cell = requireCell(in: app)

        openMenu(of: cell, in: app)
        XCTAssertTrue(
            app.buttons[Copy.voteUp].firstMatch.waitForExistence(timeout: 10), "The own comment's menu did not open."
        )
        XCTAssertFalse(app.buttons[Copy.reportOnSite].firstMatch.exists, "The own comment's menu offers Report.")
        XCTAssertFalse(app.buttons[Copy.blockAuthor(Copy.author)].firstMatch.exists, "The own comment offers Block.")
        app.terminate()
    }

    // MARK: Detail strip

    func testAStripCardOffersReportAndBlockOnALongPress() throws {
        let app = try openGallery(blockedUsers: [])
        let card = try requireStripElement(Identifier.stripCard, in: app)

        card.press(forDuration: 1.2)
        let report = app.buttons[Copy.reportOnSite].firstMatch
        let block = app.buttons[Copy.blockAuthor(Copy.stripAuthor)].firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 10), "The card's context menu holds no Report.")
        XCTAssertTrue(block.exists, "The card's context menu holds no Block.")
        XCTAssertLessThan(report.frame.minY, block.frame.minY, "Report does not come before Block.")
        keepScreenshot("strip-card-menu", app: app)
        app.terminate()
    }

    func testReportOnAStripCardOpensTheReportForm() throws {
        let app = try openGallery(blockedUsers: [])
        let card = try requireStripElement(Identifier.stripCard, in: app)

        card.press(forDuration: 1.2)
        app.buttons[Copy.reportOnSite].firstMatch.tapWhenHittable("Report in the card's menu")
        app.requireElement(AccessibilityIdentifiers.reportForm)
        XCTAssertEqual(app.alerts.count, 0, "Report raised an alert before the form.")
        let details = app.textFields[AccessibilityIdentifiers.reportDetails].firstMatch
        XCTAssertTrue(details.waitForExistence(timeout: 10), "The form has no Details.")
        XCTAssertTrue(
            (details.value as? String)?.contains(Copy.stripAuthor) == true, "Details does not name the card's author."
        )
        keepScreenshot("strip-report-form", app: app)
        app.terminate()
    }

    func testABlockedAuthorsCardIsCollapsedAndShowAndUnblockWork() throws {
        // The block was stored under a name the poster has since changed; the member ID still matches.
        let app = try openGallery(blockedUsers: [
            BlockedUser(memberID: Copy.stripAuthorMemberID, name: Copy.stripAuthorStaleName)
        ])
        let card = try requireStripElement(Identifier.blockedCard, in: app)
        XCTAssertTrue(card.staticTexts[Copy.blockedRow].exists, "The collapsed card does not say what it is.")
        XCTAssertFalse(
            app.descendants(matching: .any)[Identifier.stripCard].exists, "The blocked comment's card is still shown."
        )
        XCTAssertFalse(nameIsOnScreen(Copy.stripAuthor, in: app), "The strip still names the blocked user.")
        keepScreenshot("strip-collapsed-card", app: app)

        card.buttons[Copy.show].tapWhenHittable("Show on the card")
        let revealed = app.descendants(matching: .any)[Identifier.stripCard]
        XCTAssertTrue(revealed.waitForExistence(timeout: 10), "Show did not reveal the card.")
        revealed.press(forDuration: 1.2)
        let hide = app.buttons[Copy.hide].firstMatch
        XCTAssertTrue(hide.waitForExistence(timeout: 10), "The revealed card's menu holds no Hide.")
        XCTAssertTrue(
            app.buttons[Copy.unblockAuthor(Copy.stripAuthor)].firstMatch.exists,
            "The revealed card's menu holds no Unblock."
        )
        hide.tapWhenHittable("Hide on the card")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Hide did not collapse the card again.")

        card.buttons[Copy.unblock].tapWhenHittable("Unblock on the card")
        XCTAssertTrue(card.waitForNonExistence(timeout: 10), "Unblock did not expand the card.")
        XCTAssertTrue(revealed.waitForExistence(timeout: 10), "The unblocked comment's card is not shown.")
        app.terminate()
    }

    // MARK: Posting warning

    func testAMatchingCommentWaitsForTheSecondTap() throws {
        let app = try openComments(blockedUsers: [], signedIn: true)
        let term = try firstEnglishFilterTerm()

        let editor = app.descendants(matching: .any)["comment_composer_input"].firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 10), "The inline comment composer did not appear.")
        editor.tapWhenHittable("The inline composer")
        editor.typeText(term)
        let post = postButton(in: app)
        post.tapWhenHittable("Send")

        let alert = app.alerts[Copy.filterTitle]
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "A matching comment raised no warning.")
        XCTAssertTrue(editor.exists, "The inline composer disappeared under the warning.")
        keepScreenshot("comments-posting-warning", app: app)
        alert.buttons[Copy.edit].tapWhenHittable("Edit")
        XCTAssertTrue(alert.waitForNonExistence(timeout: 10), "Edit did not close the warning.")
        XCTAssertEqual(editor.value as? String, term, "Edit did not keep the text as typed.")
        let commentPost = "POST e-hentai.org /g/\(UITestConstants.primaryGID)/\(UITestConstants.primaryToken)/"
        let logged = try loggedRequests()
        XCTAssertFalse(logged.contains(commentPost), "The comment was sent before the decision: \(logged).")

        post.tapWhenHittable("Send again")
        XCTAssertTrue(alert.waitForExistence(timeout: 10), "The second Send raised no warning.")
        alert.buttons[Copy.postAnyway].tapWhenHittable("Post Anyway")
        XCTAssertTrue(try waitForRequest(commentPost), "Post Anyway did not send the comment.")
        XCTAssertEqual(try loggedRequests().filter({ $0 == commentPost }).count, 1, "The comment was not sent once.")
        let clearedDeadline = Date.now.addingTimeInterval(5)
        while Date.now < clearedDeadline, (editor.value as? String) == term {
            RunLoop.current.run(until: Date.now.addingTimeInterval(0.1))
        }
        XCTAssertNotEqual(editor.value as? String, term, "Post Anyway did not clear the inline composer draft.")
        app.terminate()
    }
}

// MARK: Helpers

private extension CommentModerationUITests {
    /// One entry of the preset block list: the poster's member ID and the name it was stored under.
    struct BlockedUser: Encodable {
        let memberID: String
        let name: String
    }

    func environment(blockedUsers: [BlockedUser], signedIn: Bool, displayName: String?) throws -> [String: String] {
        let users = try XCTUnwrap(String(bytes: JSONEncoder().encode(blockedUsers), encoding: .utf8))
        var environment = [
            UITestConstants.blockedUsersEnvironmentKey: users,
            UITestConstants.requestLogEnvironmentKey: requestLogURL.path()
        ]
        if signedIn {
            environment["EHPANDA_AUTOMATION_IPB_MEMBER_ID"] = "fixture-member"
            environment["EHPANDA_AUTOMATION_IPB_PASS_HASH"] = "fixture-session"
        }
        if let displayName {
            environment[UITestConstants.displayNameEnvironmentKey] = displayName
        }
        return environment
    }

    /// Opens the fixture's comment link cold, which lands on the comments list scrolled to comment 6894060.
    func openComments(
        blockedUsers: [BlockedUser], signedIn: Bool, displayName: String? = nil, contentSizeCategory: String? = nil
    ) throws -> XCUIApplication {
        let app = XCUIApplication()
        if let contentSizeCategory {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSizeCategory]
        }
        let url = try XCTUnwrap(UITestConstants.commentURL(scheme: "ehpanda"))
        try app.openCold(url, extraEnvironment: environment(
            blockedUsers: blockedUsers, signedIn: signedIn, displayName: displayName
        ))
        app.requireForeground()
        app.requireElement(AccessibilityIdentifiers.commentsView, matching: .collectionView)
        return app
    }

    func openGallery(blockedUsers: [BlockedUser]) throws -> XCUIApplication {
        let app = XCUIApplication()
        let url = try XCTUnwrap(UITestConstants.galleryURL(scheme: "ehpanda"))
        try app.openCold(url, extraEnvironment: environment(
            blockedUsers: blockedUsers, signedIn: false, displayName: nil
        ))
        app.requireForeground()
        app.requireElement(AccessibilityIdentifiers.galleryView, matching: .scrollView)
        return app
    }

    func requireCell(in app: XCUIApplication) -> XCUIElement {
        let cell = app.requireElement(AccessibilityIdentifiers.commentCell(id: UITestConstants.commentID))
        // The linked row fades to 25 % and back over two seconds; let it finish before reading or touching it.
        XCTAssertTrue(
            cell.waitUntilHittable(timeout: XCUIElement.hittableTimeout), "The linked comment is out of reach."
        )
        Thread.sleep(forTimeInterval: 2.5)
        return cell
    }

    /// Scrolls the Detail screen down to the comment strip, then the strip along, until the whole of `identifier` is
    /// in the Detail screen's visible area: a card that sticks out past its edge has its center, where a tap lands,
    /// out of reach. The area is the Detail scroll view's frame, since on the iPad the screen is a sheet smaller than
    /// the window.
    func requireStripElement(_ identifier: String, in app: XCUIApplication) throws -> XCUIElement {
        let element = app.descendants(matching: .any)[identifier]
        let detail = app.scrollViews[AccessibilityIdentifiers.galleryView].firstMatch
        XCTAssertTrue(detail.waitForExistence(timeout: 10), "The Detail screen is not shown.")
        let visible = detail.frame
        let window = app.windows.firstMatch
        var swipes = 0
        while !(element.exists && element.frame.maxY < visible.maxY - 24), swipes < 10 {
            detail.swipeUp()
            swipes += 1
        }
        // A drag can carry the strip past the card, so a card that ends up sticking out of the leading edge is dragged
        // back the other way.
        var drags = 0
        while element.exists, drags < 6 {
            let frame = element.frame
            let distance: CGFloat
            if frame.maxX > visible.maxX - 8 {
                distance = -min(frame.maxX - visible.maxX + 24, visible.width / 2)
            } else if frame.minX < visible.minX + 8 {
                distance = min(visible.minX - frame.minX + 24, visible.width / 2)
            } else {
                break
            }
            let startX = distance < 0 ? 0.75 : 0.25
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(
                dx: visible.minX + visible.width * startX - window.frame.minX, dy: frame.midY - window.frame.minY
            ))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: distance, dy: 0)),
                withVelocity: .slow, thenHoldForDuration: 0.3
            )
            drags += 1
        }
        XCTAssertTrue(element.waitUntilHittable(timeout: XCUIElement.hittableTimeout), "\(identifier) is out of reach.")
        XCTAssertTrue(visible.contains(element.frame), "\(identifier) is not wholly in view: \(element.frame).")
        return element
    }

    /// The comment's date: one of the texts XCUITest lists under the comment's combined element, the one written as a
    /// short numeric date.
    func dateText(of comment: XCUIElement) throws -> XCUIElement {
        let date = comment.staticTexts.matching(NSPredicate(format: "label MATCHES %@", #"\d{1,2}/\d{1,2}/\d{2}, .*"#))
            .firstMatch
        XCTAssertTrue(date.waitForExistence(timeout: 10), "The comment shows no date.")
        return date
    }

    /// The cell's `…` button. VoiceOver does not reach it (its items are the cell's named actions), but XCUITest lists
    /// the children of the cell's combined element, the button's `ellipsis` glyph among them.
    func menuButton(of cell: XCUIElement) -> XCUIElement {
        cell.images["ellipsis"].firstMatch
    }

    /// Taps the `…` button where it sits. Inside the cell's combined element it never reads as hittable, since a hit
    /// test at its center finds the cell, so it is tapped by coordinate once it exists.
    func openMenu(of cell: XCUIElement, in app: XCUIApplication) {
        let button = menuButton(of: cell)
        XCTAssertTrue(button.waitForExistence(timeout: 10), "The comment has no … button.")
        button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// The inline composer's Send button.
    func postButton(in app: XCUIApplication) -> XCUIElement {
        app.buttons["comment_composer_send"].firstMatch
    }

    /// Whether any text on screen holds `name`, which a collapsed comment must never show.
    func nameIsOnScreen(_ name: String, in app: XCUIApplication) -> Bool {
        let holdsName = NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", name, name)
        return app.descendants(matching: .any).matching(holdsName).firstMatch.exists
    }

    /// The bundled list's first English term, read from the package source at test time: no term is copied here.
    func firstEnglishFilterTerm() throws -> String {
        let url = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "AppPackage/Sources/GalleryFeature/Resources/CommentFilterTerms.json")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let groups = try XCTUnwrap((object as? [String: Any])?["groups"] as? [String: [String]])
        return try XCTUnwrap(groups["en"]?.first, "The bundled list has no English term.")
    }

    func loggedRequests() throws -> [String] {
        guard FileManager.default.fileExists(atPath: requestLogURL.path()) else { return [] }
        return try String(contentsOf: requestLogURL, encoding: .utf8).split(separator: "\n").map(String.init)
    }

    func waitForRequest(_ line: String, timeout: TimeInterval = 10) throws -> Bool {
        let deadline = Date.now.addingTimeInterval(timeout)
        while Date.now < deadline {
            if try loggedRequests().contains(line) {
                return true
            }
            RunLoop.current.run(until: Date.now.addingTimeInterval(0.25))
        }
        return false
    }

    func keepScreenshot(_ name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
