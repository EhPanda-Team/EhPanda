import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import DownloadClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import NetworkingFeature
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryInspectorTests {
    private static let sampleURL = URL(string: "https://e-hentai.org/g/4217037/abcdef1234/")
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
        galleryURL: sampleURL
    )
    private static let sampleComment = GalleryComment(
        votedUp: false,
        votedDown: false,
        votable: true,
        editable: false,
        score: "+24",
        author: "narukami5",
        contents: [.init(type: .plainText, text: "Great gallery")],
        commentID: "987",
        commentDate: Date(timeIntervalSince1970: 0)
    )

    @MainActor
    private func makeDetail(archiveURL: URL? = archiveURL) -> GalleryDetail {
        GalleryDetail(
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
            pageCount: Self.sampleGallery.pageCount,
            sizeCount: 74.8,
            sizeType: "MiB",
            torrentCount: 2
        )
    }

    @MainActor
    private func makeStore(
        usesTrailingInspector: Bool,
        loaded: Bool = true,
        signedIn: Bool = true,
        pendingDeepLink: GalleryDeepLink? = nil
    ) -> TestStoreOf<GalleryReducer> {
        var state = GalleryReducer.State(
            gallery: Self.sampleGallery,
            pendingDeepLink: pendingDeepLink,
            usesTrailingInspector: usesTrailingInspector
        )
        if loaded {
            state.galleryDetail = makeDetail()
            state.galleryComments = [Self.sampleComment]
            state.apiKey = "apikey123"
        }
        let store = TestStore(initialState: state, reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = signedIn ? .previewLoggedIn : .noop
            $0.date = .constant(Date(timeIntervalSince1970: 0))
            $0.downloadClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }
        store.exhaustivity = .off
        return store
    }

    @MainActor
    @Test
    func inspectorRoutesPopulateInspectorAndPreviewsPushesOntoStack() async {
        let store = makeStore(usesTrailingInspector: true)
        let tagDetail = TagDetail(title: "Anmi", description: "Illustrator", imageURLs: [], links: [])

        await store.send(.galleryInfoButtonTapped)
        #expect(store.state.inspector?.is(\.galleryInfo) == true)
        #expect(store.state.lastInspectorKind == .galleryInfo)
        #expect(store.state.destination == nil)

        await store.send(.previewsButtonTapped)
        await store.receive { action in
            if case .delegate(.pushPreviews) = action { return true }
            return false
        }
        #expect(store.state.inspector?.is(\.galleryInfo) == true)
        #expect(store.state.lastInspectorKind == .galleryInfo)

        await store.send(.archivesButtonTapped)
        await store.receive(\.inspector.presented.archives.fetchArchive)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.archives) == true)
        #expect(store.state.lastInspectorKind == .archives)
        #expect(store.state.destination == nil)

        await store.send(.torrentsButtonTapped)
        await store.receive(\.inspector.presented.torrents.fetchGalleryTorrents)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.torrents) == true)
        #expect(store.state.lastInspectorKind == .torrents)
        #expect(store.state.destination == nil)

        await store.send(.tagDetailButtonTapped(tagDetail))
        #expect(store.state.inspector == .tagDetail(tagDetail))
        #expect(store.state.lastInspectorKind == .tagDetail(tagDetail))
        #expect(store.state.destination == nil)

        await store.send(.commentsButtonTapped())
        await store.receive(\.inspector.presented.comments.onPresented)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.comments) == true)
        #expect(store.state.lastInspectorKind == .comments)
    }

    @MainActor
    @Test
    func trailingInspectorStartsExpandedOnCommentsUpdatesInPlaceAndRespectsCollapse() async {
        let store = makeStore(usesTrailingInspector: true, loaded: false)
        let response = GalleryDetailResponse(
            galleryDetail: makeDetail(),
            galleryState: GalleryState(gid: Self.sampleGallery.gid, comments: [Self.sampleComment]),
            apiKey: "apikey123"
        )

        #expect(store.state.inspector?.is(\.comments) == true)
        #expect(store.state.isInspectorPresented == true)
        #expect(store.state.lastInspectorKind == .comments)

        await store.send(.fetchGalleryDetailDone(.success(response)))
        #expect(store.state.inspector?.is(\.comments) == true)
        #expect(store.state.inspector?.comments?.apiKey == "apikey123")
        #expect(store.state.inspector?.comments?.comments == [Self.sampleComment])

        await store.send(.toggleInspector)
        #expect(store.state.inspector == nil)
        #expect(store.state.isInspectorPresented == false)

        await store.send(.fetchGalleryDetailDone(.success(response)))
        #expect(store.state.inspector == nil)
    }

    @Test
    func defaultUsesTrailingInspectorMatchesPlatform() {
        #if os(macOS) || os(visionOS)
        #expect(GalleryReducer.defaultUsesTrailingInspector)
        #else
        #expect(!GalleryReducer.defaultUsesTrailingInspector)
        #endif

        let defaultState = GalleryReducer.State(gallery: Self.sampleGallery)
        #expect(defaultState.usesTrailingInspector == GalleryReducer.defaultUsesTrailingInspector)
        if GalleryReducer.defaultUsesTrailingInspector {
            #expect(defaultState.inspector?.is(\.comments) == true)
            #expect(defaultState.isInspectorPresented)
        } else {
            #expect(defaultState.inspector == nil)
            #expect(!defaultState.isInspectorPresented)
        }
    }

    @Test
    func fixedInspectorTabStripHasFourOrderedTabs() {
        #expect(GalleryInspectorTab.allCases == [.comments, .archives, .torrents, .galleryInfo])
    }

    @MainActor
    @Test
    func inspectorColumnWidthsMatchPlatformDesign() {
        #expect(GalleryInspectorView.macColumnWidth == 339)
        #expect(GalleryInspectorView.visionColumnWidth == 340)
    }

    @Test
    func inspectorSurfaceBecomesOpaqueOnlyUnderReduceTransparencyOrIncreasedContrast() {
        #expect(!GalleryInspectorView.usesOpaqueSurface(reduceTransparency: false, colorSchemeContrast: .standard))
        #expect(GalleryInspectorView.usesOpaqueSurface(reduceTransparency: true, colorSchemeContrast: .standard))
        #expect(GalleryInspectorView.usesOpaqueSurface(reduceTransparency: false, colorSchemeContrast: .increased))
        #expect(GalleryInspectorView.usesOpaqueSurface(reduceTransparency: true, colorSchemeContrast: .increased))
    }

    @MainActor
    @Test
    func toggleInspectorClosesActiveInspectorAndReopensLastKind() async {
        let store = makeStore(usesTrailingInspector: true)

        #expect(store.state.inspector?.is(\.comments) == true)
        #expect(store.state.lastInspectorKind == .comments)

        await store.send(.toggleInspector)
        #expect(store.state.inspector == nil)
        #expect(store.state.lastInspectorKind == .comments)

        await store.send(.toggleInspector)
        await store.receive(\.inspector.presented.comments.onPresented)
        #expect(store.state.inspector?.is(\.comments) == true)
        #expect(store.state.lastInspectorKind == .comments)

        await store.send(.galleryInfoButtonTapped)
        #expect(store.state.inspector?.is(\.galleryInfo) == true)
        #expect(store.state.lastInspectorKind == .galleryInfo)

        await store.send(.toggleInspector)
        #expect(store.state.inspector == nil)
        #expect(store.state.lastInspectorKind == .galleryInfo)

        await store.send(.toggleInspector)
        #expect(store.state.inspector?.is(\.galleryInfo) == true)

        await store.send(.archivesButtonTapped)
        await store.receive(\.inspector.presented.archives.fetchArchive)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.archives) == true)
        #expect(store.state.lastInspectorKind == .archives)

        await store.send(.toggleInspector)
        #expect(store.state.inspector == nil)
        #expect(store.state.lastInspectorKind == .archives)

        await store.send(.toggleInspector)
        await store.receive(\.inspector.presented.archives.fetchArchive)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.archives) == true)

        await store.send(.torrentsButtonTapped)
        await store.receive(\.inspector.presented.torrents.fetchGalleryTorrents)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.torrents) == true)
        #expect(store.state.lastInspectorKind == .torrents)

        await store.send(.toggleInspector)
        #expect(store.state.inspector == nil)
        #expect(store.state.lastInspectorKind == .torrents)

        await store.send(.toggleInspector)
        await store.receive(\.inspector.presented.torrents.fetchGalleryTorrents)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.inspector?.is(\.torrents) == true)
    }

    @MainActor
    @Test(arguments: [ColorScheme.light, .dark])
    func selectedTabLabelMaintainsHighContrast(scheme: ColorScheme) {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme

        let labelResolved = GalleryInspectorView.selectedTabLabelColor.resolve(in: environment)
        let pillResolved = GalleryInspectorView.activeTabFillColor.resolve(in: environment)
        let contrast = contrastRatio(labelResolved, pillResolved)
        #expect(contrast >= 7.0)
    }

    private func contrastRatio(_ first: Color.Resolved, _ second: Color.Resolved) -> Double {
        let firstLum = relativeLuminance(first)
        let secondLum = relativeLuminance(second)
        return (max(firstLum, secondLum) + 0.05) / (min(firstLum, secondLum) + 0.05)
    }

    private func relativeLuminance(_ color: Color.Resolved) -> Double {
        func linearize(_ channel: Float) -> Double {
            let value = Double(channel)
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(color.red)
            + 0.7152 * linearize(color.green)
            + 0.0722 * linearize(color.blue)
    }

    @MainActor
    @Test
    func deepLinkCommentIDRoutesDirectlyToCommentsInspectorWhenEnabled() async {
        let store = makeStore(
            usesTrailingInspector: true,
            loaded: false,
            pendingDeepLink: .comments(commentID: "987")
        )
        let response = GalleryDetailResponse(
            galleryDetail: makeDetail(),
            galleryState: GalleryState(gid: Self.sampleGallery.gid, comments: [Self.sampleComment]),
            apiKey: "apikey123"
        )

        await store.send(.fetchGalleryDetailDone(.success(response)))
        await store.receive { action in
            if case .commentsButtonTapped(scrollCommentID: "987") = action {
                return true
            }
            return false
        }
        await store.receive(\.inspector.presented.comments.onPresented)
        await store.receive(\.inspector.presented.comments.performScrollOpacityEffect)

        #expect(store.state.pendingDeepLink == nil)
        #expect(store.state.lastInspectorKind == .comments)
        #expect(store.state.inspector?.comments?.scrollCommentID == "987")

        await store.skipInFlightEffects()
    }

    @MainActor
    @Test
    func tagSearchPushesDetailSearchDelegateAndLeavesInspectorUntouched() async {
        let store = makeStore(usesTrailingInspector: true)

        await store.send(.galleryInfoButtonTapped)
        #expect(store.state.inspector?.is(\.galleryInfo) == true)

        await store.send(.tagSearchTapped(keyword: "artist:\"anmi$\"", namespace: .artist))
        await store.receive { action in
            if case .delegate(.pushGallerySearch("artist:\"anmi$\"")) = action {
                return true
            }
            return false
        }
        #expect(store.state.inspector?.is(\.galleryInfo) == true)
    }

    @MainActor
    @Test
    func commentsInspectorDelegatesForwardPushVoteAndRefresh() async {
        let store = makeStore(usesTrailingInspector: true)
        let linkedGallery = Gallery(
            gid: "9999",
            token: "linkedtok",
            title: "Linked Gallery",
            rating: 4.0,
            tags: [],
            category: .manga,
            pageCount: 12,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: URL(string: "https://e-hentai.org/g/9999/linkedtok/")
        )

        await store.send(.commentsButtonTapped())
        await store.receive(\.inspector.presented.comments.onPresented)

        await store.send(.inspector(.presented(.comments(.delegate(
            .pushGallery(gallery: linkedGallery, deepLink: nil)
        )))))
        await store.receive { action in
            if case .delegate(.pushGallery(gallery: linkedGallery, deepLink: nil)) = action {
                return true
            }
            return false
        }

        await store.send(.inspector(.presented(.comments(.delegate(
            .commentVoted(gid: Self.sampleGallery.gid, commentID: "987", score: 25, vote: 1)
        )))))
        await store.receive(\.applyCommentVote)
        #expect(store.state.galleryComments.first?.score == "+25")
        #expect(store.state.galleryComments.first?.votedUp == true)

        await store.send(.inspector(.presented(.comments(.delegate(
            .performedCommentAction(Self.sampleGallery.gid)
        )))))
        await store.receive(\.fetchGalleryDetail)
        await store.skipInFlightEffects()
    }

    @MainActor
    @Test
    func disabledTrailingInspectorPreservesIOSPushAndSheetBehavior() async {
        let store = makeStore(usesTrailingInspector: false)
        let tagDetail = TagDetail(title: "Anmi", description: "Illustrator", imageURLs: [], links: [])

        await store.send(.galleryInfoButtonTapped)
        await store.receive { action in
            if case .delegate(.pushGalleryInfo) = action { return true }
            return false
        }
        #expect(store.state.inspector == nil)

        await store.send(.previewsButtonTapped)
        await store.receive { action in
            if case .delegate(.pushPreviews) = action { return true }
            return false
        }
        #expect(store.state.inspector == nil)

        await store.send(.commentsButtonTapped())
        await store.receive { action in
            if case .delegate(.pushComments) = action { return true }
            return false
        }
        #expect(store.state.inspector == nil)

        await store.send(.archivesButtonTapped)
        await store.receive(\.destination.presented.archives.fetchArchive)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.destination?.is(\.archives) == true)
        #expect(store.state.inspector == nil)

        await store.send(.torrentsButtonTapped)
        await store.receive(\.destination.presented.torrents.fetchGalleryTorrents)
        await store.skipReceivedActions(strict: false)
        await store.skipInFlightEffects()
        #expect(store.state.destination?.is(\.torrents) == true)
        #expect(store.state.inspector == nil)

        await store.send(.tagDetailButtonTapped(tagDetail))
        #expect(store.state.destination == .tagDetail(tagDetail))
        #expect(store.state.inspector == nil)
    }

    @Test
    func trailingInspectorAndToggleAreStrictlyScopedToGalleryDetail() throws {
        let packageRoot = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let sourcesRoot = packageRoot.appending(path: "Sources")
        let enumerator = FileManager.default.enumerator(
            at: sourcesRoot,
            includingPropertiesForKeys: [.isRegularFileKey]
        )

        var inspectorModifierFiles = [String]()
        var inspectorViewUsageFiles = [String]()
        var sidebarTrailingFiles = [String]()

        while let fileURL = enumerator?.nextObject() as? URL {
            guard fileURL.pathExtension == "swift" else { continue }
            let relativePath = fileURL.path(percentEncoded: false)
                .replacingOccurrences(of: sourcesRoot.path(percentEncoded: false), with: "")
                .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let contents = try String(contentsOf: fileURL, encoding: .utf8)

            if contents.contains(".inspector(isPresented:") {
                inspectorModifierFiles.append(relativePath)
            }
            if contents.contains("GalleryInspectorView(") {
                inspectorViewUsageFiles.append(relativePath)
            }
            if contents.contains(".sidebarTrailing") || contents.contains("sidebar.trailing") {
                sidebarTrailingFiles.append(relativePath)
            }
        }

        #expect(inspectorModifierFiles.sorted() == ["GalleryFeature/GalleryView.swift"])
        #expect(inspectorViewUsageFiles.sorted() == ["GalleryFeature/GalleryView.swift"])
        #expect(sidebarTrailingFiles.sorted() == ["GalleryFeature/GalleryView+Navigation.swift"])

        let navigationPath = sourcesRoot.appending(path: "GalleryFeature/GalleryView+Navigation.swift")
        let navigationContents = try String(contentsOf: navigationPath, encoding: .utf8)
        #expect(navigationContents.contains(#".keyboardShortcut("i", modifiers: [.option, .command])"#))
        #expect(navigationContents.contains("ShareLink(item: galleryURL)"))
    }
}
