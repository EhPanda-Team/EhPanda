import AnalyticsClient
import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import GalleryFeature
import MyTagEditor
import MyTagsClient
import Resources
import Sharing
import Testing
import TestingSupport

// A tag's My Tags items on the gallery page (port of PR 462 item 10, design approved 2026-11-22): Add to My Tags opens
// Add Tag for the tag set last chosen, Edit in My Tags opens Edit Tag for a tag that set holds, Remove from My Tags
// removes the tag from that set at once. The tags and sets are invented.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite(.isolatedAppStorage)
struct GalleryMyTagsTests {
    private static let refusal = "No matching tag found"
    private static let glasses = MyTag(
        id: 101, name: "female:sample glasses", isWatched: true, isHidden: false, color: nil, weight: 10
    )
    private static let navy = SiteColor(red: 0x1F, green: 0x3A, blue: 0x93)
    private static let tinted = MyTag(
        id: 102, name: "artist:sample artist", isWatched: false, isHidden: true, color: navy, weight: -25
    )
    private static let set1 = MyTagSet(id: 1, name: "Tagset #1", isEnabled: true, color: nil, tags: [glasses])
    private static let set2 = MyTagSet(id: 2, name: "Fixture Picks", isEnabled: false, color: nil, tags: [glasses])
    private static let set3 = MyTagSet(id: 3, name: "Hidden Picks", isEnabled: true, color: nil, tags: [tinted])
    private static let apikey = "0123456789abcdef"

    @MainActor
    @Test
    func addToMyTagsOpensAddTagForTheLastChosenSetWithTheTagFilledIn() async throws {
        let store = makeStore(myTags: MyTags(tagSets: [Self.set1, Self.set2], selectedTagSetID: 2))
        store.exhaustivity = .off

        await store.send(.addTagToMyTagsTapped(name: "artist:sample artist"))
        let editor = try #require(store.state.destination?.myTagEditor)
        #expect(editor.name == "artist:sample artist")
        #expect(!editor.isNameEditable)
        #expect(editor.tagSetID == 2)
        // A new tag starts Normal (owner decision, 2026-11-26).
        #expect(editor.kind == .flagged)
    }

    @MainActor
    @Test
    func nothingCachedOpensNothingAndAnAddedTagSaysSo() async {
        let empty = makeStore(myTags: nil)
        await empty.send(.addTagToMyTagsTapped(name: "artist:sample artist"))

        let store = makeStore(myTags: MyTags(tagSets: [Self.set1]))
        store.exhaustivity = .off
        await store.send(.addTagToMyTagsTapped(name: "artist:sample artist"))
        await store.send(.destination(.presented(.myTagEditor(.delegate(.saved)))))
        #expect(store.state.toast == .success(caption: .myTagsAdded))
    }

    @MainActor
    @Test
    func editInMyTagsOpensEditTagForTheTagWithItsOwnValuesAndThisPagesCredentials() async throws {
        let store = makeStore(myTags: MyTags(tagSets: [Self.set1, Self.set3], selectedTagSetID: 3))
        store.exhaustivity = .off

        await store.send(.editTagInMyTagsTapped(tagID: 102))
        let editor = try #require(store.state.destination?.myTagEditor)
        #expect(editor.mode == .edit(Self.tinted, apiuid: 1234567, apikey: Self.apikey))
        #expect(!editor.isAdding)
        #expect(!editor.isNameEditable)
        #expect(editor.name == "artist:sample artist")
        #expect(editor.tagSetID == 3)
        #expect(editor.kind == .hidden)
        #expect(editor.color == Self.navy)
        #expect(editor.weight == -25)
    }

    @MainActor
    @Test
    func editInMyTagsOpensNothingWithoutTheSetTheTagOrTheCredentials() async {
        let withoutCache = makeStore(myTags: nil)
        await withoutCache.send(.editTagInMyTagsTapped(tagID: 101))

        // The tag is in another set than the one last chosen.
        let otherSet = makeStore(myTags: MyTags(tagSets: [Self.set1, Self.set3], selectedTagSetID: 3))
        await otherSet.send(.editTagInMyTagsTapped(tagID: 101))

        let withoutKey = makeStore(myTags: MyTags(tagSets: [Self.set1]), apiKey: "")
        await withoutKey.send(.editTagInMyTagsTapped(tagID: 101))

        let signedOut = makeStore(myTags: MyTags(tagSets: [Self.set1]), memberID: "")
        await signedOut.send(.editTagInMyTagsTapped(tagID: 101))
    }

    @MainActor
    @Test
    func anAcceptedEditFromGalleryUpdatesTheCachedTagAndShowsNoAddedToast() async {
        let calls = LockIsolated<[String]>([])
        var edited = Self.tinted
        edited.color = nil
        edited.weight = 40
        let store = makeStore(myTags: MyTags(tagSets: [Self.set1, Self.set3], selectedTagSetID: 3)) {
            $0.updateTag = { (host: GalleryHost, apiuid: Int, apikey: String, tag: MyTag) async throws(AppError) in
                calls.withValue({ $0.append("\(host.rawValue) \(apiuid) \(apikey) \(tag.id) \(tag.weight)") })
                return .accepted
            }
        }
        store.exhaustivity = .off

        await store.send(.editTagInMyTagsTapped(tagID: 102))
        await store.send(.destination(.presented(.myTagEditor(.binding(.set(\.weight, 40))))))
        await store.send(.destination(.presented(.myTagEditor(.binding(.set(\.color, nil))))))
        await store.send(.destination(.presented(.myTagEditor(.confirmTapped))))
        await store.receive(\.destination.presented.myTagEditor.delegate.saved)
        await store.finish()

        #expect(calls.value == ["E-Hentai 1234567 \(Self.apikey) 102 40"])
        // The chip reads the cache, which the editor wrote.
        let expected = MyTagSet(id: 3, name: "Hidden Picks", isEnabled: true, color: nil, tags: [edited])
        #expect(store.state.user.myTags == MyTags(tagSets: [Self.set1, expected], selectedTagSetID: 3))
        #expect(store.state.toast == nil)
    }

    @MainActor
    @Test
    func removingRemovesTheTagFromTheLastChosenSetAtOnce() async {
        let calls = LockIsolated<[String]>([])
        let emptied = MyTagSet(id: 2, name: "Fixture Picks", isEnabled: false, color: nil, tags: [])
        let store = makeStore(myTags: MyTags(tagSets: [Self.set1, Self.set2], selectedTagSetID: 2)) {
            $0.removeTags = { (host: GalleryHost, tagIDs: [Int], tagSetID: Int) async throws(AppError) in
                calls.withValue({ $0.append("\(host.rawValue) \(tagIDs) \(tagSetID)") })
                return Self.page(emptied)
            }
        }

        await store.send(.removeTagFromMyTags(tagID: 101))
        await store.receive(\.removeTagFromMyTagsDone.success) {
            $0.$user.withLock({ $0.myTags = MyTags(tagSets: [Self.set1, emptied], selectedTagSetID: 2) })
            $0.toast = .success(caption: .RLocalizable.myTagsRemoved)
        }
        #expect(calls.value == ["E-Hentai [101] 2"])
    }

    @MainActor
    @Test
    func aRefusedRemoveTakesThePageAndShowsTheAlert() async {
        let store = makeStore(myTags: MyTags(tagSets: [Self.set1])) {
            $0.removeTags = { (_: GalleryHost, _: [Int], _: Int) async throws(AppError) in
                Self.page(Self.set1, message: Self.refusal)
            }
        }

        await store.send(.removeTagFromMyTags(tagID: 101))
        await store.receive(\.removeTagFromMyTagsDone.success) {
            $0.$user.withLock({ $0.myTags = MyTags(tagSets: [Self.set1]) })
            $0.alert = .failure(title: .RLocalizable.myTagsRemoveFailed, message: Self.refusal)
        }
    }

    @MainActor
    @Test
    func aFailedRemoveLeavesTheCacheAndShowsTheAlert() async {
        let store = makeStore(myTags: MyTags(tagSets: [Self.set1])) {
            $0.removeTags = { (_: GalleryHost, _: [Int], _: Int) async throws(AppError) -> MyTagsPage in
                throw .networkingFailed
            }
        }

        await store.send(.removeTagFromMyTags(tagID: 101))
        await store.receive(\.removeTagFromMyTagsDone.failure) {
            $0.alert = .failure(
                title: .RLocalizable.myTagsRemoveFailed, message: AppError.networkingFailed.alertText
            )
        }
    }

    @MainActor
    private func makeStore(
        myTags: MyTags?,
        apiKey: String = GalleryMyTagsTests.apikey,
        memberID: String = "1234567",
        client: (inout MyTagsClient) -> Void = { _ in }
    ) -> TestStoreOf<GalleryReducer> {
        var myTagsClient = MyTagsClient.unimplemented
        client(&myTagsClient)
        var state = GalleryReducer.State(
            gallery: Gallery(
                gid: "42", token: "abc123", title: "Seed", rating: 4.5, tags: [],
                category: .doujinshi, pageCount: 30, postedDate: .init(timeIntervalSince1970: 0),
                coverURL: nil, galleryURL: .mock
            )
        )
        state.apiKey = apiKey
        state.$user.withLock({ $0.myTags = myTags })
        return TestStore(initialState: state, reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .testing(memberID: memberID)
            $0.myTagsClient = myTagsClient
        }
    }

    private static func page(_ tagSet: MyTagSet, message: String? = nil) -> MyTagsPage {
        MyTagsPage(tagSet: tagSet, tagSetIDs: [1, 2], apiuid: 1234567, apikey: "0123456789abcdef", message: message)
    }
}
