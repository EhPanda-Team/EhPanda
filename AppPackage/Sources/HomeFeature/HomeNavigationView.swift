import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import GalleryFeature
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// Renders a pushed destination from `HomePath` inside a `NavigationStack`.
@MainActor @ViewBuilder
public func homeDestination(_ store: StoreOf<HomePath>) -> some View {
    switch store.case {
    case .frontPage(let store):
        FrontPageView(store: store)
    case .popular(let store):
        PopularView(store: store)
    case .toplists(let store):
        ToplistsView(store: store)
    case .watched(let store):
        WatchedView(store: store)
    case .history(let store):
        HistoryView(store: store)
    case .gallery(let store):
        galleryDestination(store)
    }
}

/// Each folded pane owns its navigation bar, so the other pane's scroll cannot resize its title.
struct HomePrimaryNavigationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    @Environment(\.isMacTabActive) private var isMacTabActive
    @Bindable var store: StoreOf<HomeReducer>
    let showsSplitHome: Bool
    var embedsNavigationStack = true

    var body: some View {
        let hidesTitle = store.device == .pad && tabBarPlacement == .topBar
        if embedsNavigationStack {
            NavigationStack(path: $store.scope(\.path, action: \.path)) {
                rootContent
                    .toolbarTitleDisplayMode(hidesTitle ? .inline : .platformInlineLarge)
                    .navigationTitle(.RLocalizable.home)
                    .toolbar(removing: hidesTitle ? .title : nil)
                    .toolbar {
                        if !showsSplitHome {
                            HomeReloadToolbarItem(store: store)
                        }
                    }
            } destination: { store in
                homeDestination(store)
            }
            .platformScrollEdgeEffect(tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom)
        } else {
            rootContent
                .background {
                    if isMacTabActive {
                        Color.clear
                            .toolbarTitleDisplayMode(hidesTitle ? .inline : .platformInlineLarge)
                            .navigationTitle(.RLocalizable.home)
                            .toolbar(removing: hidesTitle ? .title : nil)
                            .toolbar {
                                if !showsSplitHome {
                                    HomeReloadToolbarItem(store: store)
                                }
                            }
                    }
                }
                .platformScrollEdgeEffect(tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom)
        }
    }

    private var rootContent: some View {
        HomeSectionsView(store: store, pane: showsSplitHome ? .left : nil)
            .revealed(revealsSections)
            // Keyed on the loading state, this animates the scroll content only (the overlays are
            // attached after it): `fetchPopularGalleriesDone` settles the state and lands the
            // galleries in one action, so what it drives is the card section's insertion, which
            // pushes the sections below it down — position motion, instant under Reduce Motion
            // (D-29). The whole-content fade above and the overlays' fades are crossfades and stay.
            .animation(reduceMotion ? nil : .default, value: sectionsMotionValue)
            .skeletonOverlay(isShowing: showsInitialSkeleton) {
                HomeSkeletonView()
            }
            .overlay {
                let error = store.popularLoadingState.failed
                ErrorView(error: error ?? .unknown) {
                    store.send(.fetchAllGalleries)
                }
                .animation(.default) {
                    $0.visible(showsPopularError)
                }
            }
            .onChange(of: store.homeFilterValue) {
                store.send(.filtersChanged)
            }
            // UIKit merges this bar into the iPad top tab bar only while the stack is the tab's sole
            // child controller. The sheet presenter is a controller, so beside the stack it would drop
            // the bar and Reload onto a row of their own; inside the root content it does not.
            .background {
                @UIBindable var presentationStore = store
                HomePaneSheet(
                    item: $presentationStore.scope(\.$sheet, action: \.sheet),
                    viewport: store.viewportSize,
                    usesSplitLayout: store.usesSplitLayout,
                    side: { $0.side },
                    onDismiss: { store.send(.sheetDismissed) }
                ) { sheetStore in
                    HomeSheetView(
                        store: sheetStore, viewport: store.viewportSize, usesSplitLayout: store.usesSplitLayout
                    )
                }
            }
    }

    static func showsInitialSkeleton(
        popularLoadingState: LoadingState,
        popularIsEmpty: Bool,
        hasOtherSections: Bool
    ) -> Bool {
        popularLoadingState == .loading && popularIsEmpty && !hasOtherSections
    }

    private var showsInitialSkeleton: Bool {
        Self.showsInitialSkeleton(
            popularLoadingState: store.popularLoadingState,
            popularIsEmpty: store.popularGalleries.isEmpty,
            hasOtherSections: hasOtherSections
        )
    }

    private var hasOtherSections: Bool {
        !store.frontPageGalleries.isEmpty || store.toplistsGalleries.values.contains(where: { !$0.isEmpty })
    }

    private var showsPopularError: Bool {
        store.popularGalleries.isEmpty && store.popularLoadingState.failed != nil && !hasOtherSections
    }

    private var revealsSections: Bool {
        let hasSettled = !store.popularGalleries.isEmpty
            || store.popularLoadingState.failed != nil
            || hasOtherSections
        return hasSettled && !showsPopularError
    }

    private var sectionsMotionValue: HomeSectionsMotionValue {
        HomeSectionsMotionValue(loadingState: store.popularLoadingState, filter: store.homeFilterValue)
    }
}

private struct HomeSectionsMotionValue: Equatable {
    let loadingState: LoadingState
    let filter: SiteListFilter
}

struct HomeToplistsNavigationView: View {
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    @Bindable var store: StoreOf<HomeReducer>

    var body: some View {
        NavigationStack {
            HomeSectionsView(store: store, pane: .right)
                .toolbarTitleDisplayMode(.platformInlineLarge)
                .navigationTitle(.toplists)
                .toolbar {
                    ToolbarItem(placement: .platformTopBarTrailing) {
                        Button(.showAll) { store.send(.sectionTapped(.toplists)) }
                    }
                    HomeReloadToolbarItem(store: store)
                }
                .refreshable { await store.send(.fetchAllToplistsGalleries).finish() }
        }
        .platformScrollEdgeEffect(tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom)
    }
}

/// The refresh action belongs to all of Home; the outermost pane hosts its native toolbar item.
private struct HomeReloadToolbarItem: ToolbarContent {
    var store: StoreOf<HomeReducer>

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            Button {
                store.send(.fetchAllGalleries)
            } label: {
                Label(.reload, systemSymbol: .arrowCounterclockwise)
            }
            #if os(macOS)
            .disabled(store.popularLoadingState == .loading)
            #endif
            .visible(store.popularLoadingState != .loading)
            .overlay {
                ProgressView()
                    #if os(macOS)
                    .controlSize(.small)
                    #endif
                    .visible(store.popularLoadingState == .loading)
            }
        }
    }
}
