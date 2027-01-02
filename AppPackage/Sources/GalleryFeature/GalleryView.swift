import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import CookieClient
import Kingfisher
import MyTagEditor
import ReadingFeature
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI
import SystemNotification
import TagTranslationFeature

public struct GalleryView: View {
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.galleryHeroNamespace) private var galleryHeroNamespace
    @Environment(\.heroMountedRegistry) private var heroMountedRegistry
    #if os(macOS)
    @Environment(\.presentMacErrorInfo) private var presentMacErrorInfo
    #endif
    #if os(macOS) || os(visionOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @State private var macHeroColors: MacHeroAmbientColors?
    @State private var macScrollOffset: CGFloat = 0
    #endif
    @AccessibilityFocusState private var readButtonFocused: Bool
    @AccessibilityFocusState private var favoriteButtonFocused: Bool
    @Namespace private var readerHeroNamespace
    @State private var readerMountedRegistry = HeroMountedSourceRegistry()
    @State private var readerHeroOrigin: ReaderHeroID?
    @State private var lastReaderPage: Int?
    @State private var isHeaderVisible = true
    @State private var readingOrigin: ReadingOrigin?
    /// From the reader's presentation until its cover has finished closing; the Read button's ring grows only after.
    @State private var isReaderOnScreen = false
    // Internal (not private): the toolbar() extension in GalleryView+Navigation.swift reads it too.
    @SharedReader(.didLogin) var didLogin: Bool
    @Bindable var store: StoreOf<GalleryReducer>
    let gid: String
    private let usesPushHeroTransition: Bool

    private struct DetailLayoutAnimationState: Equatable {
        let galleryDetail: GalleryDetail?
        let isInspectorPresented: Bool
    }

    private enum ReadingOrigin {
        case headerRead
        case inlinePreview
    }

    public init(
        store: StoreOf<GalleryReducer>, gid: String, usesPushHeroTransition: Bool = true
    ) {
        self.store = store
        self.gid = gid
        self.usesPushHeroTransition = usesPushHeroTransition
    }

    public var body: some View {
        let resolvedSource = usesPushHeroTransition
            ? heroMountedRegistry?.resolvedGallerySourceID(store.heroOrigin)
            : nil
        modalModifiers(content: { modalHostContent })
            // Height changes: the rating row unfolding, the title growing to its full length and the
            // detail sections arriving each move everything below them — the position motion Reduce
            // Motion asks to remove — so `nil` lets those states land instantly. The opacity
            // crossfades inside the sections keep their own animations (D-29).
            .animation(reduceMotion ? nil : .default, value: store.showsUserRating)
            .animation(reduceMotion ? nil : .default, value: store.showsFullTitle)
            .animation(
                reduceMotion ? nil : .default,
                value: DetailLayoutAnimationState(
                    galleryDetail: store.galleryDetail,
                    isInspectorPresented: store.inspector != nil
                )
            )
            .onChange(of: store.galleryDetail) { _, _ in
                runLaunchAutomationIfNeeded()
            }
            .onChange(of: store.hasLoadedDownloadBadge) { _, _ in
                runLaunchAutomationIfNeeded()
            }
            .onChange(of: didLogin) { oldValue, newValue in
                if oldValue != newValue {
                    store.send(.didLoginChanged(newValue))
                }
            }
            // Raised with the reader's destination; lowered only by the cover's `onDismiss`, once it has closed.
            .onChange(of: store.destination?.is(\.reading) == true) { _, isReading in
                if isReading {
                    isReaderOnScreen = true
                }
            }
            .onChange(of: store.destination?.reading?.readingProgress) { _, newPage in
                if let newPage {
                    lastReaderPage = newPage
                }
            }
            .appAlert($store.scope(\.$alert, action: \.alert))
            .toast(
                $store.scope(\.$toast, action: \.toast),
                onErrorTap: { errorInfo in
                    #if os(macOS)
                    presentMacErrorInfo?(errorInfo)
                    #else
                    store.send(.presentErrorInfo(errorInfo))
                    #endif
                }
            )
            #if os(macOS)
            .navigationTitle("")
            .toolbarTitleDisplayMode(.inline)
            .toolbarBackgroundVisibility(hidesToolbarTitle ? .hidden : .automatic, for: .windowToolbar)
            #else
            .navigationTitle(navigationTitle)
            .toolbarTitleDisplayMode(.inline)
            .toolbar(removing: hidesToolbarTitle ? .title : nil)
            #endif
            .toolbar(content: toolbar)
            #if os(macOS)
            .inspector(isPresented: $store.isInspectorPresented) {
                inspectorContent
            }
            #endif
            .modifier(PushHeroTransitionModifier(
                isEnabled: usesPushHeroTransition,
                sourceID: resolvedSource,
                namespace: galleryHeroNamespace,
                isZoomEnabled: !reduceMotion && resolvedSource != nil
            ))
    }

}

private struct PushHeroTransitionModifier: ViewModifier {
    let isEnabled: Bool
    let sourceID: GalleryHeroID?
    let namespace: Namespace.ID?
    let isZoomEnabled: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isEnabled {
            content.platformHeroNavigationTransition(
                sourceID: sourceID,
                in: namespace,
                isZoomEnabled: isZoomEnabled
            )
        } else {
            content
        }
    }
}

// MARK: Navigation Helpers
extension GalleryView {
    var hidesToolbarTitle: Bool {
        isHeaderVisible || store.galleryDetail == nil
    }

    var navigationTitle: String {
        var gallery = store.gallery
        if let detail = store.galleryDetail {
            gallery.title = detail.title
            gallery.jpnTitle = detail.jpnTitle
        }
        return gallery.displayTitle(prefersJapanese: store.setting.displayJapaneseTitle)
    }
}

// MARK: Content
private extension GalleryView {
    var displayPreviewURLs: [Int: URL] {
        store.localPreviewURLs.merging(
            store.galleryPreviewURLs,
            uniquingKeysWith: { local, _ in local }
        )
    }

    @ContentBuilder private var modalHostContent: some View {
        #if os(visionOS)
        HStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if store.isInspectorPresented {
                inspectorContent
                    .frame(maxHeight: .infinity)
                    .transition(reduceMotion ? .identity : .move(edge: .trailing).combined(with: .opacity))
            }
        }
        #else
        content
        #endif
    }

    private var loadingMode: GalleryDetailLoadingMode {
        GalleryDetailLoadingMode.resolve(
            gallery: store.gallery,
            galleryDetail: store.galleryDetail,
            loadingState: store.loadingState
        )
    }

    var content: some View {
        ScrollView {
            detailColumn
                .padding(.bottom, 20)
                #if !os(macOS) && !os(visionOS)
                .padding(.top, 25)
                #endif
        }
        .scrollIndicators(.hidden)
        .platformScrollEdgeEffect(.soft, for: .top)
        #if os(macOS) || os(visionOS)
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, newValue in
            macScrollOffset = newValue
        }
        .background {
            if store.galleryDetail != nil {
                let wash = MacGalleryAmbientWash(
                    colors: macHeroColors,
                    scrollOffset: macScrollOffset
                )
                .ignoresSafeArea(.container, edges: [.top, .bottom])
                .accessibilityHidden(true)

                #if os(macOS)
                wash
                    .backgroundExtensionEffect(
                        isEnabled: !(reduceTransparency || colorSchemeContrast == .increased)
                    )
                #else
                wash
                #endif
            }
        }
        #endif
        .revealed(store.galleryDetail != nil || loadingMode != .none)
        .overlay {
            let error = store.loadingState.failed
            let retryAction: () -> Void = { store.send(.fetchGalleryDetail) }
            ErrorView(error: error ?? .unknown, action: error?.isRetryable != false ? retryAction : nil)
                .animation(.default) {
                    $0.visible(store.galleryDetail == nil && error != nil)
                }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.galleryView)
    }

    @ContentBuilder private var detailColumn: some View {
        #if os(macOS) || os(visionOS)
        VStack(alignment: .leading, spacing: 16) {
            if store.galleryDetail != nil {
                if let error = store.loadingState.failed {
                    offlineFallbackNotice(error: error)
                        .padding(.horizontal, 20)
                }
                macHeroHeader(isDetailLoading: false)
                if !store.galleryTags.isEmpty {
                    TagsSection(
                        tags: store.galleryTags, showsImages: store.setting.showImagesInTags,
                        myTags: store.user.myTags, galleryHost: store.setting.galleryHost,
                        voteTagAction: { store.send(.voteTag(tag: $0, weight: $1)) },
                        addToMyTagsAction: { store.send(.addTagToMyTagsTapped(name: $0)) },
                        editInMyTagsAction: { store.send(.editTagInMyTagsTapped(tagID: $0)) },
                        removeFromMyTagsAction: { store.send(.removeTagFromMyTags(tagID: $0)) },
                        navigateSearchAction: { store.send(.tagSearchTapped(keyword: $0, namespace: $1)) },
                        navigateTagDetailAction: { store.send(.tagDetailButtonTapped($0)) },
                        translateAction: {
                            store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
                        },
                        copyTextAction: { store.send(.copyText($0)) }
                    )
                    .padding(.horizontal, 20)
                }
                if !displayPreviewURLs.isEmpty {
                    previewsSection(isInspectorPresented: store.inspector != nil)
                        .padding(.horizontal, 4)
                }
            } else if loadingMode == .warmBodyOnly {
                macHeroHeader(isDetailLoading: true)
                MacGalleryDetailBodySkeletonView(isInspectorPresented: store.inspector != nil)
            } else if loadingMode == .coldFullPage {
                MacGalleryHeroHeaderSkeletonView()
                MacGalleryDetailBodySkeletonView(
                    isInspectorPresented: store.inspector != nil,
                    suppressesAccessibilityContainer: true
                )
            }
        }
        #else
        VStack(spacing: 30) {
            if store.galleryDetail != nil {
                if let error = store.loadingState.failed {
                    offlineFallbackNotice(error: error)
                        .padding(.horizontal)
                }
                iosHeaderSection
                DescriptionSection(
                    gallery: store.gallery,
                    galleryDetail: store.galleryDetail ?? .empty,
                    navigateGalleryInfoAction: {
                        store.send(.galleryInfoButtonTapped)
                    }
                )
                ActionSection(
                    galleryDetail: store.galleryDetail ?? .empty,
                    userRating: store.userRating,
                    showUserRating: store.showsUserRating,
                    showUserRatingAction: { store.send(.toggleShowUserRating) },
                    updateRatingAction: { store.send(.updateRating($0)) },
                    confirmRatingAction: { store.send(.confirmRating($0)) },
                    findSimilarAction: {
                        if let trimmedTitle = store.galleryDetail?.trimmedTitle {
                            store.send(.delegate(.pushGallerySearch(trimmedTitle)))
                        }
                    }
                )
                if !store.galleryTags.isEmpty {
                    TagsSection(
                        tags: store.galleryTags, showsImages: store.setting.showImagesInTags,
                        myTags: store.user.myTags, galleryHost: store.setting.galleryHost,
                        voteTagAction: { store.send(.voteTag(tag: $0, weight: $1)) },
                        addToMyTagsAction: { store.send(.addTagToMyTagsTapped(name: $0)) },
                        editInMyTagsAction: { store.send(.editTagInMyTagsTapped(tagID: $0)) },
                        removeFromMyTagsAction: { store.send(.removeTagFromMyTags(tagID: $0)) },
                        navigateSearchAction: { store.send(.tagSearchTapped(keyword: $0, namespace: $1)) },
                        navigateTagDetailAction: { store.send(.tagDetailButtonTapped($0)) },
                        translateAction: {
                            store.tagTranslator.lookup(word: $0, returnOriginal: !store.setting.translateTags)
                        },
                        copyTextAction: { store.send(.copyText($0)) }
                    )
                    .padding(.horizontal)
                }
                if !displayPreviewURLs.isEmpty {
                    previewsSection(isInspectorPresented: store.inspector != nil)
                }
                CommentsSection(
                    comments: store.galleryComments,
                    moderationStore: store.scope(\.moderation, action: \.moderation),
                    moderationAlert: { isPresented in
                        $store.scope(\.moderation.$alert, action: \.moderation.alert)[presentedIf: isPresented]
                    },
                    navigateCommentAction: {
                        store.send(.commentsButtonTapped())
                    },
                    voteAction: { store.send(.voteComment(commentID: $0, vote: $1)) }
                )
            } else if loadingMode == .warmBodyOnly {
                iosHeaderSection
                GalleryDetailBodySkeletonView()
            } else if loadingMode == .coldFullPage {
                GalleryHeaderSkeletonView()
                    .padding(.horizontal)
                GalleryDetailBodySkeletonView(suppressesAccessibilityContainer: true)
            }
        }
        #endif
    }

    #if os(macOS) || os(visionOS)
    private func macHeroHeader(isDetailLoading: Bool) -> some View {
        MacGalleryHeroHeader(
            gallery: store.gallery,
            galleryDetail: store.galleryDetail ?? .empty,
            downloadBadge: store.downloadBadge,
            downloadNeedsRepair: store.downloadNeedsRepair,
            downloadFolders: store.downloadFolders,
            isPreparingDownload: store.isPreparingDownload,
            canDownload: !store.gallery.id.isEmpty
                && (store.setting.galleryHost == .ehentai || didLogin),
            displayJapaneseTitle: store.setting.displayJapaneseTitle,
            showFullTitle: store.showsFullTitle,
            showFullTitleAction: { store.send(.toggleShowFullTitle) },
            downloadAction: { handleDownloadAction() },
            downloadToFolderAction: { store.send(.startDownload($0)) },
            manageFoldersAction: { store.send(.folderManagerButtonTapped) },
            createDefaultFolderAction: { store.send(.createDefaultFolder) },
            favorAction: { store.send(.favorGallery($0)) },
            unfavorAction: { store.send(.unfavorGallery) },
            changeCategoryAction: { store.send(.changeFavoriteCategory($0)) },
            openFavoriteCategoryPickerAction: { store.send(.openFavoriteCategoryPicker) },
            readingProgress: store.readingProgress,
            isReaderOnScreen: isReaderOnScreen,
            navigateReadingAction: {
                readingOrigin = .headerRead
                readerHeroOrigin = .headerCover(gid: store.gallery.gid)
                lastReaderPage = nil
                store.send(.openReading)
            },
            readButtonFocus: $readButtonFocused,
            favoriteButtonFocus: $favoriteButtonFocused,
            navigateUploaderAction: {
                if let uploader = store.galleryDetail?.uploader {
                    let keyword = "uploader:" + "\"\(uploader)\""
                    store.send(.delegate(.pushGallerySearch(keyword)))
                }
            },
            copyTextAction: { store.send(.copyText($0)) },
            userRating: store.userRating,
            showUserRating: store.showsUserRating,
            showUserRatingAction: { store.send(.toggleShowUserRating) },
            updateRatingAction: { store.send(.updateRating($0)) },
            confirmRatingAction: { store.send(.confirmRating($0)) },
            findSimilarAction: {
                if let trimmedTitle = store.galleryDetail?.trimmedTitle {
                    store.send(.delegate(.pushGallerySearch(trimmedTitle)))
                }
            },
            onHeroTitleVisibilityChange: { isVisible in
                isHeaderVisible = isVisible
            },
            isDetailLoading: isDetailLoading,
            onExtractedColorsChange: { colors in
                macHeroColors = colors
            },
            macOpenDownloadMenuRequestID: store.macOpenDownloadMenuRequestID,
            macOpenFavoriteMenuRequestID: store.macOpenFavoriteMenuRequestID
        )
        .environment(\.readerHeroNamespace, readerHeroNamespace)
        .environment(\.heroMountedRegistry, readerMountedRegistry)
    }
    #else
    private var iosHeaderSection: some View {
        HeaderSection(
            gallery: store.gallery,
            galleryDetail: store.galleryDetail ?? .empty,
            downloadBadge: store.downloadBadge,
            downloadNeedsRepair: store.downloadNeedsRepair,
            downloadFolders: store.downloadFolders,
            isPreparingDownload: store.isPreparingDownload,
            canDownload: !store.gallery.id.isEmpty
                && (store.setting.galleryHost == .ehentai || didLogin),
            displayJapaneseTitle: store.setting.displayJapaneseTitle,
            showFullTitle: store.showsFullTitle,
            showFullTitleAction: { store.send(.toggleShowFullTitle) },
            downloadAction: { handleDownloadAction() },
            downloadToFolderAction: {
                store.send(.startDownload($0))
            },
            manageFoldersAction: { store.send(.folderManagerButtonTapped) },
            createDefaultFolderAction: { store.send(.createDefaultFolder) },
            favorAction: { store.send(.favorGallery($0)) },
            unfavorAction: { store.send(.unfavorGallery) },
            readingProgress: store.readingProgress,
            isReaderOnScreen: isReaderOnScreen,
            navigateReadingAction: {
                readingOrigin = .headerRead
                readerHeroOrigin = .headerCover(gid: store.gallery.gid)
                lastReaderPage = nil
                store.send(.openReading)
            },
            readButtonFocus: $readButtonFocused,
            navigateUploaderAction: {
                if let uploader = store.galleryDetail?.uploader {
                    let keyword = "uploader:" + "\"\(uploader)\""
                    store.send(.delegate(.pushGallerySearch(keyword)))
                }
            },
            copyTextAction: { store.send(.copyText($0)) },
            changeCategoryAction: { store.send(.changeFavoriteCategory($0)) },
            openFavoriteCategoryPickerAction: { store.send(.openFavoriteCategoryPicker) },
            favoriteButtonFocus: $favoriteButtonFocused,
            macOpenDownloadMenuRequestID: store.macOpenDownloadMenuRequestID,
            macOpenFavoriteMenuRequestID: store.macOpenFavoriteMenuRequestID
        )
        .environment(\.readerHeroNamespace, readerHeroNamespace)
        .environment(\.heroMountedRegistry, readerMountedRegistry)
        .padding(.horizontal)
        .onGeometryChange(for: Bool.self) { geometry in
            guard let viewport = geometry.bounds(of: .scrollView(axis: .vertical)) else { return true }
            return viewport.intersects(CGRect(origin: .zero, size: geometry.size))
        } action: { isVisible in
            isHeaderVisible = isVisible
        }
    }
    #endif

    private func previewsSection(isInspectorPresented: Bool) -> some View {
        PreviewsSection(
            gid: store.gallery.gid,
            pageCount: store.galleryDetail?.pageCount ?? 0,
            previewURLs: displayPreviewURLs,
            isInspectorPresented: isInspectorPresented,
            navigatePreviewsAction: {
                store.send(.previewsButtonTapped)
            },
            navigateReadingAction: {
                readingOrigin = .inlinePreview
                readerHeroOrigin = .previewPage(gid: store.gallery.gid, page: $0)
                lastReaderPage = $0
                store.send(.updateReadingProgress($0))
                store.send(.openReading)
            }
        )
        .environment(\.readerHeroNamespace, readerHeroNamespace)
        .environment(\.heroMountedRegistry, readerMountedRegistry)
    }

    @ViewBuilder
    private var inspectorContent: some View {
        if let inspectorStore = $store.scope(\.$inspector, action: \.inspector).wrappedValue {
            GalleryInspectorView(
                store: inspectorStore,
                gid: gid,
                token: store.gallery.token,
                galleryURL: store.gallery.galleryURL,
                archiveURL: store.galleryDetail?.archiveURL,
                isLoading: store.galleryDetail == nil && store.loadingState.failed == nil,
                onSelectTab: { tab in
                    switch tab {
                    case .comments:
                        store.send(.commentsButtonTapped())
                    case .archives:
                        store.send(.archivesButtonTapped)
                    case .torrents:
                        store.send(.torrentsButtonTapped)
                    case .galleryInfo:
                        store.send(.galleryInfoButtonTapped)
                    }
                }
            )
        }
    }

    func modalModifiers<Content: View>(@ContentBuilder content: () -> Content) -> some View {
        primaryModalModifiers(content: content)
            // EhPanda's Report form; it presents the site's page itself when asked (18.1 D-01, P-7).
            .sheet(item: $store.scope(\.$destination, action: \.destination).reportForm) { store in
                ReportFormView(store: store)
                    .privacyMask()
                    #if os(macOS)
                    .frame(minWidth: 440, idealWidth: 500, minHeight: 500, idealHeight: 580)
                    #endif
            }
            // Add Tag, from a tag's Add to My Tags (design approved 2026-11-22).
            .sheet(item: $store.scope(\.$destination, action: \.destination).myTagEditor) { store in
                MyTagEditorView(store: store)
                    .privacyMask()
                    #if os(macOS)
                    .frame(minWidth: 400, idealWidth: 460, minHeight: 360, idealHeight: 440)
                    #endif
            }
            #if !os(macOS)
            .sheet(item: $store.destination.newDawn) { greeting in
                NewDawnView(greeting: greeting.wrappedValue)
                    .privacyMask()
            }
            .sheet(item: $store.destination.tagDetail, id: \.title) { detail in
                TagDetailView(detail: detail.wrappedValue)
                    .privacyMask()
            }
            .sheet(item: $store.destination.errorInfo) { errorInfo in
                ErrorInfoView(errorInfo: errorInfo.wrappedValue)
                    .privacyMask()
            }
            #endif
            .sheet(
                item: $store.destination.favoriteCategoryPicker,
                id: \.self,
                onDismiss: { favoriteButtonFocused = true }
            ) { behavior in
                FavoriteCategoryPickerSheet(
                    user: store.user,
                    behavior: behavior.wrappedValue
                ) { slot in
                    store.send(.favoriteCategoryPickerSelected(slot))
                }
                .privacyMask()
            }
    }

    private func primaryModalModifiers<Content: View>(@ContentBuilder content: () -> Content) -> some View {
        let resolvedReaderID = readerMountedRegistry.resolvedReaderSourceID(
            origin: readerHeroOrigin,
            currentPage: lastReaderPage
        )
        return content()
            .platformFullScreenCover(
                item: $store.scope(\.$destination, action: \.destination).reading,
                onDismiss: {
                    isReaderOnScreen = false
                    if readingOrigin == .headerRead {
                        readButtonFocused = true
                    }
                    readingOrigin = nil
                    readerHeroOrigin = nil
                    lastReaderPage = nil
                }
            ) { store in
                ReadingView(store: store)
                    .privacyMask()
                    .platformHeroNavigationTransition(
                        sourceID: resolvedReaderID,
                        in: readerHeroNamespace,
                        isZoomEnabled: !reduceMotion && resolvedReaderID != nil
                    )
            }
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).archives
            ) { archivesStore in
                ArchivesView(
                    store: archivesStore,
                    gid: gid,
                    galleryURL: store.gallery.galleryURL,
                    archiveURL: store.galleryDetail?.archiveURL,
                    isDetailLoading: store.loadingState == .loading && store.galleryDetail == nil
                )
                .privacyMask()
            }
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).torrents
            ) { store in
                TorrentsView(
                    store: store,
                    gid: gid,
                    token: self.store.gallery.token
                )
                .privacyMask()
            }
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).folderManager
            ) { store in
                FolderManagerView(store: store)
                    .privacyMask()
                    #if os(macOS)
                    .frame(minWidth: 440, idealWidth: 480, minHeight: 400, idealHeight: 480)
                    #endif
            }
            .sheet(item: $store.destination.share, id: \.absoluteString) { url in
                ActivityView(activityItems: [url.wrappedValue])
                    .platformScrollEdgeEffect(.soft, for: .top)
                    .privacyMask()
            }
    }

}

// MARK: Actions
private extension GalleryView {
    private func handleDownloadAction() {
        switch store.downloadBadge?.status {
        case nil:
            // Starting a new download requires picking a folder; the download
            // button presents a folder menu for this case instead.
            break
        case .queued, .active, .inactive:
            store.send(.toggleDownloadPause)
        case .completed:
            store.send(.deleteDownloadButtonTapped)
        case .error:
            store.send(.retryDownloadButtonTapped(store.downloadNeedsRepair ? .repair : .redownload))
        case .updateAvailable:
            store.send(.retryDownloadButtonTapped(.update))
        }
    }

    private func runLaunchAutomationIfNeeded() {
        store.send(.runLaunchAutomationIfNeeded)
    }

    @ContentBuilder private func offlineFallbackNotice(error: AppError) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(
                .savedDetails,
                systemSymbol: .wifiExclamationmark
            )
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.orange)
            if error.isRetryable != false {
                Button(.RLocalizable.retry) {
                    store.send(.fetchGalleryDetail)
                }
                .platformGlassButtonStyle()
                .buttonBorderShape(.capsule)
                .interactiveHover(.highlight, in: .capsule)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.regularMaterial, in: .rect(cornerRadius: 18))
    }
}

#Preview("Loaded") {
    NavigationStack {
        GalleryView(
            store: .init(
                initialState: {
                    var state = GalleryReducer.State(gallery: .preview)
                    state.galleryDetail = .preview
                    return state
                }(),
                reducer: GalleryReducer.init
            ),
            gid: .init()
        )
    }
}
