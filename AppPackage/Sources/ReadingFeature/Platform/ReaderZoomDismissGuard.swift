import SwiftUI

#if os(iOS)
import UIKit

extension View {
    /// Disables interactive drag-to-dismiss on iOS/iPadOS full-screen zoom transitions so `CloseSwipeGesture`
    /// and zoomed panning keep ownership of touch drags while programmatic dismissals still zoom out cleanly.
    func readerZoomDismissGuard() -> some View {
        interactiveDismissDisabled(true)
            .background {
                ReaderZoomDismissGuardHost()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
    }
}

private struct ReaderZoomDismissGuardHost: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> ReaderZoomDismissProbeController {
        ReaderZoomDismissProbeController()
    }

    func updateUIViewController(_ uiViewController: ReaderZoomDismissProbeController, context: Context) {
        uiViewController.enforceNonInteractiveZoomDismissIfNeeded()
    }
}

private final class ReaderZoomDismissProbeController: UIViewController {
    override func loadView() {
        let emptyView = UIView(frame: .zero)
        emptyView.isUserInteractionEnabled = false
        emptyView.backgroundColor = .clear
        emptyView.isHidden = true
        view = emptyView
    }

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        enforceNonInteractiveZoomDismissIfNeeded()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        enforceNonInteractiveZoomDismissIfNeeded()
    }

    func enforceNonInteractiveZoomDismissIfNeeded() {
        var root: UIViewController? = self
        while let parent = root?.parent {
            root = parent
        }
        guard let presentedController = root,
              presentedController.presentingViewController != nil,
              presentedController.preferredTransition != nil
        else { return }
        presentedController.isModalInPresentation = true
    }
}
#else
extension View {
    /// Interactive zoom-dismiss guard is iOS and iPadOS only; macOS and visionOS keep standard dismissal.
    func readerZoomDismissGuard() -> some View {
        self
    }
}
#endif
