import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import SwiftUI

struct HomeSectionsView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @GalleryCoverMetrics(.homeCompact) private var compactCoverSize
    @GalleryCoverMetrics(.hero) private var heroCoverSize
    @Bindable var store: StoreOf<HomeReducer>
    var pane: HomePane?
    @State private var viewport: CGSize = .zero

    var body: some View {
        #if os(macOS)
        Group {
            if store.isFilteredEmpty {
                filteredEmpty
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                sectionsScrollView
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .onVisibleViewportChange { viewport = $0 }
        .accessibilityIdentifier(identifier)
        #else
        sectionsScrollView
            .platformScrollEdgeEffect(.soft, for: .top)
            .onVisibleViewportChange { viewport = $0 }
            .accessibilityIdentifier(identifier)
        #endif
    }

    private var sectionsScrollView: some View {
        let toplistsColumns = pane != .left ? store.toplistsColumnGalleries : [:]
        let isToplistsLoading = !store.toplistsLoadingState.values.allSatisfy({ $0 != .loading })
        let showsToplists = ToplistsType.allCases.contains { type in
            ToplistsSection.columnGalleries(index: type.categoryIndex, in: toplistsColumns) != nil
                || ToplistsSection.showsColumnSkeleton(
                    index: type.categoryIndex, in: toplistsColumns, isLoading: isToplistsLoading
                )
        }
        return ScrollView(showsIndicators: false) {
            VStack {
                if pane != .right {
                    if store.isFilteredEmpty {
                        filteredEmpty
                    } else {
                        slideshow.padding(.vertical)
                        frontPage.padding(.vertical)
                    }
                }
                if pane != .left {
                    if showsToplists {
                        toplists(columns: toplistsColumns).padding(.vertical)
                    } else if pane == .right && store.isToplistsFilteredEmpty {
                        hiddenToplists
                    }
                }
                #if !os(macOS)
                if pane != .right {
                    other.padding(.vertical)
                }
                #endif
            }
        }
    }

    private var identifier: String {
        switch pane {
        case .left: AccessibilityIdentifiers.homeLeftPane
        case .right: AccessibilityIdentifiers.homeRightPane
        case nil: AccessibilityIdentifiers.homeSections
        }
    }

    private var filteredEmpty: some View {
        FilteredEmptyView(kind: nil, description: .homeFilteredEmptyDescription, action: nil)
            .padding(.bottom)
    }

    private var hiddenToplists: some View {
        FilteredEmptyView(kind: nil, action: nil)
            .padding(.bottom)
    }

    private var isRegularWidth: Bool {
        #if os(macOS)
        horizontalSizeClass != .compact
        #else
        horizontalSizeClass == .regular
        #endif
    }

    private var effectiveViewport: CGSize {
        viewport.width > 0 ? viewport : store.viewportSize
    }

    @ViewBuilder
    private var slideshow: some View {
        let galleries = store.visiblePopularGalleries
        if !galleries.isEmpty {
            CardSlideSection(
                galleries: galleries,
                pageIndex: $store.cardPageIndex,
                currentID: store.currentCardID,
                colors: store.cardColors,
                carouselSize: effectiveViewport,
                showsRichInformation: pane == nil,
                maximumCardHeight: GalleryViewport(
                    size: effectiveViewport, isRegularWidth: isRegularWidth
                ).maximumSlideshowHeight,
                navigateAction: { store.send(.galleryTapped($0, from: .left)) },
                heroNavigateAction: { store.send(.galleryHeroTapped($0, heroOrigin: $1, from: .left)) },
                webImageSuccessAction: { gid, result in
                    store.send(.analyzeImageColors(gid: gid, result: result))
                }
            )
            .equatable()
            .allowsHitTesting(store.allowsCardHitTesting)
        }
    }

    @ViewBuilder
    private var frontPage: some View {
        let galleries = store.visibleFrontPageGalleries
        if galleries.count > 1 || (galleries.isEmpty && store.frontPageLoadingState == .loading) {
            CoverWallSection(
                galleries: galleries,
                isLoading: store.frontPageLoadingState == .loading,
                showsRichInformation: true,
                maximumCoverHeight: maximumFrontPageCoverHeight,
                navigateAction: {
                    store.send(.galleryHeroTapped(
                        $0, heroOrigin: GalleryHeroID(scope: .homeFrontPage, gid: $0.gid), from: .left
                    ))
                },
                showAllAction: { store.send(.sectionTapped(.frontPage)) },
                reloadAction: { store.send(.fetchFrontPageGalleries) }
            )
        }
    }

    private var maximumFrontPageCoverHeight: CGFloat? {
        let galleryViewport = GalleryViewport(size: effectiveViewport, isRegularWidth: isRegularWidth)
        if pane != nil {
            return min(heroCoverSize.height, max(0, galleryViewport.maximumSlideshowHeight - 40))
        }
        return galleryViewport.isLarge ? nil : compactCoverSize.height
    }

    private func toplists(columns: [Int: [Gallery]]) -> some View {
        ToplistsSection(
            galleries: columns,
            isLoading: !store.toplistsLoadingState.values.allSatisfy({ $0 != .loading }),
            stacksSixGalleries: store.usesSplitLayout,
            showsRichInformation: true,
            showsHeading: pane != .right,
            viewportWidth: effectiveViewport.width > 0 ? effectiveViewport.width : nil,
            navigateAction: { store.send(.galleryTapped($0, from: .right)) },
            heroNavigateAction: { store.send(.galleryHeroTapped($0, heroOrigin: $1, from: .right)) },
            showAllAction: { store.send(.sectionTapped(.toplists)) },
            reloadAction: { store.send(.fetchAllToplistsGalleries) }
        )
    }

    #if !os(macOS)
    private var other: some View {
        MiscGridSection(
            showsRichInformation: true,
            navigateAction: { store.send(.miscTapped($0)) }
        )
    }
    #endif
}
