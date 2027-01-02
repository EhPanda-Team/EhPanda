import AnalyticsClient
public import AppComponents
public import AppModels
public import AppTools
public import ComposableArchitecture
import CookieClient
public import Kingfisher
import LibraryClient
public import ReadingFeature
public import Sharing
public import SwiftUI

@Reducer
public struct HomeReducer: Sendable {
    @CasePathable
    public enum Delegate: Equatable, Sendable {
        /// Asks the app root to open a gallery's detail. The root knows the window's size classes,
        /// so it decides between a modal and `pushGalleryDetail` back to this host.
        case openGalleryDetail(Gallery)
        case openHeroGalleryDetail(Gallery, heroOrigin: GalleryHeroID)
        case openAccount
        case openMacReader(ReadingReducer.State)
    }

    @ObservableState
    public struct State: Equatable {
        /// The carousel card Home first shows: the second, so a neighbor shows on each side.
        public static let initialCardPageIndex = 1
        public static let carouselCapacity = 6
        public static let coverWallCapacity = 25

        @SharedReader(.globalFilter) public var globalFilter: AppModels.Filter
        @SharedReader(.setting) public var setting: Setting
        @SharedReader(.siteFilterRules) public var siteFilterRules: SiteFilterRules
        @SharedReader(.user) public var user: User
        public var path = StackState<HomePath.State>()
        public var device: WindowDevice = .other
        public var viewportSize: CGSize = .zero

        public var usesSplitLayout: Bool {
            guard case .duo = device else { return false }
            return device.supportsLandscapePanes(in: viewportSize)
        }
        @Presents public var sheet: HomeSheetReducer.State?
        var opensAccountAfterSheetDismissal = false
        public var cardPageIndex = Self.initialCardPageIndex
        public var currentCardID = ""
        public var allowsCardHitTesting = true
        public var rawCardColors = [String: [Color]]()
        var cardColors: [Color] {
            rawCardColors[currentCardID] ?? [.clear]
        }

        public var popularGalleries = [Gallery]()
        public var popularLoadingState: LoadingState = .idle
        public var frontPageGalleries = [Gallery]()
        public var frontPageLoadingState: LoadingState = .idle
        public var toplistsGalleries = [Int: [Gallery]]()
        public var toplistsLoadingState = [Int: LoadingState]()
        public var isSignedIn = false

        public init() {}

        public var siteListFilter: SiteListFilter {
            SiteListFilter(rules: siteFilterRules, myTags: isSignedIn ? user.myTags : nil)
        }

        public var popularListFilter: SiteListFilter {
            SiteListFilter(rules: siteFilterRules, myTags: isSignedIn ? user.myTags : nil, popularFilter: globalFilter)
        }

        public var homeFilterValue: SiteListFilter {
            SiteListFilter(rules: siteFilterRules, myTags: user.myTags, popularFilter: globalFilter)
        }

        public var visiblePopularGalleries: [Gallery] {
            Array(popularListFilter.visible(popularGalleries).prefix(Self.carouselCapacity))
        }

        public var visibleFrontPageGalleries: [Gallery] {
            Array(siteListFilter.visible(frontPageGalleries).prefix(Self.coverWallCapacity))
                .removeDuplicates(by: \.trimmedTitle)
        }

        public func visibleToplistsGalleries(index catIndex: Int) -> [Gallery] {
            siteListFilter.visible(toplistsGalleries[catIndex] ?? [])
        }

        public var showsCarousel: Bool {
            !visiblePopularGalleries.isEmpty
        }

        public var showsCoverWall: Bool {
            visibleFrontPageGalleries.count > 1
        }

        public func showsToplistsColumn(index catIndex: Int) -> Bool {
            !visibleToplistsGalleries(index: catIndex).isEmpty
        }

        /// What the Toplists columns show: a loaded period's visible galleries, and nothing for one that failed with
        /// none loaded, which is left out like any other section without data. A period with no entry is still
        /// loading and shows placeholders.
        var toplistsColumnGalleries: [Int: [Gallery]] {
            let filter = siteListFilter
            var columns = toplistsGalleries.mapValues({ filter.visible($0) })
            for (catIndex, loadingState) in toplistsLoadingState
            where loadingState.failed != nil && columns[catIndex] == nil {
                columns[catIndex] = []
            }
            return columns
        }

        public var showsToplists: Bool {
            let columns = toplistsColumnGalleries
            return !ToplistsType.allCases.allSatisfy({ columns[$0.categoryIndex]?.isEmpty == true })
        }

        /// Whether the filter rules alone hid every period's galleries.
        var isToplistsFilteredEmpty: Bool {
            ToplistsType.allCases.allSatisfy({ isToplistsPeriodHidden(index: $0.categoryIndex) })
        }

        public var isFilteredEmpty: Bool {
            popularLoadingState == .idle
                && !popularGalleries.isEmpty
                && !showsCarousel
                && frontPageLoadingState == .idle
                && !frontPageGalleries.isEmpty
                && !showsCoverWall
                && ToplistsType.allCases.allSatisfy({ type in
                    toplistsLoadingState[type.categoryIndex] == .idle
                        && isToplistsPeriodHidden(index: type.categoryIndex)
                })
        }

        func isToplistsPeriodHidden(index catIndex: Int) -> Bool {
            toplistsGalleries[catIndex]?.isEmpty == false && !showsToplistsColumn(index: catIndex)
        }

        /// Shows `galleries` in the order received: ``HomeClient`` arranges the carousel, so the
        /// order is the client's to decide.
        mutating func setPopularGalleries(_ galleries: [Gallery]) {
            popularGalleries = galleries
            syncCard()
        }

        mutating func syncCard() {
            let carousel = visiblePopularGalleries
            guard let lastIndex = carousel.indices.last else {
                currentCardID = ""
                return
            }
            if let currentIndex = carousel.firstIndex(where: { $0.gid == currentCardID }) {
                cardPageIndex = currentIndex
            } else {
                cardPageIndex = min(max(cardPageIndex, 0), lastIndex)
            }
            currentCardID = carousel[cardPageIndex].gid
        }

        mutating func updateSignedIn(_ isSignedIn: Bool) {
            guard self.isSignedIn != isSignedIn else { return }
            self.isSignedIn = isSignedIn
            syncCard()
        }
    }

    public enum Action: BindableAction {
        case binding(BindingAction<State>)
        case onPresented
        case deviceChanged(WindowDevice)
        case viewportChanged(CGSize)
        case delegate(Delegate)
        case galleryTapped(Gallery, from: HomePane = .left)
        case galleryHeroTapped(Gallery, heroOrigin: GalleryHeroID, from: HomePane = .left)
        case pushGalleryDetail(Gallery)
        case pushHeroGalleryDetail(Gallery, heroOrigin: GalleryHeroID)
        case sectionTapped(HomeSectionType)
        case miscTapped(HomeMiscGridType)
        case path(StackActionOf<HomePath>)
        case sheet(PresentationAction<HomeSheetReducer.Action>)
        case sheetDismissed
        case setAllowsCardHitTesting(Bool)
        case analyzeImageColors(gid: String, result: RetrieveImageResult)
        case analyzeImageColorsDone(gid: String, colors: [Color]?)
        case filtersChanged

        case fetchAllGalleries
        case fetchAllToplistsGalleries
        case fetchPopularGalleries
        case fetchPopularGalleriesDone(Result<[Gallery], AppError>)
        case fetchFrontPageGalleries
        case fetchFrontPageGalleriesDone(Result<(pageNumber: PageNumber, galleries: [Gallery]), AppError>)
        case fetchToplistsGalleries(index: Int, pageNum: Int? = nil)
        case fetchToplistsGalleriesDone(
            index: Int, result: Result<(pageNumber: PageNumber, galleries: [Gallery]), AppError>
        )
    }

    // Not `private`: this reducer's body lives in `HomeReducer+Body.swift`, so its dependencies
    // are file-crossing `internal`.
    @Dependency(\.analyticsClient) var analyticsClient
    @Dependency(\.cookieClient) var cookieClient
    @Dependency(\.homeClient) var homeClient
    @Dependency(\.libraryClient) var libraryClient

    public init() {}

    public var body: some Reducer<State, Action> { reducerBody }
}
