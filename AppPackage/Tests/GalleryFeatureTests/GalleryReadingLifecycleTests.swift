import AnalyticsClient
import AppLaunchAutomationClient
import AppModels
import ComposableArchitecture
import DownloadClient
import Foundation
@testable import GalleryFeature
@testable import ReadingFeature
import Testing
import TestingSupport

// The reader's load used to be kicked off by `ReadingView.onAppear`. It is now sent by whoever
// presents the reader, in the same transition that sets the destination. Both of Detail's
// presentation paths must carry that send — an unpaired one is a reader that never resolves its
// local pages and never observes its download, i.e. a silently broken primary read flow.
// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are
// main-actor-isolated, so every store-driving case needs it. Annotating the type instead would
// make the suite's protocol conformances main-actor-isolated too (see 11-22-SUMMARY.md).
// Any case left unannotated is deliberately free to run off the main actor.
@Suite(.isolatedAppStorage)
struct GalleryReadingLifecycleTests {
    private func makeState() -> GalleryReducer.State {
        var state = GalleryReducer.State(
            gallery: Gallery(
                gid: "42", token: "abc123", title: "Seed", rating: 4.5, tags: [],
                category: .doujinshi, pageCount: 30, postedDate: .init(timeIntervalSince1970: 0),
                coverURL: nil, galleryURL: URL(string: "https://example.com/g/42/abc123/")
            ),
            usesMacWindowRouting: false
        )
        state.galleryDetail = .preview
        return state
    }

    @MainActor
    private func makeStore() -> TestStore<GalleryReducer.State, GalleryReducer.Action> {
        let store = TestStore(initialState: makeState(), reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            // The reader reads the launch's capture route on presentation.
            $0.appLaunchAutomationClient = .none
            // The reader's session tracking reads the date dependency on presentation (14-14).
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.downloadClient = .noop
        }
        store.exhaustivity = .off
        return store
    }

    @MainActor
    @Test
    func presentingTheReaderStartsItsLoad() async {
        let store = makeStore()

        await store.send(.presentReading)
        await store.receive(\.destination.presented.reading.onPresented)
        await store.receive(\.destination.presented.reading.observeDownloads)
        await store.receive(\.destination.presented.reading.loadLocalPageURLs)
        // The reader starts its own first fetch: no page cell appears for a programmatic start page.
        await store.receive(\.destination.presented.reading.fetchImageURLs)

        await store.finish()
    }

    @MainActor
    @Test
    func openingTheReaderFromDownloadStartsItsLoad() async {
        let store = makeStore()

        await store.send(.openReadingDone(.failure(.notFound)))
        await store.receive(\.destination.presented.reading.onPresented)
        await store.receive(\.destination.presented.reading.observeDownloads)
        await store.receive(\.destination.presented.reading.loadLocalPageURLs)
        // The reader starts its own first fetch: no page cell appears for a programmatic start page.
        await store.receive(\.destination.presented.reading.fetchImageURLs)

        await store.finish()
    }
}
