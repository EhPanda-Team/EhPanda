import AppTools
public import SwiftUI

extension View {
    /// The drawer search field of a page with select mode.
    ///
    /// Outside macOS the field belongs to a view of its own over the page, so taking it away never changes the page's
    /// identity: a list keeps its rows and its scroll position. The view draws nothing and lets touches through. It
    /// lies over the page because the system shows the field's suggestions where the searchable view is: behind the
    /// page they would be covered by it. `searchSuggestions` and `onSubmit(of: .search)` go after this modifier.
    /// - Parameters:
    ///   - text: The query. Hiding the field leaves it, and its results, as they are.
    ///   - isSelecting: Entering select mode closes the keyboard.
    ///   - isHidden: `true` takes the field away: the compact Library while selecting.
    ///   - isExpanded: `true` shows a returning field open; `selectionListTop` sets it for a list at its top. A field
    ///     that returns over a scrolled list is collapsed until the reader pulls down.
    public func selectionSearchable(
        text: Binding<String>, isSelecting: Bool, isHidden: Bool, isExpanded: Bool
    ) -> some View {
        modifier(SelectionSearchable(
            text: text, isSelecting: isSelecting, isHidden: isHidden, isExpanded: isExpanded
        ))
    }
}

private struct SelectionSearchable: ViewModifier {
    #if !os(macOS)
    // Held here, not by the field's view, so that it outlives a field that is being taken away.
    @FocusState private var isSearchFocused: Bool
    #endif

    @Binding var text: String
    let isSelecting: Bool
    let isHidden: Bool
    let isExpanded: Bool

    func body(content: Content) -> some View {
        #if os(macOS)
        // macOS has no select mode, and its `⌘F` binds the search focus of this view (`macFindFocusable`).
        content.searchable(text: $text, placement: .platformDrawer)
        #else
        content
            .overlay {
                if !isHidden {
                    DrawerSearchField(text: $text, isFocused: $isSearchFocused, isExpanded: isExpanded)
                }
            }
            .onChange(of: isSelecting) { _, isSelecting in
                if isSelecting {
                    isSearchFocused = false
                }
            }
        #endif
    }
}

#if !os(macOS)
/// The page's search field, as a view: it draws nothing, and the navigation bar shows the field while it is there.
private struct DrawerSearchField: View {
    @Binding var text: String
    let isFocused: FocusState<Bool>.Binding
    let isExpanded: Bool

    var body: some View {
        Color.clear
            // `.always` keeps the field open as it arrives; `.automatic` lets it collapse under a scroll again.
            .searchable(text: $text, placement: isExpanded ? .platformDrawerAlwaysVisible : .platformDrawer)
            .searchFocused(isFocused)
    }
}
#endif
