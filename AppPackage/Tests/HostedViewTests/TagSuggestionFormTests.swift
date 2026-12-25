import AppComponents
import AppModels
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct TagSuggestionFormTests {
    @Test
    func aFormCountsItsTagSuggestionsAndATapChoosesOne() throws {
        var chosen: [String] = []
        let form = Form {
            TagSuggestionView(
                tag: "sample gl",
                siteSuggestions: [
                    SiteTagSuggestion(
                        id: 9001, tag: SiteTag(namespace: .female, name: "sample glasses"), canonical: nil
                    )
                ],
                translations: [:],
                showsImages: false,
                choose: { chosen.append($0) }
            )
        }
        .environment(\.locale, Locale(identifier: "en_US"))
        try AccessibilityElements.read(of: form, size: HostedView.sceneSize()) { elements in
            #expect(elements.contains(where: { $0.accessibilityLabel == "Found 1 match." }))
            let row = try #require(elements.first(where: {
                $0.accessibilityTraits.contains(.button) && $0.accessibilityLabel?.contains("sample glasses") == true
            }))
            #expect(row.accessibilityActivate())
        }
        #expect(chosen == ["female:sample glasses"])
    }
}
