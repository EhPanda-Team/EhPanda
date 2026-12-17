#if os(iOS)
import SwiftUI
import UIKit

/// Sizes the hosting gallery sheet to the system page size while a search screen sits in its stack (DETAIL-06).
struct GallerySheetSizingBridge: UIViewControllerRepresentable {
    let wantsLarge: Bool

    func makeUIViewController(context: Context) -> Controller {
        Controller(wantsLarge: wantsLarge)
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.update(wantsLarge: wantsLarge)
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.stopObservingPresenter()
    }

    final class Controller: UIViewController {
        private var wantsLarge: Bool
        private var appliedLarge = false
        private var hasAppliedInitialState = false
        private var shrinkGeneration: UInt64 = 0
        private var pendingShrinkGeneration: UInt64?
        // When an interactive pop is cancelled while `wantsLarge` is still `false`, suppress immediate
        // fallback shrinks on subsequent `update(wantsLarge: false)` re-renders until either `wantsLarge`
        // returns to `true` (SwiftUI restores `path`) or a different non-nil transition coordinator starts
        // (e.g. a real Back tap). Track the cancelled coordinator so a re-entrant callback cannot re-attach.
        private var shrinkSuppressedAfterCancel = false
        private weak var cancelledCoordinator: (any UIViewControllerTransitionCoordinator)?
        private weak var observedPresenter: UIViewController?
        private var traitRegistration: (any UITraitChangeRegistration)?

        init(wantsLarge: Bool) {
            self.wantsLarge = wantsLarge
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) is unavailable")
        }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            if parent == nil {
                stopObservingPresenter()
            } else {
                syncSheetSizing()
            }
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            syncSheetSizing()
        }

        func update(wantsLarge: Bool) {
            self.wantsLarge = wantsLarge
            syncSheetSizing()
        }

        func stopObservingPresenter() {
            if let observedPresenter, let traitRegistration {
                observedPresenter.unregisterForTraitChanges(traitRegistration)
            }
            observedPresenter = nil
            traitRegistration = nil
            shrinkGeneration &+= 1
            pendingShrinkGeneration = nil
            shrinkSuppressedAfterCancel = false
            cancelledCoordinator = nil
        }

        private func syncSheetSizing() {
            guard let context = sheetContext() else { return }
            let sheetController = context.controller
            let sheet = context.sheet
            let presenter = context.presenter
            observePresenterIfNeeded(presenter)
            guard !sheetController.isBeingDismissed else { return }

            if wantsLarge {
                shrinkSuppressedAfterCancel = false
                cancelledCoordinator = nil
            }

            let horizontalSizeClass = presenter.traitCollection.horizontalSizeClass
            if !hasAppliedInitialState {
                guard horizontalSizeClass != .unspecified else { return }
                let targetLarge = wantsLarge && horizontalSizeClass == .regular
                sheet.prefersPageSizing = targetLarge
                appliedLarge = targetLarge
                hasAppliedInitialState = true
                return
            }

            let isRegularHost = horizontalSizeClass == .regular
            let targetLarge = wantsLarge && isRegularHost

            if targetLarge {
                shrinkGeneration &+= 1
                pendingShrinkGeneration = nil
                guard !appliedLarge else { return }
                appliedLarge = true
                sheet.animateChanges {
                    sheet.prefersPageSizing = true
                }
                return
            }

            guard appliedLarge else { return }

            if !isRegularHost {
                shrinkGeneration &+= 1
                pendingShrinkGeneration = nil
                shrinkSuppressedAfterCancel = false
                cancelledCoordinator = nil
                appliedLarge = false
                sheet.prefersPageSizing = false
                return
            }

            guard pendingShrinkGeneration != shrinkGeneration else { return }
            let generation = shrinkGeneration
            pendingShrinkGeneration = generation
            scheduleShrink(in: sheetController, sheet: sheet, generation: generation)
        }

        private func scheduleShrink(
            in sheetController: UIViewController,
            sheet: UISheetPresentationController,
            generation: UInt64
        ) {
            if let coordinator = activeTransitionCoordinator(in: sheetController) {
                shrinkSuppressedAfterCancel = false
                cancelledCoordinator = nil
                attachShrinkCompletion(to: coordinator, sheet: sheet, generation: generation)
                return
            }

            // SwiftUI can commit state updates before UIKit opens the navigation pop transaction on the same runloop
            // turn; re-check once on the main queue with zero delay before falling back to an immediate shrink.
            DispatchQueue.main.async { [weak self, weak sheetController, weak sheet] in
                guard let self, let sheetController, let sheet else { return }
                guard self.shrinkGeneration == generation else { return }
                guard !sheet.presentedViewController.isBeingDismissed else {
                    self.pendingShrinkGeneration = nil
                    return
                }
                if let coordinator = self.activeTransitionCoordinator(in: sheetController) {
                    self.shrinkSuppressedAfterCancel = false
                    self.cancelledCoordinator = nil
                    self.attachShrinkCompletion(to: coordinator, sheet: sheet, generation: generation)
                } else if self.shrinkSuppressedAfterCancel {
                    self.pendingShrinkGeneration = nil
                } else {
                    self.finishShrinkIfStillNeeded(sheet: sheet, generation: generation, wasCancelled: false)
                }
            }
        }

        private func attachShrinkCompletion(
            to coordinator: any UIViewControllerTransitionCoordinator,
            sheet: UISheetPresentationController,
            generation: UInt64
        ) {
            coordinator.animate(alongsideTransition: nil) { [weak self, weak sheet, weak coordinator] context in
                guard let self, let sheet else { return }
                self.finishShrinkIfStillNeeded(
                    sheet: sheet,
                    generation: generation,
                    wasCancelled: context.isCancelled,
                    coordinator: coordinator
                )
            }
        }

        private func finishShrinkIfStillNeeded(
            sheet: UISheetPresentationController,
            generation: UInt64,
            wasCancelled: Bool,
            coordinator: (any UIViewControllerTransitionCoordinator)? = nil
        ) {
            guard shrinkGeneration == generation else { return }
            pendingShrinkGeneration = nil
            if wasCancelled {
                shrinkGeneration &+= 1
                shrinkSuppressedAfterCancel = true
                cancelledCoordinator = coordinator
                return
            }
            let presented = sheet.presentedViewController
            guard !presented.isBeingDismissed,
                  let presenter = presented.presentingViewController
            else { return }
            let isRegularHost = presenter.traitCollection.horizontalSizeClass == .regular
            guard appliedLarge, !wantsLarge, isRegularHost else { return }
            shrinkSuppressedAfterCancel = false
            cancelledCoordinator = nil
            appliedLarge = false
            sheet.animateChanges {
                sheet.prefersPageSizing = false
            }
        }

        private func observePresenterIfNeeded(_ presenter: UIViewController) {
            guard observedPresenter !== presenter else { return }
            if let observedPresenter, let traitRegistration {
                observedPresenter.unregisterForTraitChanges(traitRegistration)
            }
            observedPresenter = presenter
            traitRegistration = presenter.registerForTraitChanges(
                [UITraitHorizontalSizeClass.self]
            ) { [weak self] (_: UIViewController, _: UITraitCollection) in
                self?.syncSheetSizing()
            }
        }

        private func activeTransitionCoordinator(
            in sheetController: UIViewController
        ) -> (any UIViewControllerTransitionCoordinator)? {
            guard let coordinator = firstNavigationController(in: sheetController)?.transitionCoordinator,
                  coordinator !== cancelledCoordinator
            else { return nil }
            return coordinator
        }

        private func sheetContext() -> SheetContext? {
            var current: UIViewController? = self
            while let controller = current {
                if let presenter = controller.presentingViewController,
                   presenter.presentedViewController === controller,
                   let sheet = controller.activePresentationController as? UISheetPresentationController
                {
                    return SheetContext(
                        controller: sheet.presentedViewController,
                        sheet: sheet,
                        presenter: presenter
                    )
                }
                current = controller.parent
            }
            return nil
        }

        private func firstNavigationController(in root: UIViewController) -> UINavigationController? {
            if let navigation = root as? UINavigationController {
                return navigation
            }
            for child in root.children {
                if let navigation = firstNavigationController(in: child) {
                    return navigation
                }
            }
            return nil
        }
    }
}
private struct SheetContext {
    let controller: UIViewController
    let sheet: UISheetPresentationController
    let presenter: UIViewController
}
#else
import SwiftUI

/// macOS and visionOS push tag search in the content column or window rather than inside an iPad form sheet (D-14).
struct GallerySheetSizingBridge: View {
    let wantsLarge: Bool

    var body: some View {
        EmptyView()
    }
}
#endif
