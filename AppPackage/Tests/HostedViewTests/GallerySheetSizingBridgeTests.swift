#if os(iOS)
import Foundation
@testable import GalleryFeature
import Testing
import UIKit

@MainActor
struct GallerySheetSizingBridgeTests {
    @Test
    func unpresentedControllerIsSafeNoOpWithoutMaterializingSheet() {
        let container = UIViewController()
        container.modalPresentationStyle = .formSheet
        let bridge = Self.attachBridge(wantsLarge: true, to: container)
        defer { bridge.stopObservingPresenter() }

        bridge.viewWillAppear(false)
        bridge.update(wantsLarge: false)
        bridge.update(wantsLarge: true)

        #expect(container.activePresentationController == nil)
        #expect(bridge.activePresentationController == nil)
    }

    @Test
    func initialPresentationWithWantsLargeOnRegularPresenterSetsPageSizing() async throws {
        try await Self.withPresentedSheet(horizontalSizeClass: .regular) { context in
            let bridge = Self.attachBridge(wantsLarge: true, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }

            #expect(context.sheet.prefersPageSizing)
        }
    }

    @Test
    func initialPresentationWaitsWhilePresenterHorizontalSizeClassIsUnspecified() async throws {
        try await Self.withPresentedSheet(
            horizontalSizeClass: .compact,
            forceUnspecifiedTraits: true
        ) { context in
            let bridge = Self.attachBridge(wantsLarge: true, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }

            #expect(context.sheet.prefersPageSizing == false)

            context.presenter.forceUnspecifiedHorizontalSizeClass = false
            context.presenter.traitOverrides.horizontalSizeClass = .regular
            context.presenter.updateTraitsIfNeeded()

            #expect(context.sheet.prefersPageSizing)
        }
    }

    @Test
    func siblingBridgeResolvesSheetRootAndWaitsForNavigationPopTransition() async throws {
        try await Self.withPresentedSheet(horizontalSizeClass: .regular) { context in
            let bridge = Self.attachBridge(wantsLarge: true, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }

            #expect(bridge.children.isEmpty)
            #expect(context.sheet.prefersPageSizing)

            let coordinator = StubTransitionCoordinator()
            context.navigation.stubCoordinator = coordinator
            bridge.update(wantsLarge: false)

            #expect(context.sheet.prefersPageSizing)
            #expect(coordinator.hasCompletion)

            coordinator.complete(isCancelled: false)
            #expect(context.sheet.prefersPageSizing == false)
        }
    }

    @Test
    func cancelledPopSuppressesImmediateShrinkUntilNewTransition() async throws {
        try await Self.withPresentedSheet(horizontalSizeClass: .regular) { context in
            let bridge = Self.attachBridge(wantsLarge: true, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }

            let cancelled = StubTransitionCoordinator()
            context.navigation.stubCoordinator = cancelled
            bridge.update(wantsLarge: false)
            cancelled.complete(isCancelled: true)

            #expect(context.sheet.prefersPageSizing)

            // Re-render while SwiftUI has not yet restored `path` must not shrink immediately.
            context.navigation.stubCoordinator = nil
            bridge.update(wantsLarge: false)
            await Self.drainMainQueue()
            #expect(context.sheet.prefersPageSizing)

            // A subsequent real Back pop starts a new transition coordinator and shrinks on completion.
            let realPop = StubTransitionCoordinator()
            context.navigation.stubCoordinator = realPop
            bridge.update(wantsLarge: false)
            #expect(context.sheet.prefersPageSizing)
            #expect(realPop.hasCompletion)

            realPop.complete(isCancelled: false)
            #expect(context.sheet.prefersPageSizing == false)
        }
    }

    @Test
    func cancelledPopSuppressesImmediateShrinkUntilWantsLargeReturnsTrue() async throws {
        try await Self.withPresentedSheet(horizontalSizeClass: .regular) { context in
            let bridge = Self.attachBridge(wantsLarge: true, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }

            let cancelled = StubTransitionCoordinator()
            context.navigation.stubCoordinator = cancelled
            bridge.update(wantsLarge: false)
            cancelled.complete(isCancelled: true)

            context.navigation.stubCoordinator = nil
            bridge.update(wantsLarge: false)
            await Self.drainMainQueue()
            #expect(context.sheet.prefersPageSizing)

            // Restoring `wantsLarge == true` clears cancel suppression so a later non-animated shrink works.
            bridge.update(wantsLarge: true)
            bridge.update(wantsLarge: false)
            await Self.drainMainQueue()
            #expect(context.sheet.prefersPageSizing == false)
        }
    }

    @Test
    func dismissingSheetSkipsSizingChanges() async throws {
        try await Self.withPresentedSheet(horizontalSizeClass: .regular) { context in
            let bridge = Self.attachBridge(wantsLarge: true, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }
            #expect(context.sheet.prefersPageSizing)

            let coordinator = StubTransitionCoordinator()
            context.navigation.stubCoordinator = coordinator
            bridge.update(wantsLarge: false)

            context.sheetRoot.simulatedIsBeingDismissed = true
            coordinator.complete(isCancelled: false)
            #expect(context.sheet.prefersPageSizing)

            context.navigation.stubCoordinator = nil
            bridge.update(wantsLarge: false)
            await Self.drainMainQueue()
            #expect(context.sheet.prefersPageSizing)

            context.presenter.traitOverrides.horizontalSizeClass = .compact
            context.presenter.updateTraitsIfNeeded()
            #expect(context.sheet.prefersPageSizing)
        }
    }

    @Test
    func dismissingSheetSkipsGrow() async throws {
        try await Self.withPresentedSheet(horizontalSizeClass: .regular) { context in
            let bridge = Self.attachBridge(wantsLarge: false, to: context.sheetRoot)
            defer { bridge.stopObservingPresenter() }
            #expect(context.sheet.prefersPageSizing == false)

            context.sheetRoot.simulatedIsBeingDismissed = true
            bridge.update(wantsLarge: true)
            #expect(context.sheet.prefersPageSizing == false)
        }
    }

    private struct PresentedSheet {
        let window: UIWindow
        let presenter: StubPresenterController
        let sheetRoot: StubSheetRootController
        let navigation: StubNavigationController
        let sheet: UISheetPresentationController
    }

    private static func attachBridge(
        wantsLarge: Bool,
        to parent: UIViewController
    ) -> GallerySheetSizingBridge.Controller {
        let bridge = GallerySheetSizingBridge.Controller(wantsLarge: wantsLarge)
        parent.addChild(bridge)
        parent.view.addSubview(bridge.view)
        bridge.didMove(toParent: parent)
        return bridge
    }

    private static func drainMainQueue() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            DispatchQueue.main.async {
                continuation.resume()
            }
        }
    }

    private static func withPresentedSheet(
        horizontalSizeClass: UIUserInterfaceSizeClass,
        forceUnspecifiedTraits: Bool = false,
        body: (PresentedSheet) async throws -> Void
    ) async throws {
        let presenter = StubPresenterController()
        presenter.forceUnspecifiedHorizontalSizeClass = forceUnspecifiedTraits
        presenter.traitOverrides.horizontalSizeClass = horizontalSizeClass

        let window = try UIWindow(windowScene: HostedView.foregroundScene())
        window.frame = CGRect(x: 0, y: 0, width: 834, height: 1194)
        window.rootViewController = presenter
        window.isHidden = false
        presenter.view.frame = window.bounds
        presenter.view.layoutIfNeeded()
        presenter.updateTraitsIfNeeded()

        let sheetRoot = StubSheetRootController()
        sheetRoot.modalPresentationStyle = .formSheet
        let navigation = StubNavigationController(rootViewController: UIViewController())
        sheetRoot.addChild(navigation)
        sheetRoot.view.addSubview(navigation.view)
        navigation.didMove(toParent: sheetRoot)

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            presenter.present(sheetRoot, animated: false) {
                continuation.resume()
            }
        }

        let sheet = try #require(
            sheetRoot.activePresentationController as? UISheetPresentationController
        )

        defer {
            presenter.dismiss(animated: false)
            window.isHidden = true
            window.rootViewController = nil
        }

        try await body(
            PresentedSheet(
                window: window,
                presenter: presenter,
                sheetRoot: sheetRoot,
                navigation: navigation,
                sheet: sheet
            )
        )
    }
}

private final class StubPresenterController: UIViewController {
    var forceUnspecifiedHorizontalSizeClass = false

    override var traitCollection: UITraitCollection {
        let base = super.traitCollection
        guard forceUnspecifiedHorizontalSizeClass else { return base }
        return base.modifyingTraits { $0.horizontalSizeClass = .unspecified }
    }
}

private final class StubSheetRootController: UIViewController {
    var simulatedIsBeingDismissed = false

    override var isBeingDismissed: Bool {
        simulatedIsBeingDismissed || super.isBeingDismissed
    }
}

private final class StubNavigationController: UINavigationController {
    var stubCoordinator: (any UIViewControllerTransitionCoordinator)?

    override var transitionCoordinator: (any UIViewControllerTransitionCoordinator)? {
        stubCoordinator ?? super.transitionCoordinator
    }
}

private final class StubTransitionCoordinator: NSObject, UIViewControllerTransitionCoordinator {
    private var completions: [(any UIViewControllerTransitionCoordinatorContext) -> Void] = []
    private var cancelledFlag = false

    var hasCompletion: Bool { !completions.isEmpty }

    func complete(isCancelled: Bool) {
        cancelledFlag = isCancelled
        let pending = completions
        completions.removeAll()
        for completion in pending {
            completion(self)
        }
    }

    var isAnimated: Bool { true }
    var presentationStyle: UIModalPresentationStyle { .none }
    var initiallyInteractive: Bool { true }
    var isInterruptible: Bool { true }
    var isInteractive: Bool { false }
    var isCancelled: Bool { cancelledFlag }
    var transitionDuration: TimeInterval { 0.3 }
    var percentComplete: CGFloat { 0 }
    var completionVelocity: CGFloat { 1 }
    var completionCurve: UIView.AnimationCurve { .easeInOut }
    let containerView = UIView()
    var targetTransform: CGAffineTransform { .identity }

    func viewController(forKey key: UITransitionContextViewControllerKey) -> UIViewController? { nil }
    func view(forKey key: UITransitionContextViewKey) -> UIView? { nil }

    func animate(
        alongsideTransition animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?,
        completion: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?
    ) -> Bool {
        if let completion {
            completions.append(completion)
        }
        return true
    }

    func animateAlongsideTransition(
        in view: UIView?,
        animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?,
        completion: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?
    ) -> Bool {
        if let completion {
            completions.append(completion)
        }
        return true
    }

    @available(*, deprecated)
    func notifyWhenInteractionEnds(
        _ handler: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void
    ) {}

    func notifyWhenInteractionChanges(
        _ handler: @escaping (any UIViewControllerTransitionCoordinatorContext) -> Void
    ) {}
}
#endif
