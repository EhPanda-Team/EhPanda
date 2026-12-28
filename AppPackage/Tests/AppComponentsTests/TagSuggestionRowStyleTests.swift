@testable import AppComponents
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct TagSuggestionRowStyleTests {
    @Test
    func aSearchFieldFollowsThePlacementTheSystemChose() {
        #expect(TagSuggestionView.Source.searchField.rowStyle(in: .menu) == .menu)
        #expect(TagSuggestionView.Source.searchField.rowStyle(in: .content) == .inline)
        #if os(macOS)
        #expect(TagSuggestionView.Source.searchField.rowStyle(in: .automatic) == .menu)
        #else
        #expect(TagSuggestionView.Source.searchField.rowStyle(in: .automatic) == .inline)
        #endif
    }

    @Test(arguments: [SearchSuggestionsPlacement.menu, .content, .automatic])
    func aFormFieldKeepsItsRowsInline(placement: SearchSuggestionsPlacement) {
        #expect(TagSuggestionView.Source.multilineField.rowStyle(in: placement) == .inline)
    }
}
