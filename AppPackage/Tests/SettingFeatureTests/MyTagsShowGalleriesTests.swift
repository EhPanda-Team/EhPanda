import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import GalleryClient
import GalleryFeature
import MyTagsClient
@testable import SettingFeature
import Sharing
import Testing
import TestingSupport

// Show Galleries on the My Tags page (J-1 of quick 261126-wzj): the tag's search and its push on the Settings stack.
// The tag is invented.
//
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are main-actor-isolated.
@Suite(.isolatedAppStorage)
struct MyTagsShowGalleriesTests {
    private static let glasses = MyTag(
        id: 101, name: "female:sample glasses", isWatched: true, isHidden: false, color: nil, weight: 10
    )

    @MainActor
    @Test
    func showGalleriesAsksForTheTagsSearch() async {
        let store = TestStore(initialState: MyTagsReducer.State(), reducer: MyTagsReducer.init) {
            $0.myTagsClient = .unimplemented
        }

        await store.send(.showGalleriesTapped(Self.glasses))
        await store.receive(\.delegate.showGalleries, #"f:"sample glasses$""#)
    }

    @MainActor
    @Test
    func settingsPushesGallerySearchForTheTagOnItsStack() async throws {
        var state = SettingReducer.State()
        state.path.append(.myTags(MyTagsReducer.State()))
        let myTagsID = try #require(state.path.ids.last)
        let store = TestStore(initialState: state, reducer: SettingReducer.init) {
            $0.analyticsClient = .noop
            // The pushed search reconciles the favorite marks of what it fetched, which reads whether the user is
            // signed in.
            $0.cookieClient = .noop
            $0.galleryClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.path(.element(id: myTagsID, action: .myTags(.showGalleriesTapped(Self.glasses)))))
        await store.receive(\.path[id: myTagsID].myTags.delegate.showGalleries)

        #expect(store.state.path.count == 2)
        let id = try #require(store.state.path.ids.last)
        #expect(store.state.path[id: id]?.gallery?.gallerySearch?.keyword == #"f:"sample glasses$""#)
        await store.receive(\.path[id: id].gallery.gallerySearch.onPresented)
        await store.skipInFlightEffects(strict: false)
    }
}
