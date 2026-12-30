import AppModels
import ComposableArchitecture
import Foundation
@testable import SettingFeature
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.sceneKeyboard)
struct FilterRuleEditorFocusTests {
    @Test
    func theNewFieldIsFocusedWhenTheKindChangesToAndFromTag() async throws {
        try await Self.withStore { store in
            try await HostedView.withRoot(
                of: FilterRuleEditorView(store: store), size: HostedView.sceneSize()
            ) { root in
                defer { root.endEditing(true) }
                let opensOnText = try await Self.wait(until: {
                    Self.focusedField(in: root) is UITextView && store.focusedField == .text
                })
                #expect(opensOnText)

                store.send(.kindChanged(.tag))
                let movesToTag = try await Self.wait(until: {
                    Self.focusedField(in: root) is UITextField && store.focusedField == .tag
                })
                #expect(movesToTag)

                store.send(.kindChanged(.uploader))
                let movesToUploader = try await Self.wait(until: {
                    Self.focusedField(in: root) is UITextView && store.focusedField == .text
                })
                #expect(movesToUploader)

                store.send(.kindChanged(.namespace))
                let leavesTheField = try await Self.wait(until: {
                    Self.focusedField(in: root) == nil && store.focusedField == nil
                })
                #expect(leavesTheField)

                store.send(.kindChanged(.tag))
                let returnsToTag = try await Self.wait(until: {
                    Self.focusedField(in: root) is UITextField && store.focusedField == .tag
                })
                #expect(returnsToTag)
            }
        }
    }

    @Test
    func focusingTheFieldAgainKeepsItsFormatError() async throws {
        try await Self.withStore { store in
            store.send(.kindChanged(.tag))
            store.send(.binding(.set(\.text, "catgirl")))
            store.send(.submitted)
            store.send(.binding(.set(\.focusedField, nil)))
            try await HostedView.withRoot(
                of: FilterRuleEditorView(store: store), size: HostedView.sceneSize()
            ) { root in
                defer { root.endEditing(true) }
                #expect(store.error == .invalidTag)
                let field = try #require(Self.views(in: root).lazy.compactMap({ $0 as? UITextField }).first)
                #expect(field.becomeFirstResponder())
                let storeTookFocus = try await Self.wait(until: { store.focusedField == .tag })
                #expect(storeTookFocus)
                #expect(store.text == "catgirl")
                #expect(store.error == .invalidTag)
            }
        }
    }

    private static func withStore<Result>(
        _ body: (StoreOf<FilterRuleEditorReducer>) async throws -> Result
    ) async throws -> Result {
        try await withIsolatedAppStorage(named: "FilterRuleEditorFocusTests") { defaults in
            let store = withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
            } operation: {
                Store(initialState: FilterRuleEditorReducer.State(), reducer: FilterRuleEditorReducer.init)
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

    private static func focusedField(in root: UIView) -> UIView? {
        views(in: root).first(where: { $0.isFirstResponder && ($0 is UITextField || $0 is UITextView) })
    }

    private static func views(in view: UIView) -> [UIView] {
        [view] + view.subviews.flatMap(views(in:))
    }
}
