import AnalyticsClient
import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import NetworkingFeature
import Resources
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ArchivesReducerTests {
    private static let galleryURL = URL(string: "https://e-hentai.org/g/4217037/abcdef1234/")
    private static let archiveURL = URL(string: "https://e-hentai.org/archiver.php?gid=4217037&token=abcdef1234")
    private static let sampleGallery = Gallery(
        gid: "4217037",
        token: "abcdef1234",
        title: "Sample Gallery",
        rating: 4.5,
        tags: [],
        category: .doujinshi,
        pageCount: 40,
        postedDate: Date(timeIntervalSince1970: 0),
        coverURL: nil,
        galleryURL: galleryURL
    )

    @Test
    func archiveModelFlagsFreeAndValidTiers() {
        let originalNA = GalleryArchive.HathArchive(resolution: .original, fileSize: "N/A", gpPrice: "N/A")
        let freeTier = GalleryArchive.HathArchive(resolution: .x2400, fileSize: "51.0 MiB", gpPrice: "Free")
        let paidTier = GalleryArchive.HathArchive(resolution: .x1280, fileSize: "26.2 MiB", gpPrice: "380 GP")

        #expect(!originalNA.isValid)
        #expect(!originalNA.isFree)
        #expect(freeTier.isValid)
        #expect(freeTier.isFree)
        #expect(paidTier.isValid)
        #expect(!paidTier.isFree)
    }

    @MainActor
    @Test
    func resolvedBalancesReturnsNilUntilBothNumericBalancesExist() {
        var user = User()
        #expect(ArchivesView.resolvedBalances(for: user) == nil)

        user.galleryPoints = "1250"
        #expect(ArchivesView.resolvedBalances(for: user) == nil)

        user.credits = "not-a-number"
        #expect(ArchivesView.resolvedBalances(for: user) == nil)

        user.credits = "480"
        let resolved = ArchivesView.resolvedBalances(for: user)
        #expect(resolved?.galleryPoints == 1250)
        #expect(resolved?.credits == 480)
    }

    @MainActor
    @Test
    func signedOutFetchArchiveDoesNotRequestOrSetNotFound() async throws {
        let galleryURL = try #require(Self.galleryURL)
        let archiveURL = try #require(Self.archiveURL)
        let store = TestStore(initialState: ArchivesReducer.State(), reducer: ArchivesReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.fetchArchive(gid: "4217037", galleryURL: galleryURL, archiveURL: archiveURL))
        await store.finish()

        #expect(store.state.loadingState == .idle)
        #expect(store.state.hathArchives.isEmpty)
    }

    @MainActor
    @Test
    func loginButtonTappedEmitsOpenLoginDelegate() async {
        let store = TestStore(initialState: ArchivesReducer.State(), reducer: ArchivesReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.loginButtonTapped)
        await store.receive(\.delegate.openLogin)
        await store.finish()
    }

    @MainActor
    @Test
    func signedOutGalleryArchivesTabStaysIdleAndForwardsLogin() async throws {
        let galleryURL = try #require(Self.galleryURL)
        let archiveURL = try #require(Self.archiveURL)
        var state = GalleryReducer.State(gallery: Self.sampleGallery, usesTrailingInspector: true)
        state.galleryDetail = GalleryDetail(
            gid: Self.sampleGallery.gid,
            title: Self.sampleGallery.title,
            isFavorited: false,
            visibility: .yes,
            rating: 4.5,
            userRating: 0,
            ratingCount: 10,
            category: .doujinshi,
            language: .japanese,
            uploader: "DoubleDragon",
            postedDate: Date(timeIntervalSince1970: 0),
            archiveURL: archiveURL,
            favoritedCount: 100,
            pageCount: 40,
            sizeCount: 74.8,
            sizeType: "MiB",
            torrentCount: 2
        )

        let store = TestStore(initialState: state, reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.downloadClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.archivesButtonTapped)
        #expect(store.state.inspector?.is(\.archives) == true)
        #expect(store.state.inspector?.archives?.loadingState == .idle)
        #expect(store.state.inspector?.archives?.hathArchives.isEmpty == true)

        await store.send(.inspector(.presented(.archives(.loginButtonTapped))))
        await store.receive(\.delegate.openLogin)

        // Signed-out fetch guard: even if fetchArchive is dispatched directly, no network or .notFound occurs.
        await store.send(.inspector(.presented(.archives(
            .fetchArchive(gid: "4217037", galleryURL: galleryURL, archiveURL: archiveURL)
        ))))
        await store.finish()
        #expect(store.state.inspector?.archives?.loadingState == .idle)
        #expect(store.state.inspector?.archives?.hathArchives.isEmpty == true)
    }

    @MainActor
    @Test
    func selectionAndDownloadResponsesUpdateStateAndToast() async throws {
        let archiveURL = try #require(Self.archiveURL)
        let tier = GalleryArchive.HathArchive(resolution: .x1280, fileSize: "26.2 MiB", gpPrice: "380 GP")
        var state = ArchivesReducer.State()
        state.hathArchives = [
            GalleryArchive.HathArchive(resolution: .original, fileSize: "N/A", gpPrice: "N/A"),
            tier
        ]

        let store = TestStore(initialState: state, reducer: ArchivesReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .previewLoggedIn
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        // Without selection, download is a no-op.
        await store.send(.fetchDownloadResponse(archiveURL))
        #expect(store.state.toast == nil)

        await store.send(.binding(.set(\.selectedArchive, tier))) {
            $0.selectedArchive = tier
        }

        await store.send(.fetchDownloadResponseDone(.success("1280x -> HomeClient")))
        #expect(store.state.toast == .success(caption: "1280x -> HomeClient"))

        await store.send(.fetchDownloadResponseDone(.success(String(localized: .Constant.responseHathClientNotFound))))
        #expect(store.state.toast == .error(caption: .hathClientNotFound))

        await store.send(.fetchDownloadResponseDone(.success(String(localized: .Constant.responseHathClientNotOnline))))
        #expect(store.state.toast == .error(caption: .hathClientNotOnline))

        await store.send(.fetchDownloadResponseDone(.failure(.networkingFailed)))
        #expect(store.state.toast == .error())

        await store.finish()
    }

    @MainActor
    @Test
    func didLoginChangedResetsArchivesOnLogoutAndRefreshesOnLogin() async throws {
        let archiveURL = try #require(Self.archiveURL)
        var state = GalleryReducer.State(gallery: Self.sampleGallery, usesTrailingInspector: true)
        state.galleryDetail = GalleryDetail(
            gid: Self.sampleGallery.gid,
            title: Self.sampleGallery.title,
            isFavorited: false,
            visibility: .yes,
            rating: 4.5,
            userRating: 0,
            ratingCount: 10,
            category: .doujinshi,
            language: .japanese,
            uploader: "DoubleDragon",
            postedDate: Date(timeIntervalSince1970: 0),
            archiveURL: archiveURL,
            favoritedCount: 100,
            pageCount: 40,
            sizeCount: 74.8,
            sizeType: "MiB",
            torrentCount: 2
        )
        var archivesState = ArchivesReducer.State()
        archivesState.hathArchives = [
            GalleryArchive.HathArchive(resolution: .x1280, fileSize: "26.2 MiB", gpPrice: "380 GP")
        ]
        state.inspector = .archives(archivesState)

        let store = TestStore(initialState: state, reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.downloadClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off

        await store.send(.didLoginChanged(false))
        #expect(store.state.inspector?.archives?.hathArchives.isEmpty == true)
        #expect(store.state.inspector?.archives?.loadingState == .idle)

        await store.send(.didLoginChanged(true))
        await store.receive(\.fetchGalleryDetail)
        await store.receive(\.inspector.presented.archives.fetchArchive)
        await store.skipInFlightEffects()
    }
}
