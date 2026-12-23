import SwiftUI

#if canImport(UIKit)
import UIKit

struct OverlongTextTrim: UIViewRepresentable {
    let limit: Int
    let kept: (String) -> String

    func makeUIView(context: Context) -> TrimView {
        TrimView(limit: limit, kept: kept)
    }

    func updateUIView(_ view: TrimView, context: Context) {
        view.limit = limit
        view.kept = kept
    }

    final class TrimView: UIView {
        var limit: Int
        var kept: (String) -> String

        init(limit: Int, kept: @escaping (String) -> String) {
            self.limit = limit
            self.kept = kept
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            NotificationCenter.default.addObserver(
                self, selector: #selector(textDidChange), name: UITextView.textDidChangeNotification, object: nil
            )
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) is unavailable")
        }

        @objc private func textDidChange(_ notification: Notification) {
            guard let window, let field = notification.object as? UITextView, field.window === window else { return }
            let length = field.text.utf16.count
            guard length > limit else { return }
            let text = kept(field.text)
            let caret = max(field.selectedRange.location - (length - text.utf16.count), 0)
            field.attributedText = NSAttributedString(string: text, attributes: field.typingAttributes)
            field.selectedRange = NSRange(location: caret, length: 0)
        }
    }
}
#else
struct OverlongTextTrim: View {
    let limit: Int
    let kept: (String) -> String

    var body: some View {
        EmptyView()
    }
}
#endif
