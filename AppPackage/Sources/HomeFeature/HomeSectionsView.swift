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
        ScrollView(showsIndicators: false) {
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
                    if store.showsToplists {
                        toplists.padding(.vertical)
                    } else if pane == .right {
                        hiddenToplists
                    }
                }
                if pane != .right {
                    other.padding(.vertical)
                }
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .onVisibleViewportChange { viewport = $0 }
        .accessibilityIdentifier(identifier)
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

    @ViewBuilder
    private var slideshow: some View {
        if store.showsCarousel {
            CardSlideSection(
                galleries: store.visiblePopularGalleries,
                pageIndex: $store.cardPageIndex,
                currentID: store.currentCardID,
                colors: store.cardColors,
                carouselSize: viewport,
                showsRichInformation: pane == nil,
                maximumCardHeight: GalleryViewport(
                    size: viewport, isRegularWidth: horizontalSizeClass == .regular
                ).maximumSlideshowHeight,
                navigateAction: { store.send(.galleryTapped($0, from: .left)) },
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
        if store.showsCoverWall {
            CoverWallSection(
                galleries: store.visibleFrontPageGalleries,
                isLoading: store.frontPageLoadingState == .loading,
                showsRichInformation: true,
                maximumCoverHeight: maximumFrontPageCoverHeight,
                navigateAction: { store.send(.galleryTapped($0, from: .left)) },
                showAllAction: { store.send(.sectionTapped(.frontPage)) },
                reloadAction: { store.send(.fetchFrontPageGalleries) }
            )
        }
    }

    private var maximumFrontPageCoverHeight: CGFloat? {
        let galleryViewport = GalleryViewport(size: viewport, isRegularWidth: horizontalSizeClass == .regular)
        if pane != nil {
            return min(heroCoverSize.height, max(0, galleryViewport.maximumSlideshowHeight - 40))
        }
        return galleryViewport.isLarge ? nil : compactCoverSize.height
    }

    private var toplists: some View {
        ToplistsSection(
            galleries: visibleToplistsGalleries,
            isLoading: !store.toplistsLoadingState.values.allSatisfy({ $0 != .loading }),
            stacksSixGalleries: store.usesSplitLayout,
            showsRichInformation: true,
            showsHeading: pane != .right,
            navigateAction: { store.send(.galleryTapped($0, from: .right)) },
            showAllAction: { store.send(.sectionTapped(.toplists)) },
            reloadAction: { store.send(.fetchAllToplistsGalleries) }
        )
    }

    private var visibleToplistsGalleries: [Int: [Gallery]] {
        let filter = store.siteListFilter
        return store.toplistsGalleries.mapValues({ filter.visible($0) })
    }

    private var other: some View {
        MiscGridSection(
            showsRichInformation: true,
            navigateAction: { store.send(.miscTapped($0)) }
        )
    }
}
