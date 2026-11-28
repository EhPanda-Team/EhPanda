import AppModels
import ComposableArchitecture
import MyTagsClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

// What the My Tags page refuses while a move or a delete is on its way (J-6, J-8 of quick 261126-wzj). The sets are
// invented.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite(.isolatedAppStorage)
struct MyTagsInFlightTests {
    private static let glasses = MyTag(
        id: 101, name: "female:sample glasses", isWatched: true, isHidden: false, color: nil, weight: 10
    )
    private static let beard = MyTag(
        id: 102, name: "male:sample beard", isWatched: false, isHidden: true, color: nil, weight: 10
    )
    private static let artist = MyTag(
        id: 201, name: "artist:sample artist", isWatched: false, isHidden: false, color: nil, weight: 5
    )
    private static let set1 = MyTagSet(
        id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [glasses, beard]
    )
    private static let set2 = MyTagSet(id: 2, name: "Fixture Picks", isEnabled: false, color: nil, tags: [artist])

    @MainActor
    @Test
    func whileAMoveOrADeleteIsOnItsWayTheRowsTakeNoInput() async {
        for request in [MyTagsFeature.SelectedTagsRequest.move, .delete] {
            let store = makeStore(isSelecting: true, selectedTagIDs: [101], selectedTagsRequest: request)

            await store.send(.tagSelectionChanged([101, 102]))
            #expect(store.state.selectedTagIDs == [101])
        }
    }

    @MainActor
    @Test
    func oneMoveOrDeleteAtATime() async {
        let moving = makeStore(isSelecting: true, selectedTagIDs: [101], selectedTagsRequest: .move)
        #expect(!moving.state.canDeleteTags)
        await moving.send(.deleteTagsTapped)

        let deleting = makeStore(isSelecting: true, selectedTagIDs: [101], selectedTagsRequest: .delete)
        #expect(!deleting.state.canMoveTags)
        await deleting.send(.moveTagsTapped(toTagSetID: 2))
    }

    @MainActor
    private func makeStore(
        isSelecting: Bool,
        selectedTagIDs: Set<Int>,
        selectedTagsRequest: MyTagsFeature.SelectedTagsRequest?
    ) -> TestStoreOf<MyTagsFeature> {
        var state = MyTagsFeature.State()
        state.$user.withLock({ $0.myTags = MyTags(tagSets: [Self.set1, Self.set2], selectedTagSetID: 1) })
        state.isSelecting = isSelecting
        state.selectedTagIDs = selectedTagIDs
        state.selectedTagsRequest = selectedTagsRequest
        return TestStore(initialState: state, reducer: MyTagsFeature.init) {
            $0.myTagsClient = .unimplemented
        }
    }
}
