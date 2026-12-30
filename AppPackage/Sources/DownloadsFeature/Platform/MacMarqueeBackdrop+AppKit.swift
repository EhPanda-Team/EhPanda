#if os(macOS)
import AppKit
import SwiftUI

enum MacDownloadsModifierHelper {
    @MainActor
    static func currentSelectionModifier() -> DownloadsReducer.SelectionModifier {
        selectionModifier(for: NSEvent.modifierFlags)
    }

    static func selectionModifier(for flags: NSEvent.ModifierFlags) -> DownloadsReducer.SelectionModifier {
        if flags.contains(.command) {
            return .toggle
        }
        if flags.contains(.shift) {
            return .range
        }
        return .none
    }
}

struct MacMarqueeBackdropView: NSViewRepresentable {
    let canSelectAll: Bool
    let onEmptyClick: @MainActor () -> Void
    let onMarqueeStart: @MainActor () -> Void
    let onMarqueeChange: @MainActor (CGPoint, CGPoint, DownloadsReducer.SelectionModifier) -> Void
    let onMarqueeEnd: @MainActor () -> Void
    let onSelectAll: @MainActor () -> Void

    func makeNSView(context: Context) -> MarqueeBackdropNSView {
        let view = MarqueeBackdropNSView()
        update(view)
        return view
    }

    func updateNSView(_ nsView: MarqueeBackdropNSView, context: Context) {
        update(nsView)
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        nsView: MarqueeBackdropNSView,
        context: Context
    ) -> CGSize? {
        CGSize(
            width: proposal.width ?? 0,
            height: proposal.height ?? 0
        )
    }

    private func update(_ view: MarqueeBackdropNSView) {
        view.canSelectAll = canSelectAll
        view.onEmptyClick = onEmptyClick
        view.onMarqueeStart = onMarqueeStart
        view.onMarqueeChange = onMarqueeChange
        view.onMarqueeEnd = onMarqueeEnd
        view.onSelectAll = onSelectAll
    }
}

final class MarqueeBackdropNSView: NSView, NSUserInterfaceValidations {
    static let dragThreshold: CGFloat = 4

    var canSelectAll = false
    var onEmptyClick: (@MainActor () -> Void)?
    var onMarqueeStart: (@MainActor () -> Void)?
    var onMarqueeChange: (@MainActor (CGPoint, CGPoint, DownloadsReducer.SelectionModifier) -> Void)?
    var onMarqueeEnd: (@MainActor () -> Void)?
    var onSelectAll: (@MainActor () -> Void)?

    private var dragOrigin: CGPoint?
    private var dragModifier: DownloadsReducer.SelectionModifier = .none
    private var didStartMarquee = false

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil else { return }
        Task { @MainActor [weak self] in
            guard let self,
                  let window = self.window,
                  window.isKeyWindow,
                  !(window.firstResponder is NSText)
            else {
                return
            }
            window.makeFirstResponder(self)
        }
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        dragOrigin = convert(event.locationInWindow, from: nil)
        dragModifier = MacDownloadsModifierHelper.selectionModifier(for: event.modifierFlags)
        didStartMarquee = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let origin = dragOrigin else { return }
        autoscroll(with: event)
        let current = convert(event.locationInWindow, from: nil)
        if !didStartMarquee {
            guard hypot(current.x - origin.x, current.y - origin.y) >= Self.dragThreshold else {
                return
            }
            didStartMarquee = true
            onMarqueeStart?()
        }
        onMarqueeChange?(origin, current, dragModifier)
    }

    override func mouseUp(with event: NSEvent) {
        let wasDragging = didStartMarquee
        dragOrigin = nil
        dragModifier = .none
        didStartMarquee = false
        if wasDragging {
            onMarqueeEnd?()
        } else {
            onEmptyClick?()
        }
    }

    override func cancelOperation(_ sender: Any?) {
        if didStartMarquee {
            dragOrigin = nil
            dragModifier = .none
            didStartMarquee = false
            onMarqueeEnd?()
        } else {
            onEmptyClick?()
        }
    }

    @objc override func selectAll(_ sender: Any?) {
        guard canSelectAll else { return }
        onSelectAll?()
    }

    func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        if item.action == #selector(NSResponder.selectAll(_:)) {
            return canSelectAll
        }
        return false
    }
}
#endif
