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
        #expect(TagSuggestionView.Source.searchField.rowStyle(in: .automatic) == .inline)
    }

    @Test(arguments: [SearchSuggestionsPlacement.menu, .content, .automatic])
    func aFormFieldKeepsItsRowsInline(placement: SearchSuggestionsPlacement) {
        #expect(TagSuggestionView.Source.multilineField.rowStyle(in: placement) == .inline)
    }
}
