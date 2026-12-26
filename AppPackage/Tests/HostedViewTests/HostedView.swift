import Foundation
import SwiftUI
import Testing
import UIKit

/// A SwiftUI view in a window of its own, in the host app's foreground scene.
///
/// The tests of this target need what a view only has inside a window: the UIKit views a `List` builds, and
/// accessibility elements with their frames. A window belongs to a scene, and only a process inside the app has one.
/// A package test target runs in a bare test process, where the one way to make a window was the scene-less
/// `UIWindow(frame:)`, deprecated since iOS 26 and banned by the `no_sceneless_window` lint rule. So every test that
/// needs a window lives in this target, which runs inside the app.
@MainActor
enum HostedView {
    enum Failure: Error, CustomStringConvertible {
        /// The laid-out frames were still changing when the settle timeout ran out.
        case didNotSettle(size: CGSize, timeout: TimeInterval)
        /// UIKit gave the window another size than the one asked for.
        case resized(asked: CGSize, actual: CGSize)

        var description: String {
            switch self {
            case let .didNotSettle(size, timeout):
                "The view hosted in a \(size.width) by \(size.height) window was still changing its layout "
                    + "after \(timeout) s."
            case let .resized(asked, actual):
                "The window asked for at \(asked.width) by \(asked.height) was resized to \(actual.width) by "
                    + "\(actual.height)."
            }
        }
    }

    /// Lays `view` out in a window of `size`, gives it a moment to settle, and hands its root view to `body`. The
    /// window is hidden again when `body` returns. Throws ``Failure/resized(asked:actual:)`` when UIKit did not keep
    /// `size`: iOS 27.3 resizes a window as large as the screen in the other orientation to its scene.
    static func withRoot<Result>(
        of view: some View, size: CGSize, settleTimeout: TimeInterval = 2, _ body: (UIView) throws -> Result
    ) throws -> Result {
        let window = try UIWindow(windowScene: foregroundScene())
        defer { window.isHidden = true }
        return try body(show(view, in: window, size: size, settleTimeout: settleTimeout))
    }

    static func withRoot<Result>(
        of view: some View, size: CGSize, settleTimeout: TimeInterval = 2, _ body: (UIView) async throws -> Result
    ) async throws -> Result {
        let window = try UIWindow(windowScene: foregroundScene())
        defer { window.isHidden = true }
        return try await body(show(view, in: window, size: size, settleTimeout: settleTimeout))
    }

    private static func show(
        _ view: some View, in window: UIWindow, size: CGSize, settleTimeout: TimeInterval
    ) throws -> UIView {
        let controller = UIHostingController(rootView: view)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = controller
        window.isHidden = false
        controller.view.frame = window.bounds
        controller.view.layoutIfNeeded()
        try settle(controller.view, size: size, timeout: settleTimeout)
        guard window.bounds.size == size else { throw Failure.resized(asked: size, actual: window.bounds.size) }
        return controller.view
    }

    /// Turns the main run loop for 0.2 s, then samples the geometry of the view's layers every 0.05 s until two
    /// samples match, and throws ``Failure/didNotSettle(size:timeout:)`` when they still differ after `timeout`
    /// seconds. A fixed wait passed on a fast machine and failed on a slow one; a view that never stops changing its
    /// layout now fails loudly instead of being measured mid-motion.
    private static func settle(_ root: UIView, size: CGSize, timeout: TimeInterval) throws {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        var previous = geometry(of: root.layer)
        let deadline = Date(timeIntervalSinceNow: timeout)
        while Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
            let current = geometry(of: root.layer)
            if current == previous { return }
            previous = current
        }
        throw Failure.didNotSettle(size: size, timeout: timeout)
    }

    /// The bounds and position of every layer under `layer`, as they are on screen now (a running animation shows in
    /// the presentation layer). A transform is left out: a spinner turning in place does not move the layout.
    private static func geometry(of layer: CALayer) -> [CGFloat] {
        let shown = layer.presentation() ?? layer
        let own = [shown.bounds.minX, shown.bounds.minY, shown.bounds.width, shown.bounds.height,
                   shown.position.x, shown.position.y]
        return own + (layer.sublayers ?? []).flatMap({ geometry(of: $0) })
    }

    /// The size of the host app's foreground scene, which is the size a screen has on the device: a window of this
    /// size has the device's safe area.
    static func sceneSize() throws -> CGSize {
        try foregroundScene().effectiveGeometry.coordinateSpace.bounds.size
    }

    /// The host app's foreground scene. The app may still be launching when the first test starts, so the main run
    /// loop is turned until the scene is active, for at most `timeout` seconds.
    static func foregroundScene(timeout: TimeInterval = 30) throws -> UIWindowScene {
        let deadline = Date(timeIntervalSinceNow: timeout)
        while activeScene == nil, Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        return try #require(activeScene, "The host app has no foreground scene.")
    }

    private static var activeScene: UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })
    }
}

/// The turn to use the software keyboard of the host app's scene, which every hosted window shares. A test that focuses
/// a field and then waits leaves the keyboard up for whatever runs on the main actor meanwhile: a toast measured then
/// stood 280 pt above the tab bar, on another test's keyboard.
actor SceneKeyboardTurn {
    static let shared = SceneKeyboardTurn()

    private var isTaken = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func take() async {
        guard isTaken else {
            isTaken = true
            return
        }
        await withCheckedContinuation({ waiters.append($0) })
    }

    func giveBack() {
        if waiters.isEmpty {
            isTaken = false
        } else {
            waiters.removeFirst().resume()
        }
    }
}

/// Runs each test of the suite in its own ``SceneKeyboardTurn``: for the suites that raise the keyboard, and for those
/// whose measurement a keyboard would move.
struct SceneKeyboardTrait: SuiteTrait, TestTrait, TestScoping {
    var isRecursive: Bool { true }

    @concurrent
    func provideScope(
        for test: Test, testCase: Test.Case?, performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        await SceneKeyboardTurn.shared.take()
        do {
            try await function()
        } catch {
            await SceneKeyboardTurn.shared.giveBack()
            throw error
        }
        await SceneKeyboardTurn.shared.giveBack()
    }
}

extension Trait where Self == SceneKeyboardTrait {
    /// No two tests with this trait run at the same time.
    static var sceneKeyboard: Self { Self() }
}

@MainActor
struct SceneKeyboardTurnTests {
    @Test
    func aSecondTurnStartsOnlyWhenTheFirstIsGivenBack() async throws {
        let turn = SceneKeyboardTurn()
        var hasSecond = false
        await turn.take()
        let second = Task {
            await turn.take()
            hasSecond = true
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(!hasSecond, "The second turn started while the first was still held.")
        await turn.giveBack()
        await second.value
        #expect(hasSecond)
    }
}

/// A view that never stops moving: a UIKit view whose frame a timer keeps changing.
private struct Restless: UIViewRepresentable {
    final class Ticker: UIView {
        private var timer: Timer?
        private var step: CGFloat = 0

        override func didMoveToWindow() {
            super.didMoveToWindow()
            timer?.invalidate()
            guard window != nil else { return }
            timer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.step += 1
                    let shift = self.step.truncatingRemainder(dividingBy: 50)
                    self.subviews.first?.frame = CGRect(x: shift, y: 0, width: 20, height: 20)
                }
            }
        }
    }

    func makeUIView(context: Context) -> Ticker {
        let ticker = Ticker()
        ticker.addSubview(UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 20)))
        return ticker
    }

    func updateUIView(_ uiView: Ticker, context: Context) {}
}

@MainActor
struct HostedViewSettleTests {
    @Test
    func aViewThatKeepsChangingItsFramesNeverSettlesAndTheErrorNamesTheSize() {
        let size = CGSize(width: 300, height: 200)
        let error = #expect(throws: HostedView.Failure.self) {
            try HostedView.withRoot(
                of: Restless().frame(width: 100, height: 100), size: size, settleTimeout: 0.5
            ) { _ in }
        }
        guard case let .didNotSettle(failed, _)? = error else {
            Issue.record("The error was \(String(describing: error)), not didNotSettle.")
            return
        }
        #expect(failed == size)
    }

    @Test
    func aStaticViewSettlesAndTheBodyRuns() throws {
        let size = CGSize(width: 100, height: 100)
        let ran = try HostedView.withRoot(of: Color.red.frame(width: 50, height: 50), size: size) { root in
            root.bounds.width
        }
        #expect(ran == 100)
    }
}
