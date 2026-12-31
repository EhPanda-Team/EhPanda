#if os(macOS)
import AppKit
import AppTools
import SwiftUI

enum MacDownloadsModifierHelper {
    @MainActor
    static func currentSelectionModifier() -> MacGridSelectionModifier {
        selectionModifier(for: NSEvent.modifierFlags)
    }

    static func selectionModifier(for flags: NSEvent.ModifierFlags) -> MacGridSelectionModifier {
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
    var canCopySelection = false
    let onEmptyClick: @MainActor () -> Void
    let onMarqueeStart: @MainActor () -> Void
    let onMarqueeChange: @MainActor (CGPoint, CGPoint, MacGridSelectionModifier) -> Void
    let onMarqueeEnd: @MainActor () -> Void
    let onSelectAll: @MainActor () -> Void
    var onCopySelection: @MainActor () -> Void = {}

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
        view.canCopySelection = canCopySelection
        view.onEmptyClick = onEmptyClick
        view.onMarqueeStart = onMarqueeStart
        view.onMarqueeChange = onMarqueeChange
        view.onMarqueeEnd = onMarqueeEnd
        view.onSelectAll = onSelectAll
        view.onCopySelection = onCopySelection
    }
}

final class MarqueeBackdropNSView: NSView, NSUserInterfaceValidations {
    static let dragThreshold: CGFloat = 4

    var canSelectAll = false
    var canCopySelection = false
    var onEmptyClick: (@MainActor () -> Void)?
    var onMarqueeStart: (@MainActor () -> Void)?
    var onMarqueeChange: (@MainActor (CGPoint, CGPoint, MacGridSelectionModifier) -> Void)?
    var onMarqueeEnd: (@MainActor () -> Void)?
    var onSelectAll: (@MainActor () -> Void)?
    var onCopySelection: (@MainActor () -> Void)?

    private var dragOrigin: CGPoint?
    private var dragModifier: MacGridSelectionModifier = .none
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

    @objc func copy(_ sender: Any?) {
        guard canCopySelection else { return }
        onCopySelection?()
    }

    func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
        if item.action == #selector(NSResponder.selectAll(_:)) {
            return canSelectAll
        }
        if item.action == #selector(copy(_:)) {
            return canCopySelection
        }
        return false
    }
}
#endif
