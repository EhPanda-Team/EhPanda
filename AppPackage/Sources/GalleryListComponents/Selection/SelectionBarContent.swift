#if os(iOS)
public import AppModels
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// The bar of select mode on a gallery page: `Select All` (or `Deselect All`) at the leading edge, the count in the
/// middle, then the layout switch and the confirm button at the trailing edge.
///
/// The controls are the system's bar items, so the system limits their text as in the normal bar. The confirm button is
/// pinned, so it never moves into an overflow menu. Where the bar is short of room, the count gives way first: in a
/// 375 pt window at the largest text size the bar leaves it out (observed on iOS 27.3), so the leading control also
/// speaks it. Of the controls, the layout switch is the one that may move into the overflow menu.
public struct SelectionBarContent: ToolbarContent {
    private let selectedCount: Int
    private let emptyTitle: LocalizedStringResource
    private let areAllSelected: Bool
    private let layout: Binding<GalleryListDisplayMode>
    private let isDisabled: Bool
    private let isLayoutSwitchDisabled: Bool
    private let toggleSelectAll: () -> Void
    private let confirm: () -> Void

    /// - Parameters:
    ///   - selectedCount: How many galleries are chosen.
    ///   - emptyTitle: What the middle says while none is.
    ///   - areAllSelected: `true` once every loaded gallery is chosen; the leading control then deselects them all.
    ///   - layout: The layout of the page's gallery list.
    ///   - isDisabled: `true` while an action on the selection runs, which turns every control of the bar off.
    ///   - isLayoutSwitchDisabled: `true` turns off the layout switch alone: a page does so while it asks for a
    ///     confirmation.
    ///   - toggleSelectAll: Chooses every loaded gallery, or none.
    ///   - confirm: Leaves select mode.
    public init(
        selectedCount: Int,
        emptyTitle: LocalizedStringResource,
        areAllSelected: Bool,
        layout: Binding<GalleryListDisplayMode>,
        isDisabled: Bool = false,
        isLayoutSwitchDisabled: Bool = false,
        toggleSelectAll: @escaping () -> Void,
        confirm: @escaping () -> Void
    ) {
        self.selectedCount = selectedCount
        self.emptyTitle = emptyTitle
        self.areAllSelected = areAllSelected
        self.layout = layout
        self.isDisabled = isDisabled
        self.isLayoutSwitchDisabled = isLayoutSwitchDisabled
        self.toggleSelectAll = toggleSelectAll
        self.confirm = confirm
    }

    private var selectAllTitle: LocalizedStringResource {
        areAllSelected ? .RLocalizable.myTagsDeselectAll : .RLocalizable.menuSelectAll
    }

    public var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button(selectAllTitle, action: toggleSelectAll)
                // The bar may leave the count out, so VoiceOver reads it here too.
                .accessibilityValue(.RLocalizable.selectionCount(count: selectedCount), isEnabled: selectedCount > 0)
                .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionSelectAll)
                .disabled(isDisabled)
        }
        // Above the layout switch, so that the switch moves into the overflow menu before the leading text does.
        .visibilityPriority(ToolbarItemVisibilityPriority(higherThan: .high))
        ToolbarItem(placement: .principal) {
            Text(selectedCount == 0 ? emptyTitle : .RLocalizable.selectionCount(count: selectedCount))
                .font(.headline)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
        }
        ToolbarItem(placement: .topBarTrailing) {
            SelectionLayoutSwitch(layout: layout)
                .disabled(isDisabled || isLayoutSwitchDisabled)
        }
        .visibilityPriority(.high)
        // The only item pinned here. On iOS 27.3 the bar showed just the first of two items placed in this slot, as two
        // items and as one group alike (observed, not documented).
        ToolbarItem(placement: .topBarPinnedTrailing) {
            // The system's confirm button, a checkmark without a text label.
            Button(role: .confirm, action: confirm)
                .accessibilityLabel(.RLocalizable.accessibilityDoneSelecting)
                .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionConfirm)
                // Escape leaves select mode from a keyboard.
                .keyboardShortcut(.cancelAction)
                .disabled(isDisabled)
        }
    }
}

/// The layout switch of select mode: one tap, no menu. It shows, and names, the layout it switches to.
private struct SelectionLayoutSwitch: View {
    @Binding var layout: GalleryListDisplayMode

    var body: some View {
        Button {
            layout = layout == .row ? .grid : .row
        } label: {
            Label(
                layout == .row ? .RLocalizable.accessibilitySwitchToGrid : .RLocalizable.accessibilitySwitchToList,
                systemSymbol: layout == .row ? .squareGrid2x2 : .listBullet
            )
            .labelStyle(.iconOnly)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionLayoutSwitch)
    }
}
#endif
