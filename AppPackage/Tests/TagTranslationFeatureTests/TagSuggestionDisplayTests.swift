import AppModels
import Foundation
import SwiftUI
@testable import TagTranslationFeature
import Testing

struct TagSuggestionDisplayTests {
    private static let translation = TagTranslation(
        namespace: .artist,
        key: "aosusuki dakuna",
        value: "青薄だくな"
    )

    @Test
    func attributedDisplayKeyHighlightsMatchesWithoutLinks() throws {
        let suggestion = Self.translation.getSuggestion(
            keyword: "usuki",
            originalKeyword: "artist:usuki",
            matchesNamespace: true
        )

        let attributed = suggestion.attributedDisplayKey()
        #expect(String(attributed.characters) == "artist:aosusuki dakuna")
        #expect(attributed.runs.allSatisfy({ $0.link == nil }))

        let highlightedSegments = attributed.runs
            .filter({ $0.foregroundColor == .accentColor })
            .map({ String(attributed[$0.range].characters) })
        #expect(highlightedSegments == ["artist", "usuki"])
    }

    @Test
    func attributedDisplayValueHighlightsMatchesWithoutLinks() throws {
        let suggestion = Self.translation.getSuggestion(
            keyword: "薄",
            originalKeyword: "薄",
            matchesNamespace: false
        )

        let attributed = suggestion.attributedDisplayValue()
        #expect(String(attributed.characters) == "青薄だくな")
        #expect(attributed.runs.allSatisfy({ $0.link == nil }))

        let highlightedSegments = attributed.runs
            .filter({ $0.foregroundColor == .accentColor })
            .map({ String(attributed[$0.range].characters) })
        #expect(highlightedSegments == ["薄"])
    }

    @Test
    func displayStringsDoNotContainMarkdownLinks() {
        let suggestion = Self.translation.getSuggestion(
            keyword: "usuki",
            originalKeyword: "artist:usuki",
            matchesNamespace: true
        )

        #expect(!suggestion.displayKey.contains("]("))
        #expect(!suggestion.displayValue.contains("]("))
    }
}
