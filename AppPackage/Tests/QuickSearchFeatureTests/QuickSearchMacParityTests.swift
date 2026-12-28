import AppModels
import ComposableArchitecture
import Foundation
@testable import QuickSearchFeature
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct QuickSearchMacParityTests {
    @MainActor
    @Test
    func contextMenuEditOpensEditorAndSavesChangesWithListEditingOff() async {
        let first = SavedSearch(name: "Kudo Eru", content: "kudo eru")
        let second = SavedSearch(name: "Artbook", content: "artbook full color")
        let state = QuickSearchReducer.State()
        state.$savedSearches.withLock({ $0 = [first, second] })

        let store = TestStore(initialState: state, reducer: QuickSearchReducer.init)
        store.exhaustivity = .off(showSkippedAssertions: false)

        #expect(!store.state.isListEditing)

        await store.send(.editSavedSearchButtonTapped(first))
        #expect(store.state.editingSavedSearch == first)
        #expect(store.state.editKind == .edit)

        await store.send(.binding(.set(\.editingSavedSearch.content, "kudo eru full color")))
        #expect(store.state.editingSavedSearch.content == "kudo eru full color")

        await store.send(.editSavedSearch)
        #expect(store.state.editKind == nil)
        #expect(store.state.editingSavedSearch.name.isEmpty)
        #expect(store.state.editingSavedSearch.content.isEmpty)
        #expect(store.state.savedSearches.count == 2)
        #expect(store.state.savedSearches.first?.id == first.id)
        #expect(store.state.savedSearches.first?.content == "kudo eru full color")
        #expect(!store.state.isListEditing)
    }

    @MainActor
    @Test
    func deleteConfirmationFlowDeletesTargetedRowWithListEditingOff() async {
        let first = SavedSearch(name: "Kudo Eru", content: "kudo eru")
        let second = SavedSearch(name: "Artbook", content: "artbook full color")
        let state = QuickSearchReducer.State()
        state.$savedSearches.withLock({ $0 = [first, second] })

        let store = TestStore(initialState: state, reducer: QuickSearchReducer.init)
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.deleteSavedSearchButtonTapped(first))
        #expect(store.state.pendingDeletion == first.id)
        #expect(store.state[deleteConfirmationFor: first.id].wrappedValue != nil)
        #expect(store.state[deleteConfirmationFor: first.id].wrappedValue == store.state.confirmationDialog)
        #expect(store.state[deleteConfirmationFor: second.id].wrappedValue == nil)

        await store.send(.confirmationDialog(.presented(.confirmDelete(first))))
        await store.receive(\.deleteSavedSearch)

        #expect(store.state.savedSearches == [second])
        #expect(store.state.pendingDeletion == nil)
        #expect(store.state.confirmationDialog == nil)
        #expect(!store.state.isListEditing)
    }

    @MainActor
    @Test
    func dragReorderMovesSavedSearchesWithListEditingOff() async {
        let first = SavedSearch(name: "Kudo Eru", content: "kudo eru")
        let second = SavedSearch(name: "Artbook", content: "artbook full color")
        let state = QuickSearchReducer.State()
        state.$savedSearches.withLock({ $0 = [first, second] })

        let store = TestStore(initialState: state, reducer: QuickSearchReducer.init)

        await store.send(.moveSavedSearch(source: IndexSet(integer: 0), destination: 2)) {
            $0.$savedSearches.withLock({ $0 = [second, first] })
        }
        #expect(!store.state.isListEditing)
    }
}
