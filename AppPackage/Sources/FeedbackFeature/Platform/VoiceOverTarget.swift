import Observation
import SwiftUI

/// Calls VoiceOver to the view that carries ``SwiftUI/View/voiceOverTarget(_:)``, once per ``move()``. The page keeps
/// it, so a row that leaves the screen and comes back does not call again.
@MainActor
@Observable
final class VoiceOverCall {
    private(set) var count = 0
    @ObservationIgnored private var answered = 0
    @ObservationIgnored private var announcement: String?
    @ObservationIgnored private var isAnsweredDuringAnnouncement = false

    /// VoiceOver was asked to say `text` and has not said yet that it is done.
    func follows(_ text: String) {
        announcement = text
    }

    func move() {
        count += 1
    }

    func cancel() {
        answered = count
        isAnsweredDuringAnnouncement = false
    }

    func answer() -> Bool {
        guard answered != count else { return false }
        answered = count
        isAnsweredDuringAnnouncement = announcement != nil
        return true
    }

    /// The announcement `text` is over. Whether VoiceOver was called while it was still under way.
    func finishes(_ text: String?) -> Bool {
        guard let text, text == announcement else { return false }
        announcement = nil
        defer { isAnsweredDuringAnnouncement = false }
        return isAnsweredDuringAnnouncement
    }
}

extension View {
    func voiceOverTarget(_ call: VoiceOverCall) -> some View {
        modifier(VoiceOverTarget(call: call))
    }
}

#if canImport(UIKit)
import UIKit

/// Points VoiceOver at a view. A class, so that the environment can compare it.
final class VoiceOverPointer: Sendable {
    static let system = VoiceOverPointer { view in
        UIAccessibility.post(notification: .layoutChanged, argument: view)
    }

    let point: @MainActor @Sendable (UIView) -> Void

    init(point: @escaping @MainActor @Sendable (UIView) -> Void) {
        self.point = point
    }
}

extension EnvironmentValues {
    /// A test takes its place to see where VoiceOver is pointed.
    @Entry var voiceOverPointer = VoiceOverPointer.system
}

/// An `AccessibilityFocusState` does not do this for a row of a form that appears after a dialog has closed: the
/// dialog takes VoiceOver's cursor with it, and the request then ends on the first element of the page. UIKit's own
/// notification with the row's cell reaches the row. VoiceOver can drop it when an announcement arrives in the same
/// moment, as "Sending feedback" does when a send fails at once, so a row it did not reach is named again when
/// VoiceOver says that the announcement is over.
private struct VoiceOverTarget: ViewModifier {
    @Environment(\.voiceOverPointer) private var pointer

    let call: VoiceOverCall

    func body(content: Content) -> some View {
        content.background {
            VoiceOverMarker(count: call.count, call: call, pointer: pointer)
                .accessibilityHidden(true)
        }
    }
}

private struct VoiceOverMarker: UIViewRepresentable {
    let count: Int
    let call: VoiceOverCall
    let pointer: VoiceOverPointer

    func makeUIView(context: Context) -> MarkerView {
        MarkerView(call: call, pointer: pointer)
    }

    func updateUIView(_ view: MarkerView, context: Context) {
        view.answer()
    }

    final class MarkerView: UIView {
        private let call: VoiceOverCall
        private let pointer: VoiceOverPointer

        init(call: VoiceOverCall, pointer: VoiceOverPointer) {
            self.call = call
            self.pointer = pointer
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(announcementDidFinish),
                name: UIAccessibility.announcementDidFinishNotification,
                object: nil
            )
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) is unavailable")
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            answer()
        }

        func answer() {
            guard window != nil, let cell, call.answer() else { return }
            pointer.point(cell)
        }

        @objc private func announcementDidFinish(_ notification: Notification) {
            guard window != nil, let cell else { return }
            let text = notification.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String
            guard call.finishes(text), !hasCursor(cell) else { return }
            pointer.point(cell)
        }

        private func hasCursor(_ cell: UIView) -> Bool {
            guard let element = UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject else {
                return false
            }
            let frame = element.accessibilityFrame
            return UIAccessibility.convertToScreenCoordinates(cell.bounds, in: cell)
                .contains(CGPoint(x: frame.midX, y: frame.midY))
        }

        private var cell: UICollectionViewCell? {
            var current = superview
            while let view = current {
                if let cell = view as? UICollectionViewCell { return cell }
                current = view.superview
            }
            return nil
        }
    }
}
#else
private struct VoiceOverTarget: ViewModifier {
    @AccessibilityFocusState private var isFocused: Bool

    let call: VoiceOverCall

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($isFocused)
            .onChange(of: call.count, initial: true) { _, _ in
                guard call.answer() else { return }
                isFocused = true
            }
    }
}
#endif
