import SwiftUI

extension View {
    func onDismissAttempt(perform action: @escaping () -> Void) -> some View {
        background {
            DismissAttemptBridge(action: action)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
    }
}

#if canImport(UIKit)
import UIKit

/// Tells when somebody tries to swipe a locked sheet away, which SwiftUI keeps to itself.
private struct DismissAttemptBridge: UIViewControllerRepresentable {
    let action: () -> Void

    func makeUIViewController(context: Context) -> Controller {
        Controller(action: action)
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.action = action
        controller.attach()
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.detach()
    }

    final class Controller: UIViewController {
        var action: () -> Void
        private weak var sheet: UISheetPresentationController?
        private var listener: DismissAttemptListener?

        init(action: @escaping () -> Void) {
            self.action = action
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) is unavailable")
        }

        override var canBecomeFirstResponder: Bool { true }

        override var keyCommands: [UIKeyCommand]? {
            let command = UIKeyCommand(
                input: UIKeyCommand.inputEscape,
                modifierFlags: [],
                action: #selector(handleEscape)
            )
            command.wantsPriorityOverSystemBehavior = true
            return [command]
        }

        override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
            if action == #selector(handleEscape) {
                guard let presented = presentedSheet()?.presentedViewController.presentedViewController else {
                    return true
                }
                return presented is UIAlertController
            }
            return super.canPerformAction(action, withSender: sender)
        }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
            view.accessibilityElementsHidden = true
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            attach()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            attach()
            if presentedSheet()?.presentedViewController.presentedViewController == nil, !isFirstResponder {
                becomeFirstResponder()
            }
        }

        @objc private func handleEscape() {
            if let presented = presentedSheet()?.presentedViewController.presentedViewController {
                if let alert = presented as? UIAlertController {
                    alert.dismiss(animated: true)
                }
                return
            }
            action()
        }

        func attach() {
            guard let sheet = presentedSheet(), let delegate = sheet.delegate, delegate !== listener else { return }
            if listener != nil {
                detach()
            }
            let listener = DismissAttemptListener(next: delegate) { [weak self] in
                self?.action()
            }
            self.listener = listener
            self.sheet = sheet
            sheet.delegate = listener
        }

        func detach() {
            if let sheet, let listener, sheet.delegate === listener {
                sheet.delegate = listener.next
            }
            sheet = nil
            listener = nil
        }

        private func presentedSheet() -> UISheetPresentationController? {
            var current: UIViewController? = self
            while let controller = current {
                if let sheet = controller.activePresentationController as? UISheetPresentationController {
                    return sheet
                }
                current = controller.parent
            }
            return nil
        }
    }
}

/// Stands between a sheet and SwiftUI's own delegate, and hands everything on to that one.
private final class DismissAttemptListener: NSObject, UISheetPresentationControllerDelegate {
    nonisolated weak let next: (any UISheetPresentationControllerDelegate)?
    private let action: () -> Void

    init(next: any UISheetPresentationControllerDelegate, action: @escaping () -> Void) {
        self.next = next
        self.action = action
    }

    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        next?.presentationControllerDidAttemptToDismiss?(presentationController)
        action()
    }

    nonisolated override func responds(to selector: Selector?) -> Bool {
        super.responds(to: selector) || next?.responds(to: selector) == true
    }

    nonisolated override func forwardingTarget(for selector: Selector?) -> Any? {
        next?.responds(to: selector) == true ? next : super.forwardingTarget(for: selector)
    }
}
#else
private struct DismissAttemptBridge: View {
    let action: () -> Void

    var body: some View {
        EmptyView()
    }
}
#endif
