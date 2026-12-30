#if os(macOS)
import AppKit
public import Foundation
public import SwiftUI

/// Platform helpers for macOS gallery grid selection without exposing AppKit types in the public API.
public enum MacGridSelectionPlatform {
    @MainActor
    public static func currentSelectionModifier() -> MacGridSelectionModifier {
        selectionModifier(for: NSEvent.modifierFlags)
    }

    @MainActor
    public static func copyLinksToPasteboard(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let payload = urls.map(\.absoluteString).joined(separator: "\n")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(payload, forType: .string)
    }

    package static func selectionModifier(for flags: NSEvent.ModifierFlags) -> MacGridSelectionModifier {
        if flags.contains(.command) {
            return .toggle
        }
        if flags.contains(.shift) {
            return .range
        }
        return .none
    }
}

/// Dispatches active key-window grid keyboard commands (`⌘A`, `⌘C`) to whichever visible
/// `MacGridMarqueeBackdrop` currently occupies the key window.
public enum MacGridActiveActionDispatcher {
    @MainActor
    public static func canSelectAllInKeyWindow() -> Bool {
        MacGridActiveBackdropRegistry.shared.activeBackdropInKeyWindow()?.canSelectAll == true
    }

    @MainActor
    public static func performSelectAllInKeyWindow() -> Bool {
        guard let backdrop = MacGridActiveBackdropRegistry.shared.activeBackdropInKeyWindow(),
              backdrop.canSelectAll
        else { return false }
        backdrop.onSelectAll?()
        return true
    }

    @MainActor
    public static func canCopySelectionInKeyWindow() -> Bool {
        MacGridActiveBackdropRegistry.shared.activeBackdropInKeyWindow()?.canCopySelection == true
    }

    @MainActor
    public static func performCopySelectionInKeyWindow() -> Bool {
        guard let backdrop = MacGridActiveBackdropRegistry.shared.activeBackdropInKeyWindow(),
              backdrop.canCopySelection
        else { return false }
        backdrop.onCopySelection?()
        return true
    }
}

/// Reusable empty-space marquee drag backdrop for macOS gallery grids.
public struct MacGridMarqueeBackdrop: View {
    private let canSelectAll: Bool
    private let canCopySelection: Bool
    private let onEmptyClick: @MainActor () -> Void
    private let onMarqueeStart: @MainActor () -> Void
    private let onMarqueeChange: @MainActor (CGPoint, CGPoint, MacGridSelectionModifier) -> Void
    private let onMarqueeEnd: @MainActor () -> Void
    private let onSelectAll: @MainActor () -> Void
    private let onCopySelection: @MainActor () -> Void

    public init(
        canSelectAll: Bool,
        canCopySelection: Bool = false,
        onEmptyClick: @escaping @MainActor () -> Void,
        onMarqueeStart: @escaping @MainActor () -> Void,
        onMarqueeChange: @escaping @MainActor (CGPoint, CGPoint, MacGridSelectionModifier) -> Void,
        onMarqueeEnd: @escaping @MainActor () -> Void,
        onSelectAll: @escaping @MainActor () -> Void,
        onCopySelection: @escaping @MainActor () -> Void = {}
    ) {
        self.canSelectAll = canSelectAll
        self.canCopySelection = canCopySelection
        self.onEmptyClick = onEmptyClick
        self.onMarqueeStart = onMarqueeStart
        self.onMarqueeChange = onMarqueeChange
        self.onMarqueeEnd = onMarqueeEnd
        self.onSelectAll = onSelectAll
        self.onCopySelection = onCopySelection
    }

    public var body: some View {
        MacGridMarqueeRepresentable(
            canSelectAll: canSelectAll,
            canCopySelection: canCopySelection,
            onEmptyClick: onEmptyClick,
            onMarqueeStart: onMarqueeStart,
            onMarqueeChange: onMarqueeChange,
            onMarqueeEnd: onMarqueeEnd,
            onSelectAll: onSelectAll,
            onCopySelection: onCopySelection
        )
    }
}

@MainActor
private final class MacGridActiveBackdropRegistry {
    static let shared = MacGridActiveBackdropRegistry()

    private struct Entry {
        let id: ObjectIdentifier
        weak var view: MacGridMarqueeBackdropNSView?
    }

    private var entries = [Entry]()

    func register(_ view: MacGridMarqueeBackdropNSView) {
        let id = ObjectIdentifier(view)
        entries.removeAll(where: { $0.view == nil || $0.id == id })
        entries.append(Entry(id: id, view: view))
    }

    func unregister(_ view: MacGridMarqueeBackdropNSView) {
        let id = ObjectIdentifier(view)
        entries.removeAll(where: { $0.view == nil || $0.id == id })
    }

    func activeBackdropInKeyWindow() -> MacGridMarqueeBackdropNSView? {
        entries.removeAll(where: { $0.view == nil })
        guard let keyWindow = NSApp.keyWindow else { return nil }
        return entries.reversed().compactMap(\.view).first { view in
            view.window === keyWindow
                && !view.isHiddenOrHasHiddenAncestor
                && !view.visibleRect.isEmpty
        }
    }
}

private struct MacGridMarqueeRepresentable: NSViewRepresentable {
    let canSelectAll: Bool
    let canCopySelection: Bool
    let onEmptyClick: @MainActor () -> Void
    let onMarqueeStart: @MainActor () -> Void
    let onMarqueeChange: @MainActor (CGPoint, CGPoint, MacGridSelectionModifier) -> Void
    let onMarqueeEnd: @MainActor () -> Void
    let onSelectAll: @MainActor () -> Void
    let onCopySelection: @MainActor () -> Void

    func makeNSView(context: Context) -> MacGridMarqueeBackdropNSView {
        let view = MacGridMarqueeBackdropNSView()
        update(view)
        return view
    }

    func updateNSView(_ nsView: MacGridMarqueeBackdropNSView, context: Context) {
        update(nsView)
    }

    static func dismantleNSView(_ nsView: MacGridMarqueeBackdropNSView, coordinator: ()) {
        MacGridActiveBackdropRegistry.shared.unregister(nsView)
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        nsView: MacGridMarqueeBackdropNSView,
        context: Context
    ) -> CGSize? {
        CGSize(
            width: proposal.width ?? 0,
            height: proposal.height ?? 0
        )
    }

    private func update(_ view: MacGridMarqueeBackdropNSView) {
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

package final class MacGridMarqueeBackdropNSView: NSView, NSUserInterfaceValidations {
    package static let dragThreshold: CGFloat = 4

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

    override package var isFlipped: Bool { true }
    override package var acceptsFirstResponder: Bool { true }

    override package func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override package func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil {
            MacGridActiveBackdropRegistry.shared.register(self)
        } else {
            MacGridActiveBackdropRegistry.shared.unregister(self)
        }
    }

    override package func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
        dragOrigin = convert(event.locationInWindow, from: nil)
        dragModifier = MacGridSelectionPlatform.selectionModifier(for: event.modifierFlags)
        didStartMarquee = false
    }

    override package func mouseDragged(with event: NSEvent) {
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

    override package func mouseUp(with event: NSEvent) {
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

    override package func cancelOperation(_ sender: Any?) {
        if didStartMarquee {
            dragOrigin = nil
            dragModifier = .none
            didStartMarquee = false
            onMarqueeEnd?()
        } else {
            onEmptyClick?()
        }
    }

    @objc override package func selectAll(_ sender: Any?) {
        guard canSelectAll else { return }
        onSelectAll?()
    }

    @objc package func copy(_ sender: Any?) {
        guard canCopySelection else { return }
        onCopySelection?()
    }

    package func validateUserInterfaceItem(_ item: any NSValidatedUserInterfaceItem) -> Bool {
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
