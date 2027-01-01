import AppModels
import ComposableArchitecture
import CookieClient
import GalleryClient
import GalleryFeature
import NetworkingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GallerySearchKeywordTests {
    @MainActor
    @Test
    func submittingEditedTextRequestsTheNewKeyword() async {
        let requests = LockIsolated<[String]>([])
        let store = TestStore(
            initialState: GallerySearchReducer.State(keyword: "alpha"),
            reducer: GallerySearchReducer.init
        ) {
            $0.cookieClient = .noop
            $0.galleryClient.fetchSearchGalleries = { _, keyword, _ in
                requests.withValue({ $0.append(keyword) })
                return GalleriesResult(pageNumber: PageNumber(), galleries: [.preview])
            }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.binding(.set(\.keyword, "beta")))
        await store.send(.fetchGalleries())
        await store.receive(\.fetchGalleriesDone)
        await store.finish()

        #expect(requests.value == ["beta"])
    }
}
