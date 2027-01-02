import AnalyticsClient
import AppLaunchAutomationClient
import AppModels
import AppTools
import ComposableArchitecture
import DownloadClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import ReadingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
@MainActor
struct ReaderHeroTransitionTests {
    private let gallery = Gallery(
        gid: "424242", token: "tok42", title: "Hero Reader Test", rating: 4.5, tags: [],
        category: .manga, uploader: "Tester", pageCount: 12, postedDate: .distantPast,
        coverURL: nil, galleryURL: URL(string: "https://e-hentai.org/g/424242/tok42/")
    )

    @Test
    func openHeroRecordsListCoverOriginAndClearsOnDismiss() async {
        let download = makeDownload(for: gallery)
        let store = makeReadingStore {
            $0.downloadClient.loadManifest = { _ in (download, download.manifest) }
        }
        store.exhaustivity = .off

        await store.send(.openHero(gallery, scope: .favorites)) {
            $0.heroOrigin = .listCover(scope: .favorites, gid: gallery.gid)
        }
        await store.receive(\.openDone)
        await store.receive(\.reader.presented.onPresented)
        #expect(store.state.heroOrigin == .listCover(scope: .favorites, gid: gallery.gid))

        await store.send(.reader(.dismiss)) {
            $0.reader = nil
            $0.heroOrigin = nil
        }
        await store.finish()
    }

    @Test
    func openWithoutHeroScopeLeavesOriginNil() async {
        let download = makeDownload(for: gallery)
        let store = makeReadingStore {
            $0.downloadClient.loadManifest = { _ in (download, download.manifest) }
        }
        store.exhaustivity = .off

        await store.send(.open(gallery)) {
            $0.heroOrigin = nil
        }
        await store.receive(\.openDone)
        #expect(store.state.heroOrigin == nil)
        await store.send(.reader(.dismiss))
        await store.finish()
    }

    @Test
    func cancelOpeningClearsHeroOrigin() {
        var state = GalleryReadingReducer.State(usesMacWindowRouting: false)
        state.heroOrigin = .listCover(scope: .history, gid: gallery.gid)
        state.cancelOpening()
        #expect(state.heroOrigin == nil)
        #expect(!state.isOpening)
    }

    @Test
    func failedOpenClearsHeroOrigin() async {
        let store = makeReadingStore()
        store.exhaustivity = .off

        await store.send(.openHero(gallery, scope: .searchResults)) {
            $0.heroOrigin = .listCover(scope: .searchResults, gid: gallery.gid)
        }
        await store.receive(\.openDone)
        #expect(store.state.heroOrigin == nil)
        #expect(store.state.reader == nil)
        await store.finish()
    }

    @Test
    func previewReturnResolutionTargetsUpdatedPageWhenMountedAndFallsBackCleanly() {
        let registry = HeroMountedSourceRegistry()
        let tappedOrigin = ReaderHeroID.previewPage(gid: gallery.gid, page: 2)
        let updatedTarget = ReaderHeroID.previewPage(gid: gallery.gid, page: 7)

        registry.setMounted(tappedOrigin, isMounted: true)
        registry.setMounted(updatedTarget, isMounted: true)
        #expect(registry.resolvedReaderSourceID(origin: tappedOrigin, currentPage: 7) == updatedTarget)

        registry.setMounted(updatedTarget, isMounted: false)
        #expect(registry.resolvedReaderSourceID(origin: tappedOrigin, currentPage: 7) == tappedOrigin)

        registry.setMounted(tappedOrigin, isMounted: false)
        #expect(registry.resolvedReaderSourceID(origin: tappedOrigin, currentPage: 7) == nil)
    }

    private func makeDownload(for gallery: Gallery) -> DownloadedGallery {
        let pages = Dictionary(uniqueKeysWithValues: (1...gallery.pageCount).map({ ($0, "hash\($0)") }))
        let manifest = DownloadManifest(
            gid: gallery.gid, host: .ehentai, token: gallery.token, title: gallery.title, jpnTitle: nil,
            category: gallery.category, language: .english, remoteCoverURL: nil, uploader: nil, tags: [],
            postedDate: .distantPast, rating: 0, pages: pages
        )
        return DownloadedGallery(
            manifest: manifest,
            folderURL: URL(filePath: "/tmp/reader-hero-transition-test-\(gallery.gid)"),
            folderName: "Test",
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: nil,
            displayStatus: .completed
        )
    }

    private func makeReadingStore(
        dependencies: @escaping (inout DependencyValues) -> Void = { _ in }
    ) -> TestStoreOf<GalleryReadingReducer> {
        TestStore(
            initialState: GalleryReadingReducer.State(usesMacWindowRouting: false),
            reducer: GalleryReadingReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.appLaunchAutomationClient = .none
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.downloadClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
            $0.uuid = .incrementing
            dependencies(&$0)
        }
    }
}
