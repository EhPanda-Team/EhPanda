@testable import AppFeature
import SwiftUI
import Synchronization
import UIKit
import VisualSnapshotSupport
import XCTest

/// The first-launch read floor and the Front Page search focus step (fixed after run 42533872440).
final class BrowsingStepTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UITestAutomation.prepareIfNeeded()
    }

    func testFirstLaunchPicturesSettleOnMoreReadsThanOtherPages() throws {
        let ids = [
            "agewall-unticked", "agewall-ticked", "analytics-choice-none", "analytics-choice-minimal",
            "analytics-choice-basic", "analytics-choice-full"
        ]
        XCTAssertGreaterThan(ScenarioCatalog.firstLaunchMinimumReads, HostedWindowCapture.minimumReads)
        for id in ids {
            let factory = try XCTUnwrap(ScenarioCatalog.factories[id], id)
            XCTAssertEqual(factory.minimumReads, ScenarioCatalog.firstLaunchMinimumReads, id)
        }
        let others = ScenarioCatalog.factories.filter({ !ids.contains($0.key) })
        XCTAssertFalse(others.isEmpty)
        for (id, factory) in others {
            XCTAssertEqual(factory.minimumReads, HostedWindowCapture.minimumReads, id)
        }
    }

    @MainActor
    func testRestingAtTopKeepsTheReadFloor() {
        let factory = ScenarioFactory(make: { AnyView(EmptyView()) }, minimumReads: 7).restingAtTop()
        XCTAssertEqual(factory.minimumReads, 7)
    }

    /// The step outlasts a window that is still moving after one ``BrowsingScenarios/waitForRest(_:within:)``: it
    /// used to fail the attempt there, as it did in 3 of 5 compare invocations of run 42533872440.
    ///
    /// What this proves is the step's loop and the window's motion read, so it needs neither the keyboard nor a
    /// runner's speed. The field takes its focus without the keyboard (``SearchPage/Field``): on the hosted
    /// FeatureTests runs, which put the app beside every other target's processes on a few cores, the step with a
    /// real field ran to its deadline in three runs (42996343921, 43002788032, 43016480727: 41 to 45 s against 30 s,
    /// the keyboard's session restarting in their logs). The real keyboard's focus is the snapshot matrix's, whose
    /// front-page-search scenario goes through this same step.
    ///
    /// The window's motion ends when the test ends it, not when an animation's own clock runs out. With a 12 s
    /// animation the step still read the window as moving at its deadline, 52 s in (`StillMoving`,
    /// `animation:UIView:fade`), on the hosted runner in run 43157759498, while it passed in 13 s in every local run
    /// (iOS 27.0 and 27.2, up to 24 busy processes). What the host's render clock says of a finished animation is
    /// not the step's to depend on, and is not what this proves. The rest wait is shortened to match, so the motion
    /// outlasts it twice over.
    @MainActor
    func testFocusOutlastsAWindowThatMovesLongerThanOneRestWait() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let restWait: Duration = .seconds(1)
        let page = SearchPage(moves: true)
        let hosted = HostedWindowCapture.host(page, in: window, style: .light)
        defer { hosted.dispose() }
        let field = try await page.field()
        XCTAssertNotNil(HostedWindowCapture.motion(in: window))
        let clock = ContinuousClock()
        let start = clock.now
        let stop = Task { @MainActor in
            do {
                try await clock.sleep(for: restWait * 2.5)
                page.stopMoving()
            } catch {
                // Cancelled with the test: the window is disposed of, and there is nothing left to stop.
            }
        }
        defer { stop.cancel() }
        try await BrowsingScenarios.focusSearchField(
            window, deadline: .seconds(30), restWait: restWait
        )
        await stop.value
        XCTAssertGreaterThan(start.duration(to: clock.now), restWait * 2)
        XCTAssertTrue(field.isFirstResponder)
        XCTAssertNil(HostedWindowCapture.motion(in: window))
        field.resignFirstResponder()
    }

    @MainActor
    func testFocusFailsTheStepAtItsDeadline() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let page = SearchPage(moves: false, refusesFocus: true)
        let hosted = HostedWindowCapture.host(page, in: window, style: .light)
        defer { hosted.dispose() }
        _ = try await page.field()
        let clock = ContinuousClock()
        let start = clock.now
        do {
            try await BrowsingScenarios.focusSearchField(window, deadline: .seconds(3))
            XCTFail("A field that never takes the focus was focused")
        } catch let failure as BrowsingScenarios.StepFailure {
            XCTAssertTrue(failure.reason.hasPrefix("search-focus-not-held waited="), failure.reason)
            XCTAssertLessThan(start.duration(to: clock.now), .seconds(15))
        }
    }

    @MainActor
    func testTheFocusDeadlineIsLongerThanTheOneRun42533872440Overran() {
        XCTAssertGreaterThanOrEqual(BrowsingScenarios.focusDeadline, .seconds(30))
    }

    /// A focused field's caret, once its blink is stopped and the page frozen as the caret steps freeze it, reads the
    /// same over two blink periods: a caret held by the stopped layer clock alone kept turning on and off.
    ///
    /// The blink is stopped once the system has finished focusing the field (``focusedCaret(in:keyboard:since:)``),
    /// not as soon as a cursor view is in the window, as it was until hosted run 47719804586 (iOS 27.0) failed the
    /// case: reads 2 to 6 differed from the first in the caret's 5 by 25 points, and the case ran for 108 s. On
    /// iOS 27.2 the cursor view is added hidden and shown a moment later, and the keyboard's update for the focused
    /// selection sets the caret blinking again when it completes. That update waits on the keyboard's own process:
    /// with that process held, it completed 5.2 s after the keyboard announced itself shown, and turned a blink
    /// stopped before it back on. The case ends by checking that the blink is still stopped.
    @MainActor
    func testAStoppedCaretReadsTheSameOverTwoBlinks() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let page = SearchPage(moves: false, realField: true)
        let hosted = HostedWindowCapture.host(page, in: window, style: .light)
        defer { hosted.dispose() }
        let field = try await page.field()
        let keyboard = KeyboardTasks()
        defer { keyboard.stop() }
        XCTAssertTrue(field.becomeFirstResponder())
        defer { field.resignFirstResponder() }
        let caret = try await Self.focusedCaret(in: window, keyboard: keyboard, since: keyboard.emptied)
        BrowsingScenarios.stopCaretBlink(in: window)
        XCTAssertFalse(caret.isBlinking)
        try await BrowsingScenarios.freezeIndicators(window)
        let clock = ContinuousClock()
        let first = try XCTUnwrap(HostedWindowCapture.comparedBytes(HostedWindowCapture.capture(window)))
        for read in 1...6 {
            try await clock.sleep(for: .milliseconds(400))
            let bytes = try XCTUnwrap(HostedWindowCapture.comparedBytes(HostedWindowCapture.capture(window)))
            guard bytes != first else { continue }
            // Where the read differs, not the reads themselves: two pictures in a message are 15 MB of numbers.
            let region = HostedWindowCapture.changedRegion(first, bytes, width: Int(window.bounds.width))
            XCTFail("Read \(read) differs from the first in \(region ?? "its size")")
        }
        XCTAssertFalse(caret.isBlinking, "The system set the stopped caret blinking again")
    }

    /// The keyboard counts as up while the frame UIKit last announced for it covers the bottom of the screen, and
    /// not once it is announced below the screen, as it is when it goes down.
    @MainActor
    func testTheKeyboardIsUpWhileItsAnnouncedFrameCoversTheScreen() throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let screen = window.screen.bounds
        KeyboardWatch.start()
        let raised = CGRect(x: 0, y: screen.maxY - 300, width: screen.width, height: 300)
        let lowered = CGRect(x: 0, y: screen.maxY, width: screen.width, height: 300)
        defer { Self.announceKeyboard(lowered) }
        Self.announceKeyboard(raised)
        XCTAssertTrue(GalleryScenarios.keyboardIsUp(over: window))
        Self.announceKeyboard(lowered)
        XCTAssertFalse(GalleryScenarios.keyboardIsUp(over: window))
    }

    /// A keyboard step's failure says why the keyboard was not held up: the field lost the focus, no frame was
    /// announced since the step began, the last one is below the screen, or the keyboard is up but was not yet held
    /// (run 43575259346 said only `no-keyboard`).
    @MainActor
    func testAKeyboardStepsFailureSaysWhatTheKeyboardLastDid() throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let screen = window.screen.bounds
        KeyboardWatch.start()
        let raised = CGRect(x: 0, y: screen.maxY - 300, width: screen.width, height: 300)
        let lowered = CGRect(x: 0, y: screen.maxY, width: screen.width, height: 300)
        defer { Self.announceKeyboard(lowered) }
        let start = KeyboardWatch.announcements
        XCTAssertEqual(
            GalleryScenarios.keyboardState(over: window, focused: false, since: start), "field-unfocused announced=0"
        )
        XCTAssertEqual(
            GalleryScenarios.keyboardState(over: window, focused: true, since: start), "never-announced announced=0"
        )
        Self.announceKeyboard(raised)
        XCTAssertEqual(
            GalleryScenarios.keyboardState(over: window, focused: true, since: start), "announced-up announced=1"
        )
        Self.announceKeyboard(lowered)
        XCTAssertEqual(
            GalleryScenarios.keyboardState(over: window, focused: true, since: start), "announced-hidden announced=2"
        )
    }

    /// A step's failure says how long its attempt waited, how long the main run loop turned meanwhile, how many times
    /// it looked, the longest stall it waited through and how long the process had run.
    func testAStepsFailureSaysHowLongItWaited() throws {
        let failure = BrowsingScenarios.StepFailure(
            reason: "no-keyboard:never-announced", waited: .milliseconds(50_260), turned: .milliseconds(30_040),
            polls: 24, stall: " stall=40.1s/frozen"
        )
        XCTAssertTrue(
            failure.reason.hasPrefix(
                "no-keyboard:never-announced waited=50.3s turned=30.0s polls=24 stall=40.1s/frozen process="
            ),
            failure.reason
        )
        let process = try XCTUnwrap(BrowsingScenarios.processSeconds)
        XCTAssertGreaterThan(process, 0)
        XCTAssertLessThan(process, 24 * 3600)
    }

    /// The suggestions step waits for a row by a text no recent search and no typed word holds, and that the
    /// first row, the one row on screen at accessibility5 in iPhone landscape, draws.
    @MainActor
    func testTheSuggestionsStepWaitsForTheFirstRowsOwnText() throws {
        guard case .label(let text) = LibraryScenarios.firstSuggestion else {
            return XCTFail("The suggestions step names its row by part of its label")
        }
        let first = try XCTUnwrap(LibraryFixtures.tagTranslations.first)
        XCTAssertEqual(text, "\(first.namespace):\(first.key)")
        XCTAssertFalse(LibraryFixtures.historyKeywords.contains(where: { $0.contains(text) }))
        XCTAssertFalse(LibraryFixtures.typedTag.contains(text))
    }

    @MainActor
    private static func announceKeyboard(_ frame: CGRect) {
        NotificationCenter.default.post(
            name: UIResponder.keyboardDidChangeFrameNotification, object: nil,
            userInfo: [UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame)]
        )
    }

    @MainActor
    private static func views(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap(views(in:))
    }

    /// The focused field's caret once the system has finished focusing the field: the caret is drawn, and the
    /// keyboard has reported its tasks done since the focus (`since`, ``KeyboardTasks/emptied`` when
    /// `becomeFirstResponder()` returned). A step that has not got there by ``BrowsingScenarios/focusDeadline`` fails
    /// with what was missing.
    ///
    /// The keyboard announced up (``KeyboardWatch``) is not that condition: with the keyboard's process held, the
    /// keyboard was announced up 5.2 s before its update for the selection completed.
    @MainActor
    private static func focusedCaret(
        in window: UIWindow, keyboard: KeyboardTasks, since focus: Int
    ) async throws -> any UIView & UITextCursorView {
        var budget = StepBudget(BrowsingScenarios.focusDeadline)
        while true {
            budget.look()
            let carets = views(in: window).compactMap({ $0 as? any UIView & UITextCursorView })
            let drawn = carets.first(where: { !$0.isHidden && $0.alpha > 0 && !$0.bounds.isEmpty })
            let done = keyboard.emptied > focus
            if let drawn, done { return drawn }
            guard !budget.isSpent else {
                let caret = drawn != nil ? "drawn" : carets.isEmpty ? "none" : "hidden"
                throw budget.failure("caret-not-focused caret=\(caret) keyboard-done=\(done)")
            }
            try await ContinuousClock().sleep(for: .milliseconds(100))
        }
    }
}

/// Counts UIKit's reports that its keyboard has run every task it had queued (`UIKeyboardTaskQueueIsEmptyNotification`,
/// UIKit's name for them, posted on the main thread).
///
/// A field's focus queues the keyboard's update for the focused selection before `becomeFirstResponder()` returns,
/// and the queue runs its tasks in turn, so the first report after the focus comes once that update has completed;
/// completing it sets the caret blinking (`setCursorBlinks:` from `completeUpdateForChangedSelection:`). The update
/// waits on the keyboard's own process: with that process held, the queue reported nothing until the update
/// completed, 5.2 s after the keyboard announced itself shown.
@MainActor
private final class KeyboardTasks {
    private static let emptiedName = Notification.Name("UIKeyboardTaskQueueIsEmptyNotification")

    /// The count is written on the thread that posts, as the report is posted, so a report posted inside
    /// `becomeFirstResponder()` is counted before it returns.
    private final class Count: Sendable {
        let value = Mutex(0)
    }

    private let count = Count()
    private var observer: (any NSObjectProtocol)?

    /// How many reports UIKit has posted since this was made.
    var emptied: Int {
        count.value.withLock({ $0 })
    }

    init() {
        let count = count
        observer = NotificationCenter.default.addObserver(forName: Self.emptiedName, object: nil, queue: nil) { _ in
            count.value.withLock({ $0 += 1 })
        }
    }

    func stop() {
        if let observer {
            NotificationCenter.default.removeObserver(observer)
        }
        observer = nil
    }
}

/// A search field, and a layer that moves until ``stopMoving()``.
private struct SearchPage: UIViewRepresentable {
    let moves: Bool
    var refusesFocus = false
    /// A plain field that takes the focus as any field does, with its caret. It has no clear button: the caret is
    /// what its case reads. In the three runs that failed the case (hosted 43681051816 and 43689174320, and one
    /// local) the reads differed in the button's 20 points alone, drawn after the first read, and the caret was the
    /// same in all of them. Each of those runs took 95 s or more where the case takes 4; why the button is late
    /// then is not known.
    var realField = false
    let box = Box()

    final class Box {
        var field: UISearchTextField?
        var mover: UIView?
    }

    /// A search field that holds its focus itself: it never reaches the keyboard, so how fast the host serves the
    /// keyboard's session cannot decide the step's outcome. One that `refuses` never takes the focus.
    final class Field: UISearchTextField {
        var refuses = false
        private var holdsFocus = false
        override var canBecomeFirstResponder: Bool { !refuses && super.canBecomeFirstResponder }
        override var isFirstResponder: Bool { holdsFocus }

        override func becomeFirstResponder() -> Bool {
            holdsFocus = canBecomeFirstResponder
            return holdsFocus
        }

        override func resignFirstResponder() -> Bool {
            holdsFocus = false
            return true
        }
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .systemBackground
        let frame = CGRect(x: 20, y: 120, width: 280, height: 36)
        let field = realField ? UISearchTextField(frame: frame) : Field(frame: frame)
        if realField { field.clearButtonMode = .never }
        (field as? Field)?.refuses = refusesFocus
        field.text = "keyword"
        view.addSubview(field)
        box.field = field
        if moves {
            let mover = UIView(frame: CGRect(x: 20, y: 200, width: 40, height: 40))
            mover.backgroundColor = .systemOrange
            view.addSubview(mover)
            // Long enough to still be moving whenever the test ends it, and short of the length that reads as
            // repeating for ever (``HostedWindowCapture/repeatsForever(_:)``).
            let animation = CABasicAnimation(keyPath: "opacity")
            animation.fromValue = 1
            animation.toValue = 0.5
            animation.duration = 600
            animation.beginTime = mover.layer.convertTime(CACurrentMediaTime(), from: nil)
            mover.layer.add(animation, forKey: "fade")
            box.mover = mover
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    /// Ends the motion at once: the animation is taken off its layer.
    @MainActor
    func stopMoving() {
        box.mover?.layer.removeAnimation(forKey: "fade")
    }

    @MainActor
    func field() async throws -> UISearchTextField {
        for _ in 0..<50 {
            if let field = box.field, field.window != nil { return field }
            try await Task.sleep(for: .milliseconds(100))
        }
        throw AccessibilityActionDriver.Failure.notFound("search field")
    }
}
