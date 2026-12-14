import SwiftUI
import Testing
import TestingSupport

@testable import QuickSearchFeature

// Each case builds a state, whose `@Shared(.savedSearches)` reads its own app storage, so the suite runs in parallel.
@Suite(.isolatedAppStorage)
struct QuickSearchListEditingTests {
    #if !os(macOS)
    /// The list animates on every `EditMode`, `.transient` (a row's swipe actions are open) included: its animation
    /// value tells all three modes apart, which a flag for `.active` alone does not.
    @Test
    func theListAnimationValueTellsEveryEditModeApart() {
        var state = QuickSearchReducer.State()
        var values: [EditMode] = []
        for mode in [EditMode.inactive, .transient, .active] {
            state.listEditMode = mode
            values.append(state.listEditAnimationValue)
        }
        #expect(values == [.inactive, .transient, .active])
        #expect(Set(values).count == 3)
    }

    @Test
    func openingARowsSwipeActionsChangesTheListAnimationValue() {
        var state = QuickSearchReducer.State()
        let before = state.listEditAnimationValue
        state.listEditMode = .transient
        #expect(state.listEditAnimationValue != before)
        // The list is not being edited then, so the rows keep their hover and arrow.
        #expect(!state.isListEditing)
    }
    #else
    @Test
    func theListAnimationValueFollowsTheEditingFlag() {
        var state = QuickSearchReducer.State()
        #expect(state.listEditAnimationValue == false)
        state.isListEditing = true
        #expect(state.listEditAnimationValue)
    }
    #endif
}
