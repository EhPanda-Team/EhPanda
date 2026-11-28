import AppModels
import ComposableArchitecture
import Foundation
import MyTagsClient
import Resources
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

// Select mode on the My Tags page (J-2 of quick 261126-wzj): entering and leaving it, toggling, Select All and
// Deselect All, and what ends it. The sets are invented.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite(.isolatedAppStorage)
struct MyTagsSelectTests {
    private static let refusal = "Sample refusal from the site"
    private static let glasses = MyTag(
        id: 101, name: "female:sample glasses", isWatched: true, isHidden: false, color: nil, weight: 10
    )
    private static let beard = MyTag(
        id: 102, name: "male:sample beard", isWatched: false, isHidden: true, color: nil, weight: 10
    )
    private static let series = MyTag(
        id: 103, name: "parody:sample series", isWatched: false, isHidden: false, color: nil, weight: -20
    )
    private static let artist = MyTag(
        id: 201, name: "artist:sample artist", isWatched: false, isHidden: false, color: nil, weight: 5
    )
    private static let set1 = MyTagSet(
        id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [glasses, beard, series]
    )
    private static let set2 = MyTagSet(id: 2, name: "Fixture Picks", isEnabled: false, color: nil, tags: [artist])
    private static let set3 = MyTagSet(id: 3, name: "Fixture Holds", isEnabled: false, color: nil, tags: [])

    @MainActor
    @Test
    func selectStartsSelectModeWithNothingSelectedAndDoneEndsIt() async {
        let store = makeStore()

        await store.send(.selectTapped) {
            $0.isSelecting = true
        }
        await store.send(.tagSelectionChanged([101])) {
            $0.selectedTagIDs = [101]
        }
        await store.send(.selectDoneTapped) {
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
    }

    @MainActor
    @Test
    func theContextMenusSelectStartsSelectModeWithItsRowSelected() async {
        let store = makeStore()

        await store.send(.selectTagTapped(Self.beard)) {
            $0.isSelecting = true
            $0.selectedTagIDs = [102]
        }
    }

    @MainActor
    @Test
    func aTapTogglesARowAndOnlyTheShownSetsTagsAreSelected() async {
        let store = makeStore(isSelecting: true)

        await store.send(.tagSelectionChanged([101, 102, 201, 999])) {
            $0.selectedTagIDs = [101, 102]
        }
        await store.send(.tagSelectionChanged([102])) {
            $0.selectedTagIDs = [102]
        }
    }

    @MainActor
    @Test
    func selectAllSelectsEveryTagAndDeselectAllNone() async {
        let store = makeStore(isSelecting: true)

        await store.send(.selectAllTapped) {
            $0.selectedTagIDs = [101, 102, 103]
        }
        #expect(store.state.areAllTagsSelected)
        await store.send(.deselectAllTapped) {
            $0.selectedTagIDs = []
        }
        #expect(!store.state.areAllTagsSelected)
    }

    @MainActor
    @Test
    func selectWaitsForTagsAndForNoTagSetChange() async {
        let empty = makeStore(myTags: MyTags(tagSets: [Self.set1, Self.set2, Self.set3], selectedTagSetID: 3))
        await empty.send(.selectTapped)

        let changing = makeStore(isChangingTagSets: true)
        await changing.send(.selectTapped)
        await changing.send(.selectTagTapped(Self.glasses))
    }

    @MainActor
    @Test
    func outsideSelectModeTheSelectionActionsChangeNothing() async {
        let store = makeStore()

        await store.send(.tagSelectionChanged([101]))
        await store.send(.selectAllTapped)
        await store.send(.deselectAllTapped)
        await store.send(.selectDoneTapped)
    }

    @MainActor
    @Test
    func anAnswerPageKeepsOnlyTheSelectedTagsItStillLists() async {
        let answer = Self.page(MyTagSet(id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [
            Self.glasses, Self.series
        ]))
        let store = makeStore(isSelecting: true, selectedTagIDs: [101, 102]) {
            $0.fetchTagSet = { (_: GalleryHost, _: Int) async throws(AppError) in answer }
        }

        await store.send(.refresh)
        await store.receive(\.fetchTagSetDone.success) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
            $0.selectedTagIDs = [101]
        }
        #expect(store.state.isSelecting)
    }

    @MainActor
    @Test
    func aReadOfEverySetOrAFailedReadEndsSelectMode() async {
        let reading = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.fetchMyTags = { (_: GalleryHost) async throws(AppError) -> MyTagsResponse in throw .networkingFailed }
        }
        await reading.send(.fetchMyTags) {
            $0.loadingState = .loading
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
        await reading.receive(\.fetchMyTagsDone.failure) {
            $0.loadingState = .failed(.networkingFailed)
        }

        let refreshing = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.fetchTagSet = { (_: GalleryHost, _: Int) async throws(AppError) -> MyTagsPage in
                throw .networkingFailed
            }
        }
        await refreshing.send(.refresh)
        await refreshing.receive(\.fetchTagSetDone.failure) {
            $0.loadingState = .failed(.networkingFailed)
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
    }

    private static func page(
        _ tagSet: MyTagSet,
        tagSetIDs: [Int] = [1, 2, 3],
        message: String? = nil,
        tagCounts: [Int: Int] = [:]
    ) -> MyTagsPage {
        MyTagsPage(
            tagSet: tagSet,
            tagSetIDs: tagSetIDs,
            apiuid: 1234567,
            apikey: "0123456789abcdef",
            message: message,
            tagCounts: tagCounts
        )
    }

    /// The page with set 1 shown, every test here starting from this one unless it gives its own cache.
    @MainActor
    private func makeStore(
        myTags: MyTags = MyTags(tagSets: [Self.set1, Self.set2, Self.set3], selectedTagSetID: 1),
        isSelecting: Bool = false,
        selectedTagIDs: Set<Int> = [],
        isChangingTagSets: Bool = false,
        client: (inout MyTagsClient) -> Void = { _ in }
    ) -> TestStoreOf<MyTagsFeature> {
        var myTagsClient = MyTagsClient.unimplemented
        client(&myTagsClient)
        var state = MyTagsFeature.State()
        state.$user.withLock({ $0.myTags = myTags })
        state.isSelecting = isSelecting
        state.selectedTagIDs = selectedTagIDs
        state.isChangingTagSets = isChangingTagSets
        return TestStore(initialState: state, reducer: MyTagsFeature.init) {
            $0.myTagsClient = myTagsClient
        }
    }
}
