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

// Delete of the selected tags on the My Tags page (J-4, J-5, J-6 of quick 261126-wzj). The sets are invented.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite(.isolatedAppStorage)
struct MyTagsDeleteTagsTests {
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
    func deleteWaitsForASelection() async {
        let store = makeStore(isSelecting: true)
        #expect(!store.state.canDeleteTags)

        await store.send(.deleteTagsTapped)
    }

    @MainActor
    @Test
    func deleteAsksFirstWithTheCountAndTheSetsName() async {
        let store = makeStore(isSelecting: true, selectedTagIDs: [102, 101])

        await store.send(.deleteTagsTapped) {
            $0.deleteTagsDialog = Self.deleteTagsDialog(tagIDs: [101, 102])
        }
        await store.send(.deleteTagsDialog(.dismiss)) {
            $0.deleteTagsDialog = nil
        }
    }

    @MainActor
    @Test
    func aConfirmedDeleteSendsTheSelectedTagsAndEndsSelectMode() async {
        let calls = LockIsolated<[String]>([])
        let answer = Self.page(MyTagSet(id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [Self.series]))
        let store = makeStore(isSelecting: true, selectedTagIDs: [102, 101]) {
            $0.removeTags = { (host: GalleryHost, tagIDs: [Int], tagSetID: Int) async throws(AppError) in
                calls.withValue({ $0.append("\(host.rawValue) \(tagIDs) \(tagSetID)") })
                return answer
            }
        }
        let host = store.state.setting.galleryHost.rawValue

        await store.send(.deleteTagsTapped) {
            $0.deleteTagsDialog = Self.deleteTagsDialog(tagIDs: [101, 102])
        }
        await store.send(.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs: [101, 102])))) {
            $0.deleteTagsDialog = nil
            $0.selectedTagsRequest = .delete
        }
        await store.receive(\.deleteTagsDone) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
            $0.selectedTagsRequest = nil
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }

        #expect(calls.value == ["\(host) [101, 102] 1"])
    }

    @MainActor
    @Test
    func aRefusedDeleteKeepsSelectModeAndShowsTheReasonOnDelete() async {
        let answer = Self.page(Self.set1, message: Self.refusal)
        let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.removeTags = { (_: GalleryHost, _: [Int], _: Int) async throws(AppError) in answer }
        }

        await store.send(.deleteTagsTapped) {
            $0.deleteTagsDialog = Self.deleteTagsDialog(tagIDs: [101])
        }
        await store.send(.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs: [101])))) {
            $0.deleteTagsDialog = nil
            $0.selectedTagsRequest = .delete
        }
        await store.receive(\.deleteTagsDone) {
            $0.apiuid = 1234567
            $0.apikey = "0123456789abcdef"
            $0.$user.withLock({ $0.myTags = $0.myTags?.applying(answer) })
            $0.selectedTagsRequest = nil
            $0.alertSource = .deleteTags
            $0.alert = .failure(title: .myTagsDeleteTagsFailed, message: Self.refusal)
        }
        #expect(store.state.isSelecting)
        #expect(store.state.selectedTagIDs == [101])
    }

    @MainActor
    @Test
    func aFailedDeleteKeepsSelectModeAndShowsTheErrorOnDelete() async {
        let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.removeTags = { (_: GalleryHost, _: [Int], _: Int) async throws(AppError) -> MyTagsPage in
                throw .networkingFailed
            }
        }

        await store.send(.deleteTagsTapped) {
            $0.deleteTagsDialog = Self.deleteTagsDialog(tagIDs: [101])
        }
        await store.send(.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs: [101])))) {
            $0.deleteTagsDialog = nil
            $0.selectedTagsRequest = .delete
        }
        await store.receive(\.deleteTagsDone) {
            $0.selectedTagsRequest = nil
            $0.alertSource = .deleteTags
            $0.alert = .failure(title: .myTagsDeleteTagsFailed, message: AppError.networkingFailed.alertText)
        }
        #expect(store.state.isSelecting)
        #expect(store.state.selectedTagIDs == [101])
    }

    @MainActor
    @Test
    func aDeleteAnsweredSignedOutShowsLogInAndEndsSelectMode() async {
        let store = makeStore(isSelecting: true, selectedTagIDs: [101]) {
            $0.removeTags = { (_: GalleryHost, _: [Int], _: Int) async throws(AppError) -> MyTagsPage in
                throw .loginRequired
            }
        }

        await store.send(.deleteTagsTapped) {
            $0.deleteTagsDialog = Self.deleteTagsDialog(tagIDs: [101])
        }
        await store.send(.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs: [101])))) {
            $0.deleteTagsDialog = nil
            $0.selectedTagsRequest = .delete
        }
        await store.receive(\.deleteTagsDone) {
            $0.selectedTagsRequest = nil
            $0.loadingState = .failed(.loginRequired)
            $0.isSelecting = false
            $0.selectedTagIDs = []
        }
        #expect(store.state.alert == nil)
    }

    @MainActor
    @Test
    func whileADeleteIsOnItsWayDeleteAndAConfirmationSendNothing() async {
        let store = makeStore(
            isSelecting: true,
            selectedTagIDs: [101],
            selectedTagsRequest: .delete,
            deleteTagsDialog: Self.deleteTagsDialog(tagIDs: [101])
        )

        await store.send(.deleteTagsTapped)
        await store.send(.deleteTagsDialog(.presented(.delete(tagSetID: 1, tagIDs: [101])))) {
            $0.deleteTagsDialog = nil
        }
    }

    /// The Delete confirmation as J-4 specifies it, opened for set 1 ("Tagset #1").
    private static func deleteTagsDialog(tagIDs: [Int]) -> ConfirmationDialogState<MyTagsFeature.DeleteTagsDialog> {
        ConfirmationDialogState(titleVisibility: .hidden) {
            TextState(localized: .myTagsDeleteTags(count: tagIDs.count))
        } actions: {
            ButtonState(role: .destructive, action: .delete(tagSetID: 1, tagIDs: tagIDs)) {
                TextState(localized: .myTagsDeleteTags(count: tagIDs.count))
            }
            ButtonState(role: .cancel) {
                TextState(localized: .RLocalizable.cancel)
            }
        } message: {
            TextState(localized: .myTagsDeleteTagsMessage(count: tagIDs.count, "Tagset #1"))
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
        selectedTagsRequest: MyTagsFeature.SelectedTagsRequest? = nil,
        isChangingTagSets: Bool = false,
        deleteTagsDialog: ConfirmationDialogState<MyTagsFeature.DeleteTagsDialog>? = nil,
        client: (inout MyTagsClient) -> Void = { _ in }
    ) -> TestStoreOf<MyTagsFeature> {
        var myTagsClient = MyTagsClient.unimplemented
        client(&myTagsClient)
        var state = MyTagsFeature.State()
        state.$user.withLock({ $0.myTags = myTags })
        state.isSelecting = isSelecting
        state.selectedTagIDs = selectedTagIDs
        state.selectedTagsRequest = selectedTagsRequest
        state.isChangingTagSets = isChangingTagSets
        state.deleteTagsDialog = deleteTagsDialog
        return TestStore(initialState: state, reducer: MyTagsFeature.init) {
            $0.myTagsClient = myTagsClient
        }
    }
}
