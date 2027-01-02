@testable import AppFeature
import SwiftUI
import UIKit
import VisualSnapshotSupport
import XCTest

/// The browsing steps: the first-launch read floor, the stopped caret and the keyboard's reading.
final class BrowsingStepTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UITestAutomation.prepareIfNeeded()
    }

    @MainActor
    func testEveryScenarioSettlesOnAtLeastSixReads() {
        XCTAssertGreaterThanOrEqual(HostedWindowCapture.minimumReads, 6)
        XCTAssertEqual(BrowsingScenarios.firstLaunchMinimumReads, HostedWindowCapture.minimumReads)
        XCTAssertFalse(ScenarioCatalog.states.isEmpty)
        for state in ScenarioCatalog.states {
            XCTAssertGreaterThanOrEqual(state.factory.minimumReads, 6, state.id)
        }
    }

    @MainActor
    func testRestingAtTopKeepsTheReadFloor() {
        let factory = ScenarioFactory(make: { AnyView(EmptyView()) }, minimumReads: 7).restingAtTop()
        XCTAssertEqual(factory.minimumReads, 7)
    }

    @MainActor
    func testLoadingSkeletonScenariosSettleDeterministicallyAndKeepSpinnerAssertions() async throws {
        let skeletonIDs = [
            "home-loading",
            "front-page-loading",
            "popular-loading",
            "gallery-detail-loading",
            "detail-pages-previews-loading"
        ]
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let appStorage = try makeIsolatedAppStorage()
        for scenarioID in skeletonIDs {
            let state = try ScenarioCatalog.state(scenarioID)
            XCTAssertNil(state.factory.still, "\(scenarioID) uses static skeleton without freezeIndicators")
            try await state.factory.prepare?()
            let outcome = await SnapshotMatrixCase.inScenarioDependencies(state.factory, appStorage: appStorage) {
                await HostedWindowCapture.captureAndCompare(
                    make: state.factory.make,
                    window: window,
                    style: .light,
                    reference: nil,
                    mode: .candidate,
                    minimumReads: state.factory.minimumReads
                )
            }
            XCTAssertEqual(outcome.status, .recorded, "\(scenarioID) did not settle cleanly: \(outcome.reason ?? "")")
        }

        let readerLoading = try ScenarioCatalog.state("reader-loading")
        XCTAssertNotNil(readerLoading.factory.still, "reader-loading keeps UnloadedPage still assertion")
        let reportFormLoading = try ScenarioCatalog.state("report-form-loading")
        XCTAssertNotNil(reportFormLoading.factory.still, "report-form-loading keeps LoadingView still assertion")
    }

    /// A focused field's caret, once its blink is stopped and the page frozen as the caret steps freeze it, reads the
    /// same over two blink periods: a caret held by the stopped layer clock alone kept turning on and off.
    ///
    /// The blink is stopped as the caret steps stop it, once the system has finished focusing the field
    /// (``BrowsingScenarios/stopCaretBlink(in:)``), and not as soon as a cursor view is in the window, as it was until
    /// hosted run 47719804586 (iOS 27.0) failed the case: reads 2 to 6 differed from the first in the caret's 5 by 25
    /// points, and the case ran for 108 s. The case ends by checking that the system did not set the blink going
    /// again: with the keyboard's process held, a blink stopped before the keyboard's update for the focused
    /// selection completed was turned back on.
    ///
    /// The field is resigned and the page put away in teardown blocks, not in `defer`. XCTest names the error a test
    /// throws by the last error thrown before the test returns, and putting the page away frees UIKit's gesture
    /// recognizers, which throw and catch an error of their own as they go (`InvalidTransition`): a local run of the
    /// feature tests, with the keyboard's process starved past the step's allowance, failed the case with that error
    /// in place of the step's `caret-not-focused`.
    @MainActor
    func testAStoppedCaretReadsTheSameOverTwoBlinks() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let page = SearchPage()
        let hosted = HostedWindowCapture.host(page, in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        let field = try await page.field()
        // Running before the focus, as from the first matrix case on, so the step knows the focus.
        KeyboardWatch.start()
        XCTAssertTrue(field.becomeFirstResponder())
        addTeardownBlock { @MainActor in field.resignFirstResponder() }
        let carets = try await BrowsingScenarios.stopCaretBlink(in: window)
        let caret = try XCTUnwrap(carets.first, "The focused field drew no caret")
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

    @MainActor
    func testTheKeyboardsReportCountsOnceTheFocusingCallHasReturned() throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        KeyboardWatch.start()
        let field = ReportingField(frame: CGRect(x: 20, y: 120, width: 280, height: 36))
        window.addSubview(field)
        addTeardownBlock { @MainActor in
            field.resignFirstResponder()
            field.removeFromSuperview()
        }
        XCTAssertTrue(field.becomeFirstResponder())
        XCTAssertFalse(KeyboardWatch.finishedFocusing, "A report from inside the focusing call was counted")
        ReportingField.reportEmptyQueue()
        XCTAssertTrue(KeyboardWatch.finishedFocusing, "The report after the focusing call was not counted")
    }

    @MainActor
    func testAFocusedFieldIsHeldWithoutTheKeyboard() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let page = SearchPage()
        let hosted = HostedWindowCapture.host(page, in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        let field = try await page.field()
        KeyboardWatch.start()
        XCTAssertTrue(field.becomeFirstResponder())
        addTeardownBlock { @MainActor in field.resignFirstResponder() }
        try await GalleryScenarios.holdFocusWithoutKeyboard(window)
        XCTAssertTrue(field.isFirstResponder)
        XCTAssertFalse(GalleryScenarios.keyboardIsUp(over: window))
        let caret = try XCTUnwrap(Self.caret(in: field), "The focused field has no caret")
        XCTAssertFalse(caret.isHidden)
        XCTAssertFalse(caret.isBlinking)
    }

    @MainActor
    func testTypingAddsTheTextToTheHeldFieldAndHoldsItAgain() async throws {
        let window = try XCTUnwrap(HostedWindowCapture.keyWindow())
        let page = SearchPage()
        let hosted = HostedWindowCapture.host(page, in: window, style: .light)
        addTeardownBlock { @MainActor in hosted.dispose() }
        let field = try await page.field()
        KeyboardWatch.start()
        XCTAssertTrue(field.becomeFirstResponder())
        addTeardownBlock { @MainActor in field.resignFirstResponder() }
        try await GalleryScenarios.holdFocusWithoutKeyboard(window)
        try await GalleryScenarios.type(" typed")(window)
        XCTAssertEqual(field.text, "keyword typed")
        XCTAssertTrue(field.isFirstResponder)
        let caret = try XCTUnwrap(Self.caret(in: field), "The focused field has no caret")
        XCTAssertFalse(caret.isHidden)
        XCTAssertFalse(caret.isBlinking)
        XCTAssertEqual(window.rootViewController?.view.layer.speed, 0)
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

    @MainActor
    private static func caret(in view: UIView) -> (any UIView & UITextCursorView)? {
        (view as? any UIView & UITextCursorView) ?? view.subviews.lazy.compactMap(caret(in:)).first
    }

    @MainActor
    private static func announceKeyboard(_ frame: CGRect) {
        NotificationCenter.default.post(
            name: UIResponder.keyboardDidChangeFrameNotification, object: nil,
            userInfo: [UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame)]
        )
    }
}

private final class ReportingField: UITextField {
    static func reportEmptyQueue() {
        NotificationCenter.default.post(name: KeyboardWatch.tasksDoneName, object: nil)
    }

    override func becomeFirstResponder() -> Bool {
        let isFocused = super.becomeFirstResponder()
        Self.reportEmptyQueue()
        return isFocused
    }
}

/// A plain search field, which takes the focus as any field does, with its caret. It has no clear button: the caret is
/// what its case reads. In the three runs that failed the case (hosted 43681051816 and 43689174320, and one local) the
/// reads differed in the button's 20 points alone, drawn after the first read, and the caret was the same in all of
/// them. Each of those runs took 95 s or more where the case takes 4; why the button is late then is not known.
private struct SearchPage: UIViewRepresentable {
    let box = Box()

    final class Box {
        var field: UISearchTextField?
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .systemBackground
        let field = UISearchTextField(frame: CGRect(x: 20, y: 120, width: 280, height: 36))
        field.clearButtonMode = .never
        field.text = "keyword"
        view.addSubview(field)
        box.field = field
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    @MainActor
    func field() async throws -> UISearchTextField {
        for _ in 0..<50 {
            if let field = box.field, field.window != nil { return field }
            try await Task.sleep(for: .milliseconds(100))
        }
        throw AccessibilityActionDriver.Failure.notFound("search field")
    }
}
