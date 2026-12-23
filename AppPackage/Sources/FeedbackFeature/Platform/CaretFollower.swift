import SwiftUI

#if canImport(UIKit)
import UIKit

/// Keeps the caret in view while a text view inside a scrolling form grows. SwiftUI scrolls to a field only when it
/// gets the focus, so every line typed after that would end up behind the bar and the keyboard.
struct CaretFollower: UIViewRepresentable {
    func makeUIView(context: Context) -> FollowView {
        FollowView()
    }

    func updateUIView(_ view: FollowView, context: Context) {}

    final class FollowView: UIView {
        private weak var field: UITextView?
        private var height: CGFloat = 0
        private var isScrollScheduled = false

        init() {
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            NotificationCenter.default.addObserver(
                self, selector: #selector(textDidChange), name: UITextView.textDidChangeNotification, object: nil
            )
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(keyboardDidChangeFrame),
                name: UIResponder.keyboardDidChangeFrameNotification,
                object: nil
            )
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) is unavailable")
        }

        /// The view is as high as the text view it lies behind. The form has room for a new line only once that one has
        /// grown, which is after the text has changed.
        override func layoutSubviews() {
            super.layoutSubviews()
            guard bounds.height != height else { return }
            height = bounds.height
            showCaret()
            scheduleShowCaret()
        }

        override func safeAreaInsetsDidChange() {
            super.safeAreaInsetsDidChange()
            scheduleShowCaret()
        }

        @objc private func keyboardDidChangeFrame(_ notification: Notification) {
            guard field?.isFirstResponder == true else { return }
            scheduleShowCaret()
        }

        @objc private func textDidChange(_ notification: Notification) {
            guard let window, let field = notification.object as? UITextView, field.window === window else { return }
            self.field = field
            showCaret()
            scheduleShowCaret()
        }

        private func scheduleShowCaret() {
            guard !isScrollScheduled else { return }
            isScrollScheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                isScrollScheduled = false
                showCaret()
            }
        }

        private func showCaret() {
            guard let field, field.isFirstResponder, let form = form(around: field),
                  let end = field.selectedTextRange?.end
            else { return }
            let caret = field.caretRect(for: end)
            guard !caret.isNull, !caret.isInfinite else { return }
            let target = field.convert(caret, to: form)
            let inset = form.adjustedContentInset
            let visible = form.bounds.inset(by: inset)
            let minOffset = -inset.top
            let maxOffset = max(minOffset, form.contentSize.height + inset.bottom - form.bounds.height)
            let desired: CGFloat
            if target.maxY > visible.maxY {
                desired = form.contentOffset.y + target.maxY - visible.maxY
            } else if target.minY < visible.minY {
                desired = form.contentOffset.y - (visible.minY - target.minY)
            } else {
                return
            }
            let clamped = min(max(desired, minOffset), maxOffset)
            guard abs(clamped - form.contentOffset.y) > 0.5 else { return }
            form.setContentOffset(CGPoint(x: form.contentOffset.x, y: clamped), animated: false)
        }

        private func form(around field: UITextView) -> UIScrollView? {
            var current = field.superview
            while let view = current {
                if let form = view as? UIScrollView { return form }
                current = view.superview
            }
            return nil
        }
    }
}
#else
struct CaretFollower: View {
    var body: some View {
        EmptyView()
    }
}
#endif
