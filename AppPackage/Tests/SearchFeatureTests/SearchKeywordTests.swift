import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import GalleryClient
import NetworkingFeature
import SearchFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SearchKeywordTests {
    @MainActor
    @Test
    func submittingEditedTextRequestsTheNewKeyword() async {
        let requests = LockIsolated<[String]>([])
        let store = TestStore(
            initialState: SearchReducer.State(keyword: "alpha"),
            reducer: SearchReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.galleryClient.fetchSearchGalleries = { _, keyword, _ in
                requests.withValue({ $0.append(keyword) })
                return GalleriesResult(pageNumber: PageNumber(), galleries: [.preview])
            }
        }
        store.exhaustivity = .off(showSkippedAssertions: false)

        await store.send(.binding(.set(\.keyword, "")))
        await store.send(.binding(.set(\.keyword, "beta")))
        await store.send(.fetchGalleries())
        await store.receive(\.fetchGalleriesDone)
        await store.finish()

        #expect(requests.value == ["beta"])
    }
}
