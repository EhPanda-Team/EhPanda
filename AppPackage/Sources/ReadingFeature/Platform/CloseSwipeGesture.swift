import SwiftUI

/// Gesture gating inputs passed from ``ReadingView`` to the platform close-swipe bridge.
struct CloseSwipeGestureContext: Equatable, Sendable {
    let isZoomed: Bool
    let isLiveTextActive: Bool
    let isDestinationPresented: Bool
    let showsPanel: Bool
    let lowerPanelHeight: CGFloat
    let cancelToken: Int

    var isEnabled: Bool {
        !isZoomed && !isLiveTextActive && !isDestinationPresented
    }

    var guards: CloseSwipeGuards {
        CloseSwipeGuards(isZoomed: isZoomed, isLiveTextActive: isLiveTextActive, isDirectTouch: true)
    }
}

#if os(iOS)
import UIKit

extension View {
    /// Attaches a direct-touch single-finger close-swipe gesture bridge on iOS and iPadOS.
    func closeSwipeGesture(
        controller: CloseSwipeController,
        mode: CloseSwipeMode,
        context: CloseSwipeGestureContext
    ) -> some View {
        background {
            CloseSwipeGestureHost(controller: controller, mode: mode, context: context)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Pan recognizer restricted strictly to a single direct finger touch (excludes indirect pointer/trackpad drags).
private final class DirectTouchCloseSwipeRecognizer: UIPanGestureRecognizer {
    override init(target: Any?, action: Selector?) {
        super.init(target: target, action: action)
        allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
        maximumNumberOfTouches = 1
        minimumNumberOfTouches = 1
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        let totalTouches = event.allTouches?.count ?? touches.count
        let allDirect = touches.allSatisfy({ $0.type == .direct })
        guard totalTouches <= 1, allDirect else {
            if state == .began || state == .changed {
                state = .cancelled
            } else {
                state = .failed
            }
            return
        }
        super.touchesBegan(touches, with: event)
    }
}

/// Non-hit-testing probe view that attaches the close-swipe recognizer to its owning view controller's root view
/// so scrolling, taps, pinches, and interactive controls remain completely unobstructed.
private final class CloseSwipeHostView: UIView {
    weak var attachedView: UIView?
    let recognizer: DirectTouchCloseSwipeRecognizer

    init(recognizer: DirectTouchCloseSwipeRecognizer) {
        self.recognizer = recognizer
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func willMove(toWindow newWindow: UIWindow?) {
        if newWindow == nil {
            detach()
        }
        super.willMove(toWindow: newWindow)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        attachIfNeeded()
    }

    func attachIfNeeded() {
        guard window != nil, attachedView == nil else { return }
        guard let target = owningContainerView() else { return }
        target.addGestureRecognizer(recognizer)
        attachedView = target
    }

    func detach() {
        attachedView?.removeGestureRecognizer(recognizer)
        attachedView = nil
    }

    private func owningContainerView() -> UIView? {
        var responder: UIResponder? = next
        while let current = responder {
            if let viewController = current as? UIViewController {
                return viewController.view
            }
            responder = current.next
        }
        return superview
    }
}

private struct CloseSwipeGestureHost: UIViewRepresentable {
    let controller: CloseSwipeController
    let mode: CloseSwipeMode
    let context: CloseSwipeGestureContext

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller, mode: mode, context: context)
    }

    func makeUIView(context uiContext: Context) -> CloseSwipeHostView {
        let view = CloseSwipeHostView(recognizer: uiContext.coordinator.recognizer)
        uiContext.coordinator.hostView = view
        return view
    }

    func updateUIView(_ uiView: CloseSwipeHostView, context uiContext: Context) {
        uiContext.coordinator.controller = controller
        uiContext.coordinator.mode = mode
        let previousToken = uiContext.coordinator.context.cancelToken
        uiContext.coordinator.context = context
        uiView.attachIfNeeded()

        if !context.isEnabled || context.cancelToken != previousToken {
            uiContext.coordinator.cancelActiveRecognizer()
        }
    }

    static func dismantleUIView(_ uiView: CloseSwipeHostView, coordinator: Coordinator) {
        coordinator.cancelActiveRecognizer()
        uiView.detach()
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var controller: CloseSwipeController
        var mode: CloseSwipeMode
        var context: CloseSwipeGestureContext
        weak var hostView: CloseSwipeHostView?
        lazy var recognizer: DirectTouchCloseSwipeRecognizer = {
            let pan = DirectTouchCloseSwipeRecognizer(target: self, action: #selector(handlePan(_:)))
            pan.delegate = self
            return pan
        }()
        private var didBeginSession = false

        init(controller: CloseSwipeController, mode: CloseSwipeMode, context: CloseSwipeGestureContext) {
            self.controller = controller
            self.mode = mode
            self.context = context
            super.init()
        }

        func cancelActiveRecognizer() {
            didBeginSession = false
            controller.cancelFromRecognizer()
            if recognizer.state == .began || recognizer.state == .changed {
                recognizer.isEnabled = false
                recognizer.isEnabled = true
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard context.isEnabled, !controller.isPopping, touch.type == .direct else { return false }
            if Self.hitsExcludedControl(touch.view) {
                return false
            }
            if context.showsPanel, let container = hostView?.attachedView {
                let point = touch.location(in: container)
                let topBarLimit = container.safeAreaInsets.top
                let bottomPanelLimit = container.bounds.height
                    - context.lowerPanelHeight
                    - container.safeAreaInsets.bottom
                if point.y <= topBarLimit || (context.lowerPanelHeight > 0 && point.y >= bottomPanelLimit) {
                    return false
                }
            }
            return true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            if otherGestureRecognizer is UIPinchGestureRecognizer {
                if otherGestureRecognizer.state == .began || otherGestureRecognizer.state == .changed {
                    cancelActiveRecognizer()
                }
                return true
            }
            return true
        }

        @objc private func handlePan(_ pan: DirectTouchCloseSwipeRecognizer) {
            guard let container = hostView?.attachedView else { return }
            switch pan.state {
            case .began:
                let origin = pan.location(in: container)
                let translation = pan.translation(in: container)
                let startOrigin = CGPoint(x: origin.x - translation.x, y: origin.y - translation.y)
                didBeginSession = controller.begin(
                    at: startOrigin,
                    containerWidth: container.bounds.width,
                    mode: mode,
                    guards: context.guards
                )
                if !didBeginSession {
                    pan.isEnabled = false
                    pan.isEnabled = true
                    return
                }
                let delta = CGSize(width: translation.x, height: translation.y)
                if controller.update(translation: delta) {
                    failRecognizer(pan)
                }

            case .changed:
                guard didBeginSession else { return }
                let translation = pan.translation(in: container)
                let delta = CGSize(width: translation.x, height: translation.y)
                if controller.update(translation: delta) {
                    failRecognizer(pan)
                }

            case .ended:
                guard didBeginSession else { return }
                didBeginSession = false
                controller.end()

            case .cancelled, .failed:
                didBeginSession = false
                controller.cancelFromRecognizer()

            default:
                break
            }
        }

        private func failRecognizer(_ pan: DirectTouchCloseSwipeRecognizer) {
            didBeginSession = false
            controller.cancelFromRecognizer()
            pan.isEnabled = false
            pan.isEnabled = true
        }

        private static func hitsExcludedControl(_ view: UIView?) -> Bool {
            var current = view
            while let candidate = current {
                if candidate is UIControl
                    || candidate is UINavigationBar
                    || candidate is UIToolbar
                    || candidate is UISlider
                    || candidate is UIButton
                {
                    return true
                }
                current = candidate.superview
            }
            return false
        }
    }
}
#else
extension View {
    /// Touch swipe-to-close is iOS and iPadOS only; macOS and visionOS use Close, Command-W, or Escape.
    func closeSwipeGesture(
        controller: CloseSwipeController,
        mode: CloseSwipeMode,
        context: CloseSwipeGestureContext
    ) -> some View {
        self
    }
}
#endif
