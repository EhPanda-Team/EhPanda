import AppComponents
public import AppModels
import AppTools
import AutomationIdentifiers
import CasePathsCore
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
public import SwiftUI

/// Callbacks and session context supplying favorites actions to `GalleryList` rows and grid tiles.
@MainActor
public struct GalleryListFavoriteActions {
    public let isSignedIn: Bool
    public let user: User
    public let onAdd: @MainActor (Gallery, Int) -> Void
    public let onChangeCategory: @MainActor (Gallery, Int) -> Void
    public let onRemove: @MainActor (Gallery) -> Void
    public let onOpenCategoryPicker: @MainActor (Gallery) -> Void

    public init(
        isSignedIn: Bool,
        user: User,
        onAdd: @escaping @MainActor (Gallery, Int) -> Void,
        onChangeCategory: @escaping @MainActor (Gallery, Int) -> Void,
        onRemove: @escaping @MainActor (Gallery) -> Void,
        onOpenCategoryPicker: @escaping @MainActor (Gallery) -> Void
    ) {
        self.isSignedIn = isSignedIn
        self.user = user
        self.onAdd = onAdd
        self.onChangeCategory = onChangeCategory
        self.onRemove = onRemove
        self.onOpenCategoryPicker = onOpenCategoryPicker
    }
}

public struct GalleryList: View {
    @AccessibilityFocusState private var localFocusedGalleryID: String?
    @State private var localScrollPositionID: String?
    /// The notice's bottom edge in the list's frame, measured only while the error view shows; `nil` until the
    /// notice has been laid out, and again once the list no longer fails.
    @State private var noticeBottom: CGFloat?
    /// Whether the error view gave up waiting for the notice's measure: a list scrolled far down when it failed has
    /// not built the notice's row, and the view is then drawn over the whole list.
    @State private var noticeUnmeasured = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var isFilteredEmptyHeadingFocused: Bool
    private let externalScrollPositionID: Binding<String?>?
    private let galleryFocus: AccessibilityFocusState<String?>.Binding?

    private let galleries: [Gallery]
    private let downloadBadges: [String: DownloadBadge]
    private let pageNumber: PageNumber?
    private let loadingState: LoadingState
    private let footerLoadingState: LoadingState
    private let notice: LocalizedStringResource?
    private let fetchAction: (() -> Void)?
    private let fetchMoreAction: (() -> Void)?
    private let navigateAction: ((Gallery) -> Void)?
    private let readAction: ((Gallery) -> Void)?
    private let translateAction: ((String) -> TagTranslationLookup)?
    private let favoriteActions: GalleryListFavoriteActions?
    private let isSelectionActive: Bool
    private let displayMode: GalleryListDisplayMode
    private let showsGridRating: Bool
    private let filteredEmptyState: FilteredEmptyKind?
    private let isSkipCapped: Bool
    private let loadMoreAction: (() -> Void)?
    private let refilterValue: SiteListFilter

    public init(
        displayMode: GalleryListDisplayMode,
        showsGridRating: Bool = true,
        galleries: [Gallery], pageNumber: PageNumber?,
        loadingState: LoadingState, footerLoadingState: LoadingState,
        notice: LocalizedStringResource? = nil,
        fetchAction: (() -> Void)? = nil,
        fetchMoreAction: (() -> Void)? = nil,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        isSelectionActive: Bool = false,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding? = nil,
        scrollPositionID: Binding<String?>? = nil,
        filteredEmptyState: FilteredEmptyKind? = nil,
        isSkipCapped: Bool = false,
        loadMoreAction: (() -> Void)? = nil,
        refilterValue: SiteListFilter = .inactive
    ) {
        self.galleries = galleries
        self.downloadBadges = downloadBadges
        self.pageNumber = pageNumber
        self.loadingState = loadingState
        self.footerLoadingState = footerLoadingState
        self.displayMode = displayMode
        self.showsGridRating = showsGridRating
        self.notice = notice
        self.fetchAction = fetchAction
        self.fetchMoreAction = fetchMoreAction
        self.navigateAction = navigateAction
        self.readAction = readAction
        self.translateAction = translateAction
        self.favoriteActions = favoriteActions
        self.isSelectionActive = isSelectionActive
        self.galleryFocus = galleryFocus
        externalScrollPositionID = scrollPositionID
        self.filteredEmptyState = filteredEmptyState
        self.isSkipCapped = isSkipCapped
        self.loadMoreAction = loadMoreAction
        self.refilterValue = refilterValue
    }

    private var effectiveDisplayMode: GalleryListDisplayMode {
        #if os(macOS)
        .grid
        #else
        displayMode
        #endif
    }

    public var body: some View {
        let focusedGalleryID = galleryFocus ?? $localFocusedGalleryID
        let scrollPosition = externalScrollPositionID ?? $localScrollPositionID
        let measuredNoticeBottom = notice != nil && loadingState.is(\.failed) ? $noticeBottom : nil
        VStack(spacing: 0) {
            switch effectiveDisplayMode {
            case .row:
                DetailList(
                    galleries: galleries,
                    pageNumber: pageNumber,
                    footerLoadingState: footerLoadingState,
                    isSkipCapped: isSkipCapped,
                    notice: notice,
                    noticeBottom: measuredNoticeBottom,
                    fetchMoreAction: fetchMoreAction,
                    loadMoreAction: loadMoreAction,
                    navigateAction: navigateAction,
                    readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    isSelectionActive: isSelectionActive,
                    downloadBadges: downloadBadges,
                    galleryFocus: focusedGalleryID,
                    scrollPositionID: scrollPosition
                )
            case .grid:
                GridList(
                    showsRating: showsGridRating,
                    galleries: galleries,
                    pageNumber: pageNumber,
                    footerLoadingState: footerLoadingState,
                    isSkipCapped: isSkipCapped,
                    notice: notice,
                    noticeBottom: measuredNoticeBottom,
                    fetchMoreAction: fetchMoreAction,
                    loadMoreAction: loadMoreAction,
                    navigateAction: navigateAction,
                    readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    isSelectionActive: isSelectionActive,
                    downloadBadges: downloadBadges,
                    galleryFocus: focusedGalleryID,
                    scrollPositionID: scrollPosition
                )
            }
        }
        .animation(reduceMotion ? nil : .default, value: refilterValue)
        .overlay {
            LoadingView()
                .animation(.default) {
                    $0.visible(loadingState == .loading)
                }
        }
        // VoiceOver reads the list, and with it the notice, before the error over it.
        .accessibilitySortPriority(notice == nil ? 0 : 1)
        .coordinateSpace(.galleryList)
        // The error view is on the page only while the list has failed, and fades as it comes and goes. Kept there
        // at opacity 0 it still took part in layout, and a `ContentUnavailableView` that gets less height than it
        // needs becomes a scroll view: wherever the keyboard left that little room, a second, invisible scroll
        // view lay over the list, and a list whose search field became active while it was there missed the top
        // spacing the system gives it (`GalleryListErrorViewTests`).
        .overlay {
            if let error = loadingState.failed {
                errorView(error)
                    .transition(.opacity.animation(.default))
            } else if let filteredEmptyState, loadingState == .idle {
                FilteredEmptyView(
                    kind: filteredEmptyState,
                    headingFocus: $isFilteredEmptyHeadingFocused,
                    action: filteredEmptyState == .moreAvailable ? loadMoreAction : fetchAction
                )
                .transition(.opacity.animation(.default))
            }
        }
        // The notice's measure and the wait for it are layout state of this view, not reducer state, and the
        // wait must end the moment the list stops failing or loses its notice: keyed on that, `.task(id:)`
        // cancels it then. `.onChange` with an unstructured `Task` would leave a stale wait that marks a later
        // failure's notice unmeasured.
        // reason: notice measurement wait is view-owned layout state cancelled via .task(id:).
        // swiftlint:disable:next lifecycle_modifiers
        .task(id: notice != nil && loadingState.is(\.failed)) {
            noticeUnmeasured = false
            guard notice != nil, loadingState.is(\.failed) else {
                noticeBottom = nil
                return
            }
            do {
                try await Task.sleep(for: .milliseconds(250))
            } catch {
                return
            }
            noticeUnmeasured = noticeBottom == nil
        }
        .refreshable { fetchAction?() }
        .platformScrollEdgeEffect(.soft, for: .top)
        .onChange(of: galleries.map(\.id), initial: true) { previousIDs, ids in
            scrollPosition.wrappedValue = GalleryScrollAnchor.retaining(
                scrollPosition.wrappedValue, previousIDs: previousIDs, currentIDs: ids
            )
            guard let focusedID = focusedGalleryID.wrappedValue, !ids.contains(focusedID) else { return }
            let replacementID = GalleryScrollAnchor.focusReplacement(
                for: focusedID, previousIDs: previousIDs, currentIDs: ids
            )
            focusedGalleryID.wrappedValue = replacementID
            if replacementID == nil, filteredEmptyState != nil {
                isFilteredEmptyHeadingFocused = true
            }
        }
    }

    /// The error view, centred in the list as before. A list with a notice keeps the notice clear: at the largest
    /// text sizes the centred view covered History's notice (`history-empty`, iPhone accessibility5), so there it
    /// is centred below the notice instead, and scrolls when it is taller than that space.
    ///
    /// The view below the notice is drawn whole where it fits. Where it does not at accessibility text sizes, it leaves
    /// its symbol out before it scrolls: iPhone at accessibility5 in landscape has room there for the symbol only,
    /// which was all the scrolling view showed, and the title, the text and Retry matter more. At other sizes it
    /// scrolls as before. The scrolling view is inside the page's `refreshable`, so a pull on it refreshes the list as
    /// a pull on the list does. Until the notice has been measured the view is not drawn, so it never shows for a
    /// frame over the notice; a notice that is not measured within a quarter of a second is not on screen, and the
    /// view is drawn over the whole list.
    @ViewBuilder private func errorView(_ error: AppError) -> some View {
        if notice == nil {
            ErrorView(error: error, action: fetchAction)
        } else {
            let whole = ErrorView(error: error, action: fetchAction)
            NoticeClearingLayout(noticeBottom: noticeBottom ?? 0) {
                if dynamicTypeSize.isAccessibilitySize {
                    let compact = ErrorView(error: error, showsSymbol: false, action: fetchAction)
                    ViewThatFits(in: .vertical) {
                        whole
                        compact
                        ScrollView { compact }
                    }
                } else {
                    ViewThatFits(in: .vertical) {
                        whole
                        ScrollView { whole }
                    }
                }
            }
            .opacity(noticeBottom == nil && !noticeUnmeasured ? 0 : 1)
        }
    }
}

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    fileprivate static var galleryList: NamedCoordinateSpace { .named("GalleryList") }
}

/// Places its one view over the whole list, as an overlay does, unless the view's content, centred there, would
/// reach above `noticeBottom`; then it gets only the space below the notice.
private struct NoticeClearingLayout: Layout {
    let noticeBottom: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let view = subviews.first else { return }
        let contentHeight = view.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
        let clearance = min(max(noticeBottom, 0), bounds.height)
        guard (bounds.height - contentHeight) / 2 < clearance else {
            view.place(
                at: CGPoint(x: bounds.midX, y: bounds.midY),
                anchor: .center,
                proposal: ProposedViewSize(bounds.size)
            )
            return
        }
        let availableHeight = bounds.height - clearance
        view.place(
            at: CGPoint(x: bounds.midX, y: bounds.minY + clearance + availableHeight / 2),
            anchor: .center,
            proposal: ProposedViewSize(width: bounds.width, height: availableHeight)
        )
    }
}

/// Reports the notice's bottom edge in the list's frame to `bottom`, or nothing while `bottom` is `nil`, so a
/// scrolling list does not update its parent on every frame.
private struct NoticeBottomReporter: ViewModifier {
    let bottom: Binding<CGFloat?>?

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGFloat?.self) { geometry in
            bottom == nil ? nil : geometry.frame(in: .galleryList).maxY
        } action: { value in
            if let value {
                bottom?.wrappedValue = value
            }
        }
    }
}
// MARK: DetailList
private struct DetailList: View {
    @Binding private var scrollPositionID: String?
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]
    private let galleryFocus: AccessibilityFocusState<String?>.Binding
    private let galleries: [Gallery]
    private let downloadBadges: [String: DownloadBadge]
    private let pageNumber: PageNumber?
    private let footerLoadingState: LoadingState
    private let isSkipCapped: Bool
    private let notice: LocalizedStringResource?
    private let noticeBottom: Binding<CGFloat?>?
    private let fetchMoreAction: (() -> Void)?
    private let loadMoreAction: (() -> Void)?
    private let navigateAction: ((Gallery) -> Void)?
    private let readAction: ((Gallery) -> Void)?
    private let translateAction: ((String) -> TagTranslationLookup)?
    private let favoriteActions: GalleryListFavoriteActions?
    private let isSelectionActive: Bool

    init(
        galleries: [Gallery], pageNumber: PageNumber?,
        footerLoadingState: LoadingState, isSkipCapped: Bool, notice: LocalizedStringResource? = nil,
        noticeBottom: Binding<CGFloat?>? = nil,
        fetchMoreAction: (() -> Void)?,
        loadMoreAction: (() -> Void)?,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        isSelectionActive: Bool = false,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding,
        scrollPositionID: Binding<String?>
    ) {
        _scrollPositionID = scrollPositionID
        self.galleries = galleries
        self.downloadBadges = downloadBadges
        self.pageNumber = pageNumber
        self.footerLoadingState = footerLoadingState
        self.isSkipCapped = isSkipCapped
        self.notice = notice
        self.noticeBottom = noticeBottom
        self.fetchMoreAction = fetchMoreAction
        self.loadMoreAction = loadMoreAction
        self.navigateAction = navigateAction
        self.readAction = readAction
        self.translateAction = translateAction
        self.favoriteActions = favoriteActions
        self.isSelectionActive = isSelectionActive
        self.galleryFocus = galleryFocus
    }

    private var hasContextMenu: Bool {
        !isSelectionActive && (readAction != nil || favoriteActions?.isSignedIn == true)
    }

    private func effectiveGallery(_ gallery: Gallery) -> Gallery {
        favoriteActions.map({ gallery.applying(favoriteMarks: favoriteMarks, user: $0.user) }) ?? gallery
    }

    private func shouldShowFooter(gallery: Gallery) -> Bool {
        guard let pageNumber = pageNumber else { return false }

        let isLastGallery = gallery == galleries.last
        let isPageNumberValid = pageNumber.hasNextPage()
        let isLoadingStateIdle = footerLoadingState == .idle

        return isLastGallery && isPageNumberValid && (!isLoadingStateIdle || isSkipCapped)
    }

    var body: some View {
        GalleryAnchoredList(anchorID: $scrollPositionID, ids: galleries.map(\.id)) {
            if let notice {
                ListNoticeView(notice: notice)
                    .modifier(NoticeBottomReporter(bottom: noticeBottom))
            }

            ForEach(galleries) { gallery in
                let effective = effectiveGallery(gallery)
                Button {
                    navigateAction?(gallery)
                } label: {
                    GalleryDetailCell(
                        gallery: gallery,
                        translateAction: translateAction,
                        downloadBadge: downloadBadges[gallery.gid]
                    )
                }
                .id(gallery.id)
                .foregroundStyle(.primary)
                .modifier(GalleryReadInteraction(
                    detailAction: { navigateAction?(gallery) },
                    readAction: readAction.map { action in { action(gallery) } },
                    includesAccessibilityAction: false
                ))
                .modifier(OptionalContextMenuModifier(isEnabled: hasContextMenu) {
                    GalleryRowContextMenuContent(
                        gallery: gallery,
                        readAction: readAction,
                        favoriteActions: favoriteActions
                    )
                })
                .accessibilityActions {
                    if !isSelectionActive {
                        if let favoriteActions {
                            GalleryFavoritesAccessibilityActions(
                                isSignedIn: favoriteActions.isSignedIn,
                                isFavorite: effective.isFavorite,
                                onAdd: { favoriteActions.onOpenCategoryPicker(effective) },
                                onChangeCategory: { favoriteActions.onOpenCategoryPicker(effective) },
                                onRemove: { favoriteActions.onRemove(effective) }
                            )
                        }
                        if let readAction {
                            Button(.RLocalizable.read) { readAction(gallery) }
                        }
                    }
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.galleryListItem(id: gallery.id))
                .accessibilityFocused(galleryFocus, equals: gallery.id)
                .galleryRowAnchor(gallery.id)
                // Fetch-more fires when the trailing row actually becomes visible in the scroll
                // container. Reducer loading guards make repeated visibility callbacks harmless.
                .onScrollVisibilityChange(threshold: 0.1) { isVisible in
                    if isVisible, gallery == galleries.last {
                        fetchMoreAction?()
                    }
                }
                .cellRowHover()
                if shouldShowFooter(gallery: gallery) {
                    if isSkipCapped, footerLoadingState == .idle {
                        FetchMoreFooter(
                            loadingState: footerLoadingState, isSkipCapped: true,
                            retryAction: fetchMoreAction, loadMoreAction: loadMoreAction
                        )
                    } else {
                        FetchMoreFooter(loadingState: footerLoadingState, retryAction: fetchMoreAction)
                            .cellRowHover()
                            // The footer hides its retry button by opacity, and a hidden control does not light.
                            .platformHoverEffectDisabled(!footerLoadingState.is(\.failed))
                    }
                }
            }
        }
    }
}
// MARK: GridList
private struct GridList: View {
    @Binding private var scrollPositionID: String?
    #if !os(macOS)
    @ScaledMetric(relativeTo: .callout) private var minCellWidth: CGFloat = 180
    #endif
    /// The gap between grid rows, and the space above and below the notice. The notice is the grid's header, not a
    /// caption of the first covers, so the grid's own row gap sets it off on both sides (owner decision,
    /// 2026-11-21). A fixed 16 at every text size, like the row gap it matches, so not a `@ScaledMetric`.
    private static let rowSpacing: CGFloat = 16
    private let galleryFocus: AccessibilityFocusState<String?>.Binding

    private let galleries: [Gallery]
    private let showsRating: Bool
    private let downloadBadges: [String: DownloadBadge]
    private let pageNumber: PageNumber?
    private let footerLoadingState: LoadingState
    private let isSkipCapped: Bool
    private let notice: LocalizedStringResource?
    private let noticeBottom: Binding<CGFloat?>?
    private let fetchMoreAction: (() -> Void)?
    private let loadMoreAction: (() -> Void)?
    private let navigateAction: ((Gallery) -> Void)?
    private let readAction: ((Gallery) -> Void)?
    private let translateAction: ((String) -> TagTranslationLookup)?
    private let favoriteActions: GalleryListFavoriteActions?
    private let isSelectionActive: Bool

    init(
        showsRating: Bool,
        galleries: [Gallery], pageNumber: PageNumber?,
        footerLoadingState: LoadingState, isSkipCapped: Bool, notice: LocalizedStringResource? = nil,
        noticeBottom: Binding<CGFloat?>? = nil,
        fetchMoreAction: (() -> Void)?,
        loadMoreAction: (() -> Void)?,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        isSelectionActive: Bool = false,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding,
        scrollPositionID: Binding<String?>
    ) {
        _scrollPositionID = scrollPositionID
        self.galleries = galleries
        self.showsRating = showsRating
        self.downloadBadges = downloadBadges
        self.pageNumber = pageNumber
        self.footerLoadingState = footerLoadingState
        self.isSkipCapped = isSkipCapped
        self.notice = notice
        self.noticeBottom = noticeBottom
        self.fetchMoreAction = fetchMoreAction
        self.loadMoreAction = loadMoreAction
        self.navigateAction = navigateAction
        self.readAction = readAction
        self.translateAction = translateAction
        self.favoriteActions = favoriteActions
        self.isSelectionActive = isSelectionActive
        self.galleryFocus = galleryFocus
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Self.rowSpacing) {
                if let notice {
                    ListNoticeView(notice: notice)
                        .padding(.horizontal)
                        .modifier(NoticeBottomReporter(bottom: noticeBottom))
                        // After the reporter, so the bottom it reports stays the label's own.
                        .padding(.top, Self.rowSpacing)
                }
                grid
            }
            if let pageNumber, pageNumber.hasNextPage() {
                if isSkipCapped, footerLoadingState == .idle {
                    FetchMoreFooter(
                        loadingState: footerLoadingState, isSkipCapped: true,
                        retryAction: fetchMoreAction, loadMoreAction: loadMoreAction
                    )
                    .padding(.horizontal)
                } else {
                    FetchMoreFooter(loadingState: footerLoadingState, retryAction: fetchMoreAction)
                        .interactiveHover(.highlight, in: .rect(cornerRadius: 15))
                        // The footer hides its retry button by opacity, and a hidden control does not light.
                        .platformHoverEffectDisabled(!footerLoadingState.is(\.failed))
                        // In line with the tiles, whose corners the highlight shares.
                        .padding(.horizontal)
                }
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .scrollPosition(id: $scrollPositionID, anchor: .top)
    }

    private var gridColumns: [GridItem] {
        #if os(macOS)
        [GridItem(.adaptive(minimum: 132, maximum: 170), spacing: 12, alignment: .top)]
        #else
        [GridItem(.adaptive(minimum: minCellWidth), spacing: 12, alignment: .top)]
        #endif
    }

    private var grid: some View {
        LazyVGrid(
            columns: gridColumns,
            spacing: Self.rowSpacing
        ) {
            ForEach(galleries) { gallery in
                GalleryGridTile(
                    gallery: gallery,
                    showsRating: showsRating,
                    downloadBadge: downloadBadges[gallery.gid],
                    navigateAction: navigateAction,
                    readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    isSelectionActive: isSelectionActive,
                    galleryFocus: galleryFocus
                )
                .onScrollVisibilityChange(threshold: 0.1) { isVisible in
                    guard isVisible, gallery == galleries.last else { return }
                    fetchMoreAction?()
                }
            }
        }
        .scrollTargetLayout()
        #if os(macOS)
        .padding(.horizontal, 20)
        .padding(.top, notice == nil ? 16 : 0)
        .padding(.bottom, 16)
        #else
        .padding(.horizontal)
        #endif
    }
}

private struct GalleryGridTile: View {
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]
    @State private var cellWidth: CGFloat?

    let gallery: Gallery
    let showsRating: Bool
    let downloadBadge: DownloadBadge?
    let navigateAction: ((Gallery) -> Void)?
    let readAction: ((Gallery) -> Void)?
    let translateAction: ((String) -> TagTranslationLookup)?
    let favoriteActions: GalleryListFavoriteActions?
    let isSelectionActive: Bool
    let galleryFocus: AccessibilityFocusState<String?>.Binding

    private var effectiveGallery: Gallery {
        favoriteActions.map({ gallery.applying(favoriteMarks: favoriteMarks, user: $0.user) }) ?? gallery
    }

    private var hasContextMenu: Bool {
        !isSelectionActive && (readAction != nil || favoriteActions?.isSignedIn == true)
    }

    private var tileContent: some View {
        GalleryThumbnailCell(
            gallery: gallery,
            translateAction: translateAction,
            downloadBadge: downloadBadge,
            showsRating: showsRating
        )
        .tint(.primary)
        .multilineTextAlignment(.leading)
    }

    var body: some View {
        Button {
            navigateAction?(gallery)
        } label: {
            tileContent
                .contentShape(.rect(cornerRadius: 15))
                .onGeometryChange(for: CGFloat.self, of: \.size.width) {
                    cellWidth = $0
                }
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #else
        .buttonStyle(.borderless)
        #endif
        .modifier(GalleryReadInteraction(
            detailAction: { navigateAction?(gallery) },
            readAction: readAction.map { action in { action(gallery) } },
            includesAccessibilityAction: false
        ))
        .interactiveHover(.lift, in: .rect(cornerRadius: 15))
        .accessibilityIdentifier(AccessibilityIdentifiers.galleryListItem(id: gallery.id))
        .accessibilityFocused(galleryFocus, equals: gallery.id)
        .modifier(OptionalPreviewContextMenuModifier(
            isEnabled: hasContextMenu,
            menuItems: {
                GalleryRowContextMenuContent(
                    gallery: gallery,
                    readAction: readAction,
                    favoriteActions: favoriteActions
                )
            },
            preview: {
                tileContent
                    .frame(width: cellWidth)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
                    .background(.background, in: .rect(cornerRadius: 24))
            }
        ))
        .accessibilityActions {
            if !isSelectionActive {
                if let favoriteActions {
                    GalleryFavoritesAccessibilityActions(
                        isSignedIn: favoriteActions.isSignedIn,
                        isFavorite: effectiveGallery.isFavorite,
                        onAdd: { favoriteActions.onOpenCategoryPicker(effectiveGallery) },
                        onChangeCategory: { favoriteActions.onOpenCategoryPicker(effectiveGallery) },
                        onRemove: { favoriteActions.onRemove(effectiveGallery) }
                    )
                }
                if let readAction {
                    Button(.RLocalizable.read) { readAction(gallery) }
                }
            }
        }
    }
}

/// A row's or tile's context menu.
///
/// The menu reads the live favorite marks itself, the source the row's heart reads, instead of taking a gallery with
/// the marks already applied. `Gallery` compares by `gid` alone, so a copy whose favorite changed compared equal to
/// the one before, SwiftUI kept the menu it had built, and the menu went on offering Add to Favorites beside a
/// filled heart after a refresh or a change made elsewhere, until the app was relaunched.
private struct GalleryRowContextMenuContent: View {
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]

    let gallery: Gallery
    let readAction: ((Gallery) -> Void)?
    let favoriteActions: GalleryListFavoriteActions?

    private var effectiveGallery: Gallery {
        favoriteActions.map({ gallery.applying(favoriteMarks: favoriteMarks, user: $0.user) }) ?? gallery
    }

    @ViewBuilder var body: some View {
        if let readAction {
            Section {
                Button {
                    readAction(gallery)
                } label: {
                    Label(.RLocalizable.read, systemSymbol: .bookFill)
                }
            }
        }
        if let favoriteActions, favoriteActions.isSignedIn {
            GalleryFavoritesMenuSection(
                isSignedIn: true,
                isFavorite: effectiveGallery.isFavorite,
                currentSlot: effectiveGallery.favoriteTagIndex,
                user: favoriteActions.user,
                onAdd: { favoriteActions.onAdd(effectiveGallery, $0) },
                onChangeCategory: { favoriteActions.onChangeCategory(effectiveGallery, $0) },
                onRemove: { favoriteActions.onRemove(effectiveGallery) }
            )
        }
    }
}

private struct OptionalContextMenuModifier<MenuContent: View>: ViewModifier {
    let isEnabled: Bool
    @ViewBuilder let menuItems: () -> MenuContent

    func body(content: Content) -> some View {
        if isEnabled {
            content.contextMenu(menuItems: menuItems)
        } else {
            content
        }
    }
}

private struct OptionalPreviewContextMenuModifier<MenuContent: View, Preview: View>: ViewModifier {
    let isEnabled: Bool
    @ViewBuilder let menuItems: () -> MenuContent
    @ViewBuilder let preview: () -> Preview

    func body(content: Content) -> some View {
        if isEnabled {
            content.contextMenu(menuItems: menuItems, preview: preview)
        } else {
            content
        }
    }
}
