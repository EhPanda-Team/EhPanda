import ComposableArchitecture
import Foundation
@testable import SettingFeature
import SwiftUI
import Testing
import UIKit

@MainActor
struct FilterRuleEditorFocusTests {
    @Test
    func focusingTheFieldAgainKeepsItsFormatError() throws {
        let store = try Self.store()
        store.send(.kindChanged(.tag))
        store.send(.binding(.set(\.text, "catgirl")))
        store.send(.submitted)
        store.send(.binding(.set(\.focusedField, nil)))
        try HostedView.withRoot(of: FilterRuleEditorView(store: store), size: HostedView.sceneSize()) { root in
            defer { root.endEditing(true) }
            #expect(store.error == .invalidTag)
            let field = try #require(Self.views(in: root).lazy.compactMap({ $0 as? UITextField }).first)
            #expect(field.becomeFirstResponder())
            #expect(Self.turnRunLoop(until: { store.focusedField == .value }))
            #expect(store.text == "catgirl")
            #expect(store.error == .invalidTag)
        }
    }

    private static func store() throws -> StoreOf<FilterRuleEditorReducer> {
        let defaults = try #require(UserDefaults(suiteName: "FilterRuleEditorFocusTests-\(UUID().uuidString)"))
        return withDependencies {
            $0.context = .preview
            $0.defaultAppStorage = defaults
        } operation: {
            Store(initialState: FilterRuleEditorReducer.State(), reducer: FilterRuleEditorReducer.init)
        }
    }

    private static func turnRunLoop(until condition: () -> Bool) -> Bool {
        let deadline = Date(timeIntervalSinceNow: 10)
        while !condition(), Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        return condition()
    }

    private static func views(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap(views(in:))
    }
}
