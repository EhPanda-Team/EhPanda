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
/// pinned, so it never moves into an overflow menu. Where the bar is short of room, the count gives way first: it is a
/// bare number where its words would not fit (see `SelectionTitle`). Where there is not even room for the number, as at
/// the largest text size, the bar leaves the middle out, so the leading control also speaks the count. Of the controls,
/// the layout switch is the one that may move into the overflow menu.
public struct SelectionBarContent: ToolbarContent {
    private let selectedCount: Int
    private let loadedCount: Int
    private let pageWidth: CGFloat
    private let areAllSelected: Bool
    private let layout: Binding<GalleryListDisplayMode>
    private let isDisabled: Bool
    private let isLayoutSwitchDisabled: Bool
    private let toggleSelectAll: () -> Void
    private let confirm: () -> Void

    /// - Parameters:
    ///   - selectedCount: How many galleries are chosen.
    ///   - loadedCount: How many galleries `Select All` chooses.
    ///   - pageWidth: The width of the page the bar belongs to. It decides, with the leading name, whether the count
    ///     may be in words.
    ///   - areAllSelected: `true` once every loaded gallery is chosen; the leading control then deselects them all.
    ///   - layout: The layout of the page's gallery list.
    ///   - isDisabled: `true` while an action on the selection runs, which turns every control of the bar off.
    ///   - isLayoutSwitchDisabled: `true` turns off the layout switch alone: a page does so while it asks for a
    ///     confirmation.
    ///   - toggleSelectAll: Chooses every loaded gallery, or none.
    ///   - confirm: Leaves select mode.
    public init(
        selectedCount: Int,
        loadedCount: Int,
        pageWidth: CGFloat,
        areAllSelected: Bool,
        layout: Binding<GalleryListDisplayMode>,
        isDisabled: Bool = false,
        isLayoutSwitchDisabled: Bool = false,
        toggleSelectAll: @escaping () -> Void,
        confirm: @escaping () -> Void
    ) {
        self.selectedCount = selectedCount
        self.loadedCount = loadedCount
        self.pageWidth = pageWidth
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
        ToolbarItem(id: "selectionTitle \(pageWidth)", placement: .principal) {
            SelectionTitle(
                selectedCount: selectedCount,
                loadedCount: loadedCount,
                pageWidth: pageWidth,
                areAllSelected: areAllSelected
            )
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

/// The middle of the bar: `Select Items` while nothing is chosen, then the count in words, or as a bare number where
/// the words would not fit. VoiceOver reads the words either way.
///
/// The form does not change while galleries are chosen one by one. It depends on the room in the bar, the text size and
/// the number of loaded galleries only, because what has to fit is always the widest case: every loaded gallery chosen,
/// beside the longer of the two names of the leading control.
private struct SelectionTitle: View {
    let selectedCount: Int
    let loadedCount: Int
    let pageWidth: CGFloat
    let areAllSelected: Bool

    var body: some View {
        Group {
            if selectedCount == 0 {
                Text(.RLocalizable.selectionSelectItems)
            } else {
                SelectionTitleRoom(pageWidth: pageWidth, areAllSelected: areAllSelected) {
                    ViewThatFits(in: .horizontal) {
                        SelectionCountReserve(areAllSelected: areAllSelected) {
                            Text(.RLocalizable.selectionCount(count: selectedCount))
                            Text(.RLocalizable.selectionCount(count: loadedCount))
                                .hidden()
                            leadingNames
                        }
                        Text(selectedCount, format: .number)
                            .accessibilityLabel(.RLocalizable.selectionCount(count: selectedCount))
                    }
                    Text(selectedCount, format: .number)
                        .hidden()
                    leadingNames
                }
                // Digits of one width, so that no count is wider than the count of every gallery.
                .monospacedDigit()
            }
        }
        .font(.headline)
        .lineLimit(1)
        .accessibilityAddTraits(.isHeader)
    }

    /// Both names of the leading control, unseen, for the two layouts to measure.
    private var leadingNames: some View {
        Group {
            Text(.RLocalizable.menuSelectAll)
            Text(.RLocalizable.myTagsDeselectAll)
        }
        // The font of the bar's text buttons (observed on iOS 27.3).
        .font(.body.weight(.medium))
        .hidden()
    }
}

/// Asks the bar for the room of the words only where the bar cannot leave the title out for asking. Its subviews are
/// the title, then, unseen, the bare number and the two names of the leading control.
///
/// Observed on iOS 27.3: the bar offers a middle item the room there really is, but with less than about 80 pt it
/// leaves out an item that could be wider than that, instead of offering it less. So the words are asked for only if
/// the page is wide enough to leave that much beside the longer name. Otherwise every question is answered with the
/// number's width, which the bar keeps, and the title offered that width shows the number.
///
/// The words are asked for at one width whichever name the leading control shows: the bar did not measure the middle
/// again when the name changed and the words needed more (also observed).
private struct SelectionTitleRoom: Layout {
    let pageWidth: CGFloat
    let areAllSelected: Bool

    /// What the bar keeps for itself beside the leading name: its margins and gaps, the padding of the leading button
    /// and the two trailing buttons. Rounded up, so the room worked out from it is never more than the room there is.
    private static let barChrome: CGFloat = 196
    private static let roomThatKeepsAnyItem: CGFloat = 80

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard subviews.count > 3, let title = subviews.first else { return .zero }
        let number = subviews[subviews.index(after: subviews.startIndex)].sizeThatFits(.unspecified)
        let names = subviews.dropFirst(2).map({ $0.sizeThatFits(.unspecified).width })
        let longerName = names.max() ?? 0
        guard pageWidth - longerName - Self.barChrome >= Self.roomThatKeepsAnyItem else { return number }
        // What the words need now: their own width, and the difference to the longer name while the shorter one shows.
        let words = title.sizeThatFits(.unspecified)
        let shownName = (areAllSelected ? names.last : names.first) ?? 0
        // Rounded up, as the words are, so that a rounding of the slot never costs them their room.
        let asked = (words.width + shownName - (names.min() ?? 0)).rounded(.up)
        let offered = proposal.width ?? asked
        return offered < words.width ? number : CGSize(width: min(offered, asked), height: words.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(
                at: CGPoint(x: bounds.midX, y: bounds.midY),
                anchor: .center,
                proposal: ProposedViewSize(bounds.size)
            )
        }
    }
}

/// The count in words, as wide as it can ever need to be. Its subviews are the count shown, the count of every loaded
/// gallery, `Select All` and `Deselect All`; only the first is seen.
private struct SelectionCountReserve: Layout {
    let areAllSelected: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map({ $0.sizeThatFits(.unspecified) })
        let counts = sizes.prefix(2)
        let names = sizes.dropFirst(2).map(\.width)
        guard let shown = counts.first, let everyGallery = counts.last else { return .zero }
        // The leading control takes its room from the middle. With its shorter name showing, the difference to the
        // longer one is kept free here.
        let shownName = (areAllSelected ? names.last : names.first) ?? 0
        let spare = (names.max() ?? 0) - shownName
        return CGSize(width: max(shown.width, everyGallery.width + spare).rounded(.up), height: shown.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            subview.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified)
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
