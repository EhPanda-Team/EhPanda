import AppModels
import ComposableArchitecture
import Foundation
@testable import SettingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct FilterRulesKeyboardDeleteTests {
    @Test
    func focusedRuleDeleteShortcutStaysOutOfTheAccessibilityTree() async throws {
        let first = try #require(SiteFilterRule(kind: .tag, value: "female:catgirl"))
        let second = try #require(SiteFilterRule(kind: .uploader, value: "test_uploader"))
        try await Self.withStore(rules: [first, second]) { store in
            let view = NavigationStack {
                FilterRulesView(store: store)
            }
            .environment(\.locale, Locale(identifier: "en_US"))

            try await HostedView.withRoot(of: view, size: HostedView.sceneSize()) { root in
                store.send(.editTapped(id: first.id))
                store.send(.editor(.dismiss))
                #expect(store.focusRequest == .rule(first.id))
                let handled = try await Self.wait(until: { store.focusRequest == nil })
                #expect(handled)
                try await Task.sleep(for: .milliseconds(100))

                let elements = AccessibilityElements.elements(under: root)
                let labels = elements.compactMap(\.accessibilityLabel)
                #expect(labels.contains("Tag"))
                #expect(labels.contains("Uploader"))
                #expect(!labels.contains("Delete"))

                let tagRow = try #require(elements.first(where: { $0.accessibilityLabel == "Tag" }))
                #expect(
                    AccessibilityElements.identifier(of: tagRow)
                        == FilterRulesReducer.ruleRowIdentifier(for: first.id)
                )
                let actionNames = try AccessibilityElements.voiceOverCustomActions(of: tagRow).map(\.name)
                // SwiftUI exposes the trailing swipe action before the explicit Edit and Delete custom actions.
                #expect(actionNames == ["Delete", "Edit", "Delete"])
            }
        }
    }

    private static func withStore<Result>(
        rules: [SiteFilterRule],
        _ body: (StoreOf<FilterRulesReducer>) async throws -> Result
    ) async throws -> Result {
        try await withIsolatedAppStorage(named: "FilterRulesKeyboardDeleteTests") { defaults in
            let store = withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
            } operation: {
                @Shared(.siteFilterRules) var siteFilterRules
                $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: rules) })
                return Store(initialState: FilterRulesReducer.State(), reducer: FilterRulesReducer.init)
            }
            return try await body(store)
        }
    }

    private static func wait(until condition: () -> Bool) async throws -> Bool {
        for _ in 0..<200 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
        return condition()
    }
}
