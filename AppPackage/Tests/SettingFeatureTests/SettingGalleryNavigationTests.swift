import AppModels
import ComposableArchitecture
import GalleryFeature
@testable import SettingFeature
import Testing
import TestingSupport

// The gallery drill-down on the Settings stack (quick 261126-wzj). The gallery is the preview one.
@Suite(.isolatedAppStorage)
struct SettingGalleryNavigationTests {
    @MainActor
    @Test
    func aGalleryScreenPushesItsNextScreenOnTheSettingsStack() async throws {
        var initialState = SettingReducer.State()
        initialState.path.append(.gallery(.gallery(GalleryReducer.State(gallery: .preview))))
        let galleryID = try #require(initialState.path.ids.first)
        let store = TestStore(initialState: initialState, reducer: SettingReducer.init)
        let push = SettingReducer.Action.path(.element(
            id: galleryID,
            action: .gallery(.gallery(.delegate(.pushGalleryInfo(gallery: .preview, galleryDetail: .preview))))
        ))

        await store.send(push) {
            $0.path.append(.gallery(.galleryInfo(GalleryInfoReducer.State(gallery: .preview, galleryDetail: .preview))))
        }
        // The same request again is a push of the screen on top, which route dedupe leaves out.
        await store.send(push)
    }
}
