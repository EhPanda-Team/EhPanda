public import SwiftUI

extension View {
    /// The top of the gallery list on a page that takes its search field away while selecting
    /// (`selectionSearchable`). Put it on the list itself, with the same condition as that modifier's `isHidden`.
    ///
    /// Without the field, the list starts 10 pt below the bar, where the board starts the first card and the grid's
    /// first tile; an inset grouped list would otherwise fall back to its own, wider top margin, and the grid, which
    /// has none, would start right at the bar. A scrolled list keeps its rows where they are.
    ///
    /// A list that rests at its top while the field is away gets the field back open, so the page looks as it did
    /// before. Left alone, the returning field arrives collapsed and the first row rests under the bar.
    /// - Parameters:
    ///   - isSearchHidden: `false` leaves the system's margin, which already fits under a search field.
    ///   - returnsSearchExpanded: Set for `selectionSearchable`'s `isExpanded`.
    public func selectionListTop(isSearchHidden: Bool, returnsSearchExpanded: Binding<Bool>) -> some View {
        modifier(SelectionListTop(isSearchHidden: isSearchHidden, returnsSearchExpanded: returnsSearchExpanded))
    }
}

private struct SelectionListTop: ViewModifier {
    @State private var isAtTop = true

    let isSearchHidden: Bool
    @Binding var returnsSearchExpanded: Bool

    func body(content: Content) -> some View {
        content
            .contentMargins(.top, isSearchHidden ? 10 : nil, for: .scrollContent)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                // At rest at the top the offset is minus the inset; half a point covers rounding.
                geometry.contentOffset.y + geometry.contentInsets.top < 0.5
            } action: { _, isAtTop in
                self.isAtTop = isAtTop
                if isSearchHidden {
                    returnsSearchExpanded = isAtTop
                }
            }
            .onChange(of: isSearchHidden) { _, isSearchHidden in
                if isSearchHidden {
                    returnsSearchExpanded = isAtTop
                }
            }
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentInsets.top) { oldInset, newInset in
                // The returned field has made its room, so it may collapse under a scroll from here on.
                if !isSearchHidden, newInset > oldInset {
                    returnsSearchExpanded = false
                }
            }
    }
}
