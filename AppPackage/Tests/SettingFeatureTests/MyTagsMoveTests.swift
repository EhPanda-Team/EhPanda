import AppComponents
import AppModels
import ComposableArchitecture
import Foundation
import MyTagsClient
import Resources
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

// Move on the My Tags page (J-3, J-5, J-6 of quick 261126-wzj), and the read of the target set after it (G-1). The
// sets are invented.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite(.isolatedAppStorage)
struct MyTagsMoveTests {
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
    func moveWaitsForASelectionAndAnotherSet() async {
        let nothing = makeStore(isSelecting: true)
        #expect(!nothing.state.canMoveTags)
        await nothing.send(.moveTagsTapped(toTagSetID: 2))

        let selected = makeStore(isSelecting: true, selectedTagIDs: [101])
        #expect(selected.state.canMoveTags)
        await selected.send(.moveTagsTapped(toTagSetID: 1))
        await selected.send(.moveTagsTapped(toTagSetID: 9))

        let alone = makeStore(
            myTags: MyTags(tagSets: [Self.set1], selectedTagSetID: 1), isSelecting: true, selectedTagIDs: [101]
        )
        #expect(!alone.state.canMoveTags)
    }

    @MainActor
    @Test
    func theMoveMenuListsEveryOtherSetWithTheCountItsPickerListed() async {
        let answer = Self.page(Self.set1, tagCounts: [1: 3, 2: 6, 3: 2])
        let store = makeStore {
            $0.fetchTagSet = { (_: GalleryHost, _: Int) async throws(AppError) in answer }
        }
        #expect(store.state.moveTargets.map(\.id) == [2, 3])
        #expect(store.state.moveTargets.map(\.tagCount) == [1, 0])

        await store.send(.refresh)
        await store.receive(\.fetchTagSetDone.success) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
        }

        #expect(store.state.moveTargets.map(\.tagCount) == [6, 2])
    }

    @MainActor
    @Test
    func aMoveSendsTheSelectedTagsInThePagesOrderAndEndsSelectMode() async {
        let calls = LockIsolated<[String]>([])
        let reads = LockIsolated<[String]>([])
        let answer = Self.page(
            MyTagSet(id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [Self.beard]),
            tagCounts: [1: 1, 2: 3]
        )
        let target = Self.page(
            MyTagSet(id: 2, name: "Fixture Picks", isEnabled: false, color: nil, tags: [
                Self.artist, Self.glasses, Self.series
            ]),
            tagCounts: [1: 1, 2: 3, 3: 0]
        )
        let store = makeStore(isSelecting: true, selectedTagIDs: [103, 101]) {
            $0.moveTags = { (host: GalleryHost, tagIDs: [Int], tagSetID: Int, target: Int) async throws(AppError) in
                calls.withValue({ $0.append("\(host.rawValue) \(tagIDs) \(tagSetID) \(target)") })
                return answer
            }
            $0.fetchTagSet = { (host: GalleryHost, tagSetID: Int) async throws(AppError) in
                reads.withValue({ $0.append("\(host.rawValue) \(tagSetID)") })
                return target
            }
        }
        let host = store.state.setting.galleryHost.rawValue
        let cacheAfterTheTargetRead = store.state.user.myTags?.applying(answer).applying(target)

        await store.send(.moveTagsTapped(toTagSetID: 2)) {
            $0.selectedTagsRequest = .move
        }
        // The stubbed read answers at once, so its action is reduced before the move's answer is asserted, and the
        // shared cache is compared against its live value, the target page's too: that one assertion states both
        // writes, and the received read below changes nothing the test has not already asserted.
        await store.receive(\.moveTagsDone) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = cacheAfterTheTargetRead })
            $0.selectedTagsRequest = nil
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
        await store.receive(\.moveTargetFetched.success)

        #expect(calls.value == ["\(host) [101, 103] 1 2"])
        #expect(reads.value == ["\(host) 2"])
        #expect(store.state.selectedTagSetID == 1)
        #expect(store.state.loadingState == .idle)
        let moved = store.state.user.myTags?.tagSets.first(where: { $0.id == 2 })
        #expect(moved?.tags.map(\.id) == [201, 101, 103])
    }

    @MainActor
    @Test
    func aFailedReadOfTheTargetSetAfterAMoveChangesNothing() async {
        let answer = Self.page(
            MyTagSet(id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [Self.beard]),
            tagCounts: [1: 1, 2: 3]
        )
        let store = makeStore(isSelecting: true, selectedTagIDs: [103, 101]) {
            $0.moveTags = { (_: GalleryHost, _: [Int], _: Int, _: Int) async throws(AppError) in answer }
            $0.fetchTagSet = { (_: GalleryHost, _: Int) async throws(AppError) -> MyTagsPage in
                throw .networkingFailed
            }
        }

        await store.send(.moveTagsTapped(toTagSetID: 2)) {
            $0.selectedTagsRequest = .move
        }
        await store.receive(\.moveTagsDone) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
            $0.selectedTagsRequest = nil
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
        let afterTheMove = store.state.user.myTags
        await store.receive(\.moveTargetFetched.failure)

        #expect(store.state.alert == nil)
        #expect(store.state.loadingState == .idle)
        #expect(store.state.selectedTagSetID == 1)
        #expect(store.state.user.myTags == afterTheMove)
    }

    @MainActor
    @Test
    func aRefusedMoveKeepsSelectModeAndShowsTheReasonOnMove() async {
        let answer = Self.page(Self.set1, message: Self.refusal)
        let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.moveTags = { (_: GalleryHost, _: [Int], _: Int, _: Int) async throws(AppError) in answer }
        }

        await store.send(.moveTagsTapped(toTagSetID: 2)) {
            $0.selectedTagsRequest = .move
        }
        await store.receive(\.moveTagsDone) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
            $0.selectedTagsRequest = nil
            $0.alertSource = .moveTags
            $0.alert = .failure(title: .myTagsMoveFailed, message: Self.refusal)
        }
        #expect(store.state.isSelecting)
        #expect(store.state.selectedTagIDs == [101])
    }

    @MainActor
    @Test
    func aMoveTheAnswerDoesNotShowFailsWithTheUnknownError() async {
        for answer in [Self.page(Self.set1), Self.page(Self.set2)] {
            let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
                $0.moveTags = { (_: GalleryHost, _: [Int], _: Int, _: Int) async throws(AppError) in answer }
            }

            await store.send(.moveTagsTapped(toTagSetID: 2)) {
                $0.selectedTagsRequest = .move
            }
            await store.receive(\.moveTagsDone) {
                $0.apiuid = 1234567
                $0.apikey = "0123456789abcdef"
                $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
                $0.selectedTagsRequest = nil
                $0.alertSource = .moveTags
                $0.alert = .failure(title: .myTagsMoveFailed, message: AppError.unknown.alertText)
            }
            #expect(store.state.isSelecting)
            #expect(store.state.selectedTagIDs == [101])
        }
    }

    @MainActor
    @Test
    func aFailedMoveKeepsSelectModeAndShowsTheErrorOnMove() async {
        let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.moveTags = { (_: GalleryHost, _: [Int], _: Int, _: Int) async throws(AppError) -> MyTagsPage in
                throw .networkingFailed
            }
        }

        await store.send(.moveTagsTapped(toTagSetID: 2)) {
            $0.selectedTagsRequest = .move
        }
        await store.receive(\.moveTagsDone) {
            $0.selectedTagsRequest = nil
            $0.alertSource = .moveTags
            $0.alert = .failure(title: .myTagsMoveFailed, message: AppError.networkingFailed.alertText)
        }
        #expect(store.state.isSelecting)
        #expect(store.state.selectedTagIDs == [101])
    }

    @MainActor
    @Test
    func aMoveAnsweredSignedOutShowsLogInAndEndsSelectMode() async {
        let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.moveTags = { (_: GalleryHost, _: [Int], _: Int, _: Int) async throws(AppError) -> MyTagsPage in
                throw .loginRequired
            }
        }

        await store.send(.moveTagsTapped(toTagSetID: 2)) {
            $0.selectedTagsRequest = .move
        }
        await store.receive(\.moveTagsDone) {
            $0.selectedTagsRequest = nil
            $0.loadingState = .failed(.loginRequired)
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
        #expect(store.state.alert == nil)
    }

    @MainActor
    @Test
    func whileAMoveIsOnItsWayMoveSelectAllAndDoneSendNothing() async {
        let store = makeStore(isSelecting: true, selectedTagIDs: [101], selectedTagsRequest: .move)
        #expect(!store.state.canMoveTags)

        await store.send(.moveTagsTapped(toTagSetID: 2))
        await store.send(.selectAllTapped)
        await store.send(.deselectAllTapped)
        await store.send(.selectDoneTapped)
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
        selectedTagsRequest: MyTagsReducer.SelectedTagsRequest? = nil,
        isChangingTagSets: Bool = false,
        client: (inout MyTagsClient) -> Void = { _ in }
    ) -> TestStoreOf<MyTagsReducer> {
        var myTagsClient = MyTagsClient.unimplemented
        client(&myTagsClient)
        var state = MyTagsReducer.State()
        // A cache nothing reloads: the app-storage-backed `user` can be reloaded from the suite while a test runs, and
        // what it stores leaves out `listedTagCount`, which the Move menu's counts are read from.
        state.$user = Shared(value: User())
        state.$user.withLock({ $0.myTags = myTags })
        state.isSelecting = isSelecting
        state.selectedTagIDs = selectedTagIDs
        state.selectedTagsRequest = selectedTagsRequest
        state.isChangingTagSets = isChangingTagSets
        return TestStore(initialState: state, reducer: MyTagsReducer.init) {
            $0.myTagsClient = myTagsClient
        }
    }
}
