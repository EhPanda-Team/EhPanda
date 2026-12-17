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
        }

        private func syncSheetSizing() {
            guard let (sheetController, sheet) = sheetContext() else { return }
            let presenter = sheet.presentingViewController
            observePresenterIfNeeded(presenter)

            let isRegularHost = presenter.traitCollection.horizontalSizeClass == .regular
            let targetLarge = wantsLarge && isRegularHost

            if !hasAppliedInitialState {
                sheet.prefersPageSizing = targetLarge
                appliedLarge = targetLarge
                hasAppliedInitialState = true
                return
            }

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
            if let coordinator = firstNavigationController(in: sheetController)?.transitionCoordinator {
                attachShrinkCompletion(to: coordinator, sheet: sheet, generation: generation)
                return
            }

            // SwiftUI can commit state updates before UIKit opens the navigation pop transaction on the same runloop
            // turn; re-check once on the main queue with zero delay before falling back to an immediate shrink.
            DispatchQueue.main.async { [weak self, weak sheetController, weak sheet] in
                guard let self, let sheetController, let sheet else { return }
                guard self.shrinkGeneration == generation else { return }
                if let coordinator = self.firstNavigationController(in: sheetController)?.transitionCoordinator {
                    self.attachShrinkCompletion(to: coordinator, sheet: sheet, generation: generation)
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
            coordinator.animate(alongsideTransition: nil) { [weak self, weak sheet] context in
                guard let self, let sheet else { return }
                self.finishShrinkIfStillNeeded(
                    sheet: sheet,
                    generation: generation,
                    wasCancelled: context.isCancelled
                )
            }
        }

        private func finishShrinkIfStillNeeded(
            sheet: UISheetPresentationController,
            generation: UInt64,
            wasCancelled: Bool
        ) {
            guard shrinkGeneration == generation else { return }
            pendingShrinkGeneration = nil
            let isRegularHost = sheet.presentingViewController.traitCollection.horizontalSizeClass == .regular
            guard !wasCancelled, appliedLarge, !wantsLarge, isRegularHost else { return }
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

        private func sheetContext() -> (controller: UIViewController, sheet: UISheetPresentationController)? {
            var current: UIViewController? = self
            while let controller = current {
                if let sheet = controller.sheetPresentationController {
                    return (controller, sheet)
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
