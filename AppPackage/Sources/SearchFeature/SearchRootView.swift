import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import FiltersFeature
import GalleryFeature
import QuickSearchFeature
import Resources
public import SwiftUI

/// Renders a pushed destination from `SearchPath` inside a `NavigationStack`.
@MainActor @ViewBuilder
public func searchRootDestination(_ store: StoreOf<SearchPath>) -> some View {
    switch store.case {
    case .search(let store):
        SearchView(store: store)
    case .gallery(let store):
        galleryDestination(store)
    }
}

public struct SearchRootView: View {
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    #if os(macOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @Bindable private var store: StoreOf<SearchRootReducer>
    private let embedsNavigationStack: Bool
    @State private var containerHeight: CGFloat = 0

    public init(store: StoreOf<SearchRootReducer>, embedsNavigationStack: Bool = true) {
        self.store = store
        self.embedsNavigationStack = embedsNavigationStack
    }

    public var body: some View {
        if embedsNavigationStack {
            NavigationStack(path: $store.scope(\.path, action: \.path)) {
                rootContent
            } destination: { store in
                searchRootDestination(store)
            }
            .platformScrollEdgeEffect(tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom)
        } else {
            rootContent
                .platformScrollEdgeEffect(tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom)
        }
    }

    private var rootContent: some View {
        ScrollView {
            SuggestionsPanel(
                historyKeywords: store.historyKeywords.reversed(),
                historyGalleries: store.historyGalleries,
                hasGalleryHistory: !store.galleryHistory.isEmpty,
                savedSearches: store.savedSearches,
                containerHeight: containerHeight,
                navigateGalleryAction: {
                    store.send(.galleryHeroTapped(
                        $0, heroOrigin: GalleryHeroID(scope: .recentGallery, gid: $0.gid)
                    ))
                },
                navigateQuickSearchAction: { store.send(.quickSearchButtonTapped) },
                searchKeywordAction: { keyword in
                    store.send(.setKeyword(keyword))
                    store.send(.pushSearch)
                },
                removeKeywordAction: { store.send(.removeHistoryKeyword($0)) },
                removeAllKeywordsAction: { store.send(.removeAllHistoryKeywords) },
                removeAllGalleriesAction: { store.send(.removeAllHistoryGalleries) }
            )
            #if os(macOS)
            .environment(\.horizontalSizeClass, horizontalSizeClass ?? .regular)
            #endif
        }
        .scrollIndicators(.hidden)
        .platformScrollEdgeEffect(.soft, for: .top)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) {
            containerHeight = $0
        }
        #if !os(macOS)
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).filters
        ) { store in
            FiltersView(store: store)
                .privacyMask()
        }
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).quickSearch
        ) { store in
            QuickSearchView(store: store) { keyword in
                self.store.send(.destination(.dismiss))
                self.store.send(.setKeyword(keyword))
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.store.send(.pushSearch)
                }
            }
            .privacyMask()
        }
        #endif
        .sheet(
            item: $store.scope(\.$destination, action: \.destination).imageSearch
        ) { store in
            ImageSearchView(store: store)
                .privacyMask()
        }
        .searchable(text: $store.keyword, placement: .platformDrawerAlwaysVisible)
        .macFindFocusable()
        .searchSuggestions {
            TagSuggestionView(
                keyword: $store.keyword, translations: store.tagTranslator.translations,
                showsImages: store.setting.showImagesInTags, isEnabled: store.setting.showTagsSearchSuggestion
            )
        }
        .onSubmit(of: .search) {
            store.send(.pushSearch)
        }
        .toolbar(content: toolbar)
        .toolbarTitleDisplayMode(.platformInlineLarge)
        .navigationTitle(.RLocalizable.search)
    }

    @ContentBuilder private func toolbar() -> some ToolbarContent {
        ToolbarItem(placement: .platformTopBarTrailing) {
            ImageSearchButton {
                store.send(.imageSearchButtonTapped)
            }
            #if !os(macOS)
            .keyboardShortcut("i", modifiers: [.command, .shift])
            #endif
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            QuickSearchButton {
                store.send(.quickSearchButtonTapped)
            }
            #if os(macOS)
            .macQuickSearchPopover(
                store: $store.scope(\.$destination, action: \.destination).quickSearch,
                searchAction: { keyword in
                    store.send(.destination(.dismiss))
                    store.send(.setKeyword(keyword))
                    store.send(.pushSearch)
                },
                content: { $0.privacyMask() }
            )
            #endif
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            FiltersButton {
                store.send(.filtersButtonTapped)
            }
            #if os(macOS)
            .macFiltersPopover(
                store: $store.scope(\.$destination, action: \.destination).filters,
                content: { $0.privacyMask() }
            )
            #endif
        }
    }
}

// MARK: SuggestionsPanel
private struct SuggestionsPanel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let historyKeywords: [String]
    private let historyGalleries: [Gallery]
    private let hasGalleryHistory: Bool
    private let savedSearches: [SavedSearch]
    private let containerHeight: CGFloat
    private let navigateGalleryAction: (Gallery) -> Void
    private let navigateQuickSearchAction: () -> Void
    private let searchKeywordAction: (String) -> Void
    private let removeKeywordAction: (String) -> Void
    private let removeAllKeywordsAction: () -> Void
    private let removeAllGalleriesAction: () -> Void

    init(
        historyKeywords: [String], historyGalleries: [Gallery], hasGalleryHistory: Bool,
        savedSearches: [SavedSearch], containerHeight: CGFloat,
        navigateGalleryAction: @escaping (Gallery) -> Void,
        navigateQuickSearchAction: @escaping () -> Void,
        searchKeywordAction: @escaping (String) -> Void,
        removeKeywordAction: @escaping (String) -> Void,
        removeAllKeywordsAction: @escaping () -> Void,
        removeAllGalleriesAction: @escaping () -> Void
    ) {
        self.historyKeywords = historyKeywords
        self.historyGalleries = historyGalleries
        self.hasGalleryHistory = hasGalleryHistory
        self.savedSearches = savedSearches
        self.containerHeight = containerHeight
        self.navigateGalleryAction = navigateGalleryAction
        self.navigateQuickSearchAction = navigateQuickSearchAction
        self.searchKeywordAction = searchKeywordAction
        self.removeKeywordAction = removeKeywordAction
        self.removeAllKeywordsAction = removeAllKeywordsAction
        self.removeAllGalleriesAction = removeAllGalleriesAction
    }

    /// Each section inserts or removes whole rows as saved searches, keywords and galleries come and go —
    /// position motion, so the diffs land instantly under Reduce Motion (D-29).
    private var listAnimation: Animation? {
        reduceMotion ? nil : .default
    }

    var body: some View {
        let sections = Group {
            HistoryKeywordsSection(
                keywords: historyKeywords,
                searchAction: searchKeywordAction,
                removeAction: removeKeywordAction,
                removeAllAction: removeAllKeywordsAction
            )
            HistoryGalleriesSection(
                galleries: historyGalleries, hasHistory: hasGalleryHistory,
                navigationAction: navigateGalleryAction,
                removeAllAction: removeAllGalleriesAction
            )
            SavedSearchesSection(
                savedSearches: savedSearches,
                showAllAction: navigateQuickSearchAction,
                searchAction: searchKeywordAction
            )
        }
        VStack(spacing: 64) {
            ForEach(sections: sections) { section in
                SearchSuggestionSection(section: section)
            }
        }
        // Keep rows at their intrinsic height before applying the sparse-content viewport floor.
        .fixedSize(horizontal: false, vertical: true)
        // The padding counts within the floor: outside it, sparse content was always the viewport plus 32 pt and
        // scrolled by that much (19-26).
        .padding(.vertical)
        // Keep the panel at least as tall as its scroll viewport when content is sparse.
        .frame(maxWidth: .infinity, minHeight: containerHeight, alignment: .top)
        .animation(listAnimation, value: savedSearches)
        .animation(listAnimation, value: historyGalleries)
        .animation(listAnimation, value: historyKeywords)
    }
}

// MARK: SavedSearchesSection
private struct SavedSearchesSection: View {
    private let savedSearches: [SavedSearch]
    private let showAllAction: () -> Void
    private let searchAction: (String) -> Void

    init(
        savedSearches: [SavedSearch],
        showAllAction: @escaping () -> Void,
        searchAction: @escaping (String) -> Void
    ) {
        self.savedSearches = savedSearches
        self.showAllAction = showAllAction
        self.searchAction = searchAction
    }

    private var keywords: [WrappedKeyword] {
        savedSearches
            .map {
                .init(
                    keyword: $0.effectiveSearchText,
                    displayText: !$0.content.isEmpty ? $0.name : ""
                )
            }
            .removeDuplicates()
    }

    var body: some View {
        Section {
            if savedSearches.isEmpty {
                Text(.quickSearchEmpty)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                    .padding(.horizontal)
            } else {
                DoubleVerticalKeywordsStack(keywords: keywords, searchAction: searchAction)
            }
        } header: {
            Text(.RLocalizable.quickSearch)
        }
        .sectionActions {
            Button(action: showAllAction) {
                Text(.showAll)
                    .frame(minWidth: 24, minHeight: 24)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            .interactiveHover(.highlight, in: HoverTextCapsule())
        }
    }
}

// MARK: HistoryKeywordsSection
private struct HistoryKeywordsSection: View {
    private let keywords: [String]
    private let searchAction: (String) -> Void
    private let removeAction: (String) -> Void
    private let removeAllAction: () -> Void

    init(
        keywords: [String], searchAction: @escaping (String) -> Void,
        removeAction: @escaping (String) -> Void, removeAllAction: @escaping () -> Void
    ) {
        self.keywords = keywords
        self.searchAction = searchAction
        self.removeAction = removeAction
        self.removeAllAction = removeAllAction
    }

    var body: some View {
        Section {
            if keywords.isEmpty {
                Text(.recentSearchesEmpty)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                    .padding(.horizontal)
            } else {
                DoubleVerticalKeywordsStack(
                    keywords: keywords.map(WrappedKeyword.init),
                    searchAction: searchAction,
                    removeAction: removeAction
                )
            }
        } header: {
            Text(.recentSearches)
        }
        .sectionActions {
            RemoveSearchHistoryButton(
                message: .removeSearchesConfirmation, isEmpty: keywords.isEmpty,
                identifier: AccessibilityIdentifiers.searchRemoveAllKeywords, action: removeAllAction
            )
        }
    }
}

// MARK: HistoryGalleriesSection
private struct HistoryGalleriesSection: View {
    @Environment(\.galleryHeroNamespace) private var galleryHeroNamespace
    private let galleries: [Gallery]
    private let hasHistory: Bool
    private let navigationAction: (Gallery) -> Void
    private let removeAllAction: () -> Void
    @State private var keeper = LeadingGalleryKeeper()

    /// The gap between two cards, and the inset the row rests at.
    private static let spacing: CGFloat = 8
    private static let inset: CGFloat = 16

    init(
        galleries: [Gallery], hasHistory: Bool, navigationAction: @escaping (Gallery) -> Void,
        removeAllAction: @escaping () -> Void
    ) {
        self.galleries = galleries
        self.hasHistory = hasHistory
        self.navigationAction = navigationAction
        self.removeAllAction = removeAllAction
    }

    var body: some View {
        Section {
            if galleries.isEmpty {
                Text(.recentlyViewedEmpty)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                    .padding(.horizontal)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: Self.spacing) {
                        ForEach(galleries) { gallery in
                            Button {
                                navigationAction(gallery)
                            } label: {
                                GalleryHistoryCell(gallery: gallery)
                                    .tint(.primary).multilineTextAlignment(.leading)
                            }
                            .buttonStyle(.plain)
                            .interactiveHover(.highlight, in: GalleryTileHoverShape(outset: 3))
                            .platformMatchedTransitionSource(
                                id: GalleryHeroID(scope: .recentGallery, gid: gallery.gid),
                                in: galleryHeroNamespace,
                                clipShape: .rect(cornerRadius: 10, style: .continuous)
                            )
                            .frame(maxHeight: .infinity, alignment: .top)
                            .onGeometryChange(for: CGFloat.self, of: \.size.width) { keeper.cardWidth = $0 }
                            .recordsLeadingEdge(of: gallery.id)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollTargetLayout()
                    .background {
                        LeadingGalleryAnchor(
                            keeper: keeper, galleryIDs: galleries.map(\.id), spacing: Self.spacing, inset: Self.inset
                        )
                    }
                    // The cards take their new places at once: the row's offset moves with them, and a slide would
                    // show the cards that stay put moving.
                    .transaction(value: galleries.map(\.id)) { $0.animation = nil }
                }
                // Coasts as before, then settles with the nearest card's leading edge on the content
                // margin: the 16pt inset the first card already rests at (8pt spacer plus the 8pt
                // stack spacing it used to have).
                .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
                .contentMargins(.horizontal, Self.inset, for: .scrollContent)
                .scrollIndicators(.hidden)
                // A hovered card draws its background past the row's edges, which the scroll view would otherwise cut
                // off.
                .scrollClipDisabled()
            }
        } header: {
            Text(.recentlyViewed)
        }
        .sectionActions {
            RemoveSearchHistoryButton(
                message: .removeSeenConfirmation, isEmpty: !hasHistory,
                identifier: AccessibilityIdentifiers.searchRemoveAllGalleries, action: removeAllAction
            )
        }
    }
}

private struct SearchSuggestionSection: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let section: SectionConfiguration

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let headingLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout())
            headingLayout {
                HStack {
                    section.header
                }
                .font(.title3.bold())
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)

                section.actions
                    .font(.subheadline)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal)

            section.content
        }
    }
}

private struct RemoveSearchHistoryButton: View {
    @State private var isConfirming = false
    let message: LocalizedStringResource
    let isEmpty: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button {
            isConfirming = true
        } label: {
            Text(.removeAll)
                .frame(minWidth: 24, minHeight: 24)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(isEmpty ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.tint))
        .interactiveHover(.highlight, in: HoverTextCapsule())
        .disabled(isEmpty)
        .accessibilityIdentifier(identifier)
        .confirmationDialog(message, isPresented: $isConfirming, titleVisibility: .visible) {
            Button(.removeAll, role: .destructive, action: action)
        }
    }
}

#Preview("Initial") {
    SearchRootView(
        store: .init(
            initialState: {
                var state = SearchRootReducer.State()
                state.historyGalleries = Gallery.previews(count: 5)
                return state
            }(),
            reducer: SearchRootReducer.init
        )
    )
}
