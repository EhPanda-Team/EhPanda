@testable import AppComponents
import AppModels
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

    @MainActor
    @Test
    func searchCompletionLabelHighlightsWithAccentColorAndHasNoLinks() {
        let translation = TagTranslation(
            namespace: .group,
            key: "musukichi",
            value: "むすきち"
        )
        let suggestion = translation.getSuggestion(
            keyword: "musu",
            originalKeyword: "group:musu",
            matchesNamespace: true
        )

        let label = TagSuggestionView.searchCompletionLabel(for: suggestion, showsImages: false)
        #expect(String(label.characters) == "むすきち\ngroup:musukichi")
        #expect(label.runs.allSatisfy({ $0.link == nil }))

        let highlighted = label.runs
            .filter({ $0.foregroundColor == .accentColor })
            .map({ String(label[$0.range].characters) })
        #expect(highlighted == ["group", "musu"])
    }
}
