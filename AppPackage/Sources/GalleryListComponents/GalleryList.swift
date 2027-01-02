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

public struct GalleryList<Header: View, CustomEmpty: View>: View {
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
    private let isOpeningReader: Bool
    private let notice: LocalizedStringResource?
    private let showsHeader: Bool
    private let showsCustomEmpty: Bool
    private let fetchAction: (() -> Void)?
    private let fetchMoreAction: (() -> Void)?
    private let navigateAction: ((Gallery) -> Void)?
    private let readAction: ((Gallery) -> Void)?
    private let translateAction: ((String) -> TagTranslationLookup)?
    private let favoriteActions: GalleryListFavoriteActions?
    private let selection: GalleryListSelection?
    private let displayMode: GalleryListDisplayMode
    private let showsGridRating: Bool
    private let filteredEmptyState: FilteredEmptyKind?
    private let isSkipCapped: Bool
    private let loadMoreAction: (() -> Void)?
    private let loginAction: (() -> Void)?
    private let refilterValue: SiteListFilter
    private let header: Header
    private let customEmpty: CustomEmpty

    public init(
        displayMode: GalleryListDisplayMode,
        showsGridRating: Bool = true,
        galleries: [Gallery], pageNumber: PageNumber?,
        loadingState: LoadingState, footerLoadingState: LoadingState, isOpeningReader: Bool = false,
        notice: LocalizedStringResource? = nil,
        showsHeader: Bool = false,
        showsCustomEmpty: Bool = false,
        fetchAction: (() -> Void)? = nil,
        fetchMoreAction: (() -> Void)? = nil,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        selection: GalleryListSelection? = nil,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding? = nil,
        scrollPositionID: Binding<String?>? = nil,
        filteredEmptyState: FilteredEmptyKind? = nil,
        isSkipCapped: Bool = false,
        loadMoreAction: (() -> Void)? = nil,
        loginAction: (() -> Void)? = nil,
        refilterValue: SiteListFilter = .inactive,
        @ViewBuilder header: () -> Header,
        @ViewBuilder customEmpty: () -> CustomEmpty
    ) {
        self.galleries = galleries
        self.downloadBadges = downloadBadges
        self.pageNumber = pageNumber
        self.loadingState = loadingState
        self.footerLoadingState = footerLoadingState
        self.isOpeningReader = isOpeningReader
        self.displayMode = displayMode
        self.showsGridRating = showsGridRating
        self.notice = notice
        self.showsHeader = showsHeader
        self.showsCustomEmpty = showsCustomEmpty
        self.fetchAction = fetchAction
        self.fetchMoreAction = fetchMoreAction
        self.navigateAction = navigateAction
        self.readAction = readAction
        self.translateAction = translateAction
        self.favoriteActions = favoriteActions
        self.selection = selection
        self.galleryFocus = galleryFocus
        externalScrollPositionID = scrollPositionID
        self.filteredEmptyState = filteredEmptyState
        self.isSkipCapped = isSkipCapped
        self.loadMoreAction = loadMoreAction
        self.loginAction = loginAction
        self.refilterValue = refilterValue
        self.header = header()
        self.customEmpty = customEmpty()
    }

    private var effectiveDisplayMode: GalleryListDisplayMode {
        #if os(macOS) || os(visionOS)
        .grid
        #else
        displayMode
        #endif
    }

    private var hasTopElement: Bool {
        notice != nil || showsHeader
    }

    private var showsOverlay: Bool {
        loadingState.is(\.failed)
            || (filteredEmptyState != nil && loadingState == .idle)
            || (showsCustomEmpty && loadingState == .idle && filteredEmptyState == nil)
    }

    private var effectiveSelection: GalleryListSelection? {
        #if os(visionOS)
        nil
        #else
        selection
        #endif
    }

    private var showsSkeletons: Bool {
        GalleryListLoadingPresentation.showsSkeletons(galleriesIsEmpty: galleries.isEmpty, loadingState: loadingState)
    }

    private var showsOpeningOverlay: Bool {
        GalleryListLoadingPresentation.showsOpeningOverlay(isOpeningReader: isOpeningReader)
    }

    public var body: some View {
        let focusedGalleryID = galleryFocus ?? $localFocusedGalleryID
        let scrollPosition = externalScrollPositionID ?? $localScrollPositionID
        let measuredNoticeBottom = hasTopElement && showsOverlay ? $noticeBottom : nil
        SkeletonSwapView(isShowingSkeleton: showsSkeletons) {
            GalleryListSkeleton(
                displayMode: effectiveDisplayMode, showsGridRating: showsGridRating,
                notice: notice, showsHeader: showsHeader
            ) {
                header
            }
        } content: {
            switch effectiveDisplayMode {
            case .row:
                DetailList(
                    galleries: galleries, pageNumber: pageNumber,
                    footerLoadingState: footerLoadingState, isSkipCapped: isSkipCapped,
                    notice: notice, showsHeader: showsHeader, noticeBottom: measuredNoticeBottom,
                    fetchMoreAction: fetchMoreAction, loadMoreAction: loadMoreAction,
                    navigateAction: navigateAction, readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    selection: effectiveSelection, downloadBadges: downloadBadges,
                    galleryFocus: focusedGalleryID, scrollPositionID: scrollPosition,
                    header: header
                )
            case .grid:
                GridList(
                    showsRating: showsGridRating,
                    galleries: galleries, pageNumber: pageNumber,
                    footerLoadingState: footerLoadingState, isSkipCapped: isSkipCapped,
                    notice: notice, showsHeader: showsHeader, noticeBottom: measuredNoticeBottom,
                    fetchMoreAction: fetchMoreAction, loadMoreAction: loadMoreAction,
                    navigateAction: navigateAction, readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    selection: effectiveSelection, downloadBadges: downloadBadges,
                    galleryFocus: focusedGalleryID, scrollPositionID: scrollPosition,
                    header: header
                )
            }
        }
        .animation(reduceMotion ? nil : .default, value: refilterValue)
        .overlay {
            LoadingView()
                .animation(.default) {
                    $0.visible(showsOpeningOverlay)
                }
        }
        // VoiceOver reads the list, and with it the notice/header, before the overlay over it.
        .accessibilitySortPriority(hasTopElement ? 1 : 0)
        .coordinateSpace(.galleryList)
        // The error view is on the page only while the list has failed, and fades as it comes and goes. Kept there
        // at opacity 0 it still took part in layout, and a `ContentUnavailableView` that gets less height than it
        // needs becomes a scroll view: wherever the keyboard left that little room, a second, invisible scroll
        // view lay over the list, and a list whose search field became active while it was there missed the top
        // spacing the system gives it (`GalleryListErrorViewTests`).
        .overlay {
            if let error = loadingState.failed {
                if error == .loginRequired, let loginAction {
                    clearingOverlay(NotLoginView(action: loginAction))
                        .transition(.opacity.animation(.default))
                } else {
                    errorView(error)
                        .transition(.opacity.animation(.default))
                }
            } else if let filteredEmptyState, loadingState == .idle {
                clearingOverlay(
                    FilteredEmptyView(
                        kind: filteredEmptyState,
                        headingFocus: $isFilteredEmptyHeadingFocused,
                        action: filteredEmptyState == .moreAvailable ? loadMoreAction : fetchAction
                    )
                )
                .transition(.opacity.animation(.default))
            } else if showsCustomEmpty, loadingState == .idle {
                clearingOverlay(customEmpty)
                    .transition(.opacity.animation(.default))
            }
        }
        // The notice's measure and the wait for it are layout state of this view, not reducer state, and the
        // wait must end the moment the list stops failing or loses its notice: keyed on that, `.task(id:)`
        // cancels it then. `.onChange` with an unstructured `Task` would leave a stale wait that marks a later
        // failure's notice unmeasured.
        // reason: notice measurement wait is view-owned layout state cancelled via .task(id:).
        // swiftlint:disable:next lifecycle_modifiers
        .task(id: hasTopElement && showsOverlay) {
            noticeUnmeasured = false
            guard hasTopElement, showsOverlay else {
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
        let whole = ErrorView(error: error, action: fetchAction)
        if !hasTopElement {
            whole
        } else {
            let compact = ErrorView(error: error, showsSymbol: false, action: fetchAction)
            clearingOverlay(whole, compact: dynamicTypeSize.isAccessibilitySize ? compact : nil)
        }
    }

    @ViewBuilder private func clearingOverlay<Content: View>(
        _ whole: Content,
        compact: Content? = nil
    ) -> some View {
        if !hasTopElement {
            whole
        } else {
            NoticeClearingLayout(noticeBottom: noticeBottom ?? 0) {
                if let compact {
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

extension GalleryList where Header == EmptyView, CustomEmpty == EmptyView {
    public init(
        displayMode: GalleryListDisplayMode,
        showsGridRating: Bool = true,
        galleries: [Gallery], pageNumber: PageNumber?,
        loadingState: LoadingState, footerLoadingState: LoadingState, isOpeningReader: Bool = false,
        notice: LocalizedStringResource? = nil,
        fetchAction: (() -> Void)? = nil,
        fetchMoreAction: (() -> Void)? = nil,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        selection: GalleryListSelection? = nil,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding? = nil,
        scrollPositionID: Binding<String?>? = nil,
        filteredEmptyState: FilteredEmptyKind? = nil,
        isSkipCapped: Bool = false,
        loadMoreAction: (() -> Void)? = nil,
        refilterValue: SiteListFilter = .inactive
    ) {
        self.init(
            displayMode: displayMode,
            showsGridRating: showsGridRating,
            galleries: galleries,
            pageNumber: pageNumber,
            loadingState: loadingState,
            footerLoadingState: footerLoadingState,
            isOpeningReader: isOpeningReader,
            notice: notice,
            showsHeader: false,
            showsCustomEmpty: false,
            fetchAction: fetchAction,
            fetchMoreAction: fetchMoreAction,
            navigateAction: navigateAction,
            readAction: readAction,
            translateAction: translateAction,
            favoriteActions: favoriteActions,
            selection: selection,
            downloadBadges: downloadBadges,
            galleryFocus: galleryFocus,
            scrollPositionID: scrollPositionID,
            filteredEmptyState: filteredEmptyState,
            isSkipCapped: isSkipCapped,
            loadMoreAction: loadMoreAction,
            loginAction: nil,
            refilterValue: refilterValue,
            header: { EmptyView() },
            customEmpty: { EmptyView() }
        )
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
private struct DetailList<Header: View>: View {
    @Binding private var scrollPositionID: String?
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]
    private let galleryFocus: AccessibilityFocusState<String?>.Binding
    private let galleries: [Gallery]
    private let downloadBadges: [String: DownloadBadge]
    private let pageNumber: PageNumber?
    private let footerLoadingState: LoadingState
    private let isSkipCapped: Bool
    private let notice: LocalizedStringResource?
    private let showsHeader: Bool
    private let noticeBottom: Binding<CGFloat?>?
    private let fetchMoreAction: (() -> Void)?
    private let loadMoreAction: (() -> Void)?
    private let navigateAction: ((Gallery) -> Void)?
    private let readAction: ((Gallery) -> Void)?
    private let translateAction: ((String) -> TagTranslationLookup)?
    private let favoriteActions: GalleryListFavoriteActions?
    private let selection: GalleryListSelection?
    private let header: Header

    init(
        galleries: [Gallery], pageNumber: PageNumber?,
        footerLoadingState: LoadingState, isSkipCapped: Bool, notice: LocalizedStringResource? = nil,
        showsHeader: Bool = false,
        noticeBottom: Binding<CGFloat?>? = nil,
        fetchMoreAction: (() -> Void)?,
        loadMoreAction: (() -> Void)?,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        selection: GalleryListSelection? = nil,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding,
        scrollPositionID: Binding<String?>,
        header: Header
    ) {
        _scrollPositionID = scrollPositionID
        self.galleries = galleries
        self.downloadBadges = downloadBadges
        self.pageNumber = pageNumber
        self.footerLoadingState = footerLoadingState
        self.isSkipCapped = isSkipCapped
        self.notice = notice
        self.showsHeader = showsHeader
        self.noticeBottom = noticeBottom
        self.fetchMoreAction = fetchMoreAction
        self.loadMoreAction = loadMoreAction
        self.navigateAction = navigateAction
        self.readAction = readAction
        self.translateAction = translateAction
        self.favoriteActions = favoriteActions
        self.selection = selection
        self.galleryFocus = galleryFocus
        self.header = header
    }

    private var isSelecting: Bool {
        selection?.isActive == true
    }

    private var hasContextMenu: Bool {
        !isSelecting
            && (readAction != nil || favoriteActions?.isSignedIn == true || selection?.startAction != nil)
    }

    private func activate(_ gallery: Gallery) {
        if let selection, selection.isActive {
            selection.toggle(gallery.id)
        } else {
            navigateAction?(gallery)
        }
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
            if showsHeader {
                Section {
                    header
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .modifier(NoticeBottomReporter(bottom: notice == nil ? noticeBottom : nil))
                }
            }
            if let notice {
                ListNoticeView(notice: notice)
                    .modifier(NoticeBottomReporter(bottom: noticeBottom))
            }

            ForEach(galleries) { gallery in
                let effective = effectiveGallery(gallery)
                let mark = selection?.mark(for: gallery.id)
                let selectAction = selection?.startAction.map { start in { start(gallery.id) } }
                Button {
                    activate(gallery)
                } label: {
                    GalleryDetailCell(
                        gallery: gallery,
                        translateAction: translateAction,
                        downloadBadge: downloadBadges[gallery.gid],
                        selectionMark: mark
                    )
                }
                .id(gallery.id)
                .foregroundStyle(.primary)
                // While selecting, the row is a plain button: a tap anywhere, the cover included, chooses it.
                .modifier(GalleryReadInteraction(
                    detailAction: { navigateAction?(gallery) },
                    readAction: isSelecting ? nil : readAction.map { action in { action(gallery) } },
                    includesAccessibilityAction: false
                ))
                .accessibilityAddTraits(mark == .selected ? .isSelected : [])
                .modifier(OptionalContextMenuModifier(isEnabled: hasContextMenu) {
                    GalleryRowContextMenuContent(
                        gallery: gallery,
                        readAction: readAction,
                        selectAction: selectAction,
                        favoriteActions: favoriteActions
                    )
                })
                .accessibilityActions {
                    if !isSelecting {
                        if let favoriteActions {
                            GalleryFavoritesAccessibilityActions(
                                isSignedIn: favoriteActions.isSignedIn,
                                isFavorite: effective.isFavorite,
                                onAdd: { favoriteActions.onOpenCategoryPicker(effective) },
                                onChangeCategory: { favoriteActions.onOpenCategoryPicker(effective) },
                                onRemove: { favoriteActions.onRemove(effective) }
                            )
                        }
                        // Declared in reverse of the rotor's order: Read, Select, then the favorite actions.
                        if let selectAction {
                            Button(.RLocalizable.myTagsSelect, action: selectAction)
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
// MARK: GridListMetrics
private enum GridListMetrics {
    #if os(macOS)
    nonisolated static let marqueeCoordinateSpace = "gallery_list_grid_marquee"
    /// The sides on which the scroll view's content has its own margin.
    static let contentMarginEdges: Edge.Set = .horizontal
    #else
    /// The sides on which the scroll view's content has its own margin.
    static let contentMarginEdges: Edge.Set = .trailing
    #endif
}

// MARK: GridList
private struct GridList<Header: View>: View {
    @Binding private var scrollPositionID: String?
    #if os(macOS)
    @State private var localSelectedIDs = Set<String>()
    @State private var localSelectionAnchorID: String?
    @State private var itemFrames = [String: CGRect]()
    @State private var scrollViewportSize: CGSize = .zero
    @State private var marqueeStart: CGPoint?
    @State private var marqueeCurrent: CGPoint?
    @State private var marqueeBaseSelection = Set<String>()
    @FocusState private var isMacGridFocused: Bool
    #else
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.galleryGridKeepsTwoColumns) private var keepsTwoColumns
    @ScaledMetric(relativeTo: .callout) private var minCellWidth = GalleryGridLayout.minimumCellWidth
    @State private var gridWidth: CGFloat?
    #endif
    private let galleryFocus: AccessibilityFocusState<String?>.Binding

    private let galleries: [Gallery]
    private let showsRating: Bool
    private let downloadBadges: [String: DownloadBadge]
    private let pageNumber: PageNumber?
    private let footerLoadingState: LoadingState
    private let isSkipCapped: Bool
    private let notice: LocalizedStringResource?
    private let showsHeader: Bool
    private let noticeBottom: Binding<CGFloat?>?
    private let fetchMoreAction: (() -> Void)?
    private let loadMoreAction: (() -> Void)?
    private let navigateAction: ((Gallery) -> Void)?
    private let readAction: ((Gallery) -> Void)?
    private let translateAction: ((String) -> TagTranslationLookup)?
    private let favoriteActions: GalleryListFavoriteActions?
    private let selection: GalleryListSelection?
    private let header: Header

    init(
        showsRating: Bool,
        galleries: [Gallery], pageNumber: PageNumber?,
        footerLoadingState: LoadingState, isSkipCapped: Bool, notice: LocalizedStringResource? = nil,
        showsHeader: Bool = false,
        noticeBottom: Binding<CGFloat?>? = nil,
        fetchMoreAction: (() -> Void)?,
        loadMoreAction: (() -> Void)?,
        navigateAction: ((Gallery) -> Void)? = nil,
        readAction: ((Gallery) -> Void)? = nil,
        translateAction: ((String) -> TagTranslationLookup)? = nil,
        favoriteActions: GalleryListFavoriteActions? = nil,
        selection: GalleryListSelection? = nil,
        downloadBadges: [String: DownloadBadge] = [:],
        galleryFocus: AccessibilityFocusState<String?>.Binding,
        scrollPositionID: Binding<String?>,
        header: Header
    ) {
        _scrollPositionID = scrollPositionID
        self.galleries = galleries
        self.showsRating = showsRating
        self.downloadBadges = downloadBadges
        self.pageNumber = pageNumber
        self.footerLoadingState = footerLoadingState
        self.isSkipCapped = isSkipCapped
        self.notice = notice
        self.showsHeader = showsHeader
        self.noticeBottom = noticeBottom
        self.fetchMoreAction = fetchMoreAction
        self.loadMoreAction = loadMoreAction
        self.navigateAction = navigateAction
        self.readAction = readAction
        self.translateAction = translateAction
        self.favoriteActions = favoriteActions
        self.selection = selection
        self.galleryFocus = galleryFocus
        self.header = header
    }

    var body: some View {
        #if os(macOS)
        macBody
        #else
        ScrollView {
            scrollContent
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .scrollPosition(id: $scrollPositionID, anchor: .top)
        .gridLeadingMargin()
        #endif
    }

    @ViewBuilder private var scrollContent: some View {
        VStack(spacing: GalleryGridLayout.rowSpacing) {
            if showsHeader {
                header
                    .padding(GridListMetrics.contentMarginEdges)
                    .modifier(NoticeBottomReporter(bottom: notice == nil ? noticeBottom : nil))
                    .padding(.top, GalleryGridLayout.rowSpacing)
            }
            if let notice {
                ListNoticeView(notice: notice)
                    .padding(GridListMetrics.contentMarginEdges)
                    .modifier(NoticeBottomReporter(bottom: noticeBottom))
                    // After the reporter, so the bottom it reports stays the label's own.
                    .padding(.top, showsHeader ? 0 : GalleryGridLayout.rowSpacing)
            }
            grid
        }
        if let pageNumber, pageNumber.hasNextPage() {
            if isSkipCapped, footerLoadingState == .idle {
                FetchMoreFooter(
                    loadingState: footerLoadingState, isSkipCapped: true,
                    retryAction: fetchMoreAction, loadMoreAction: loadMoreAction
                )
                .padding(GridListMetrics.contentMarginEdges)
            } else {
                FetchMoreFooter(loadingState: footerLoadingState, retryAction: fetchMoreAction)
                    .interactiveHover(.highlight, in: .rect(cornerRadius: 15))
                    // The footer hides its retry button by opacity, and a hidden control does not light.
                    .platformHoverEffectDisabled(!footerLoadingState.is(\.failed))
                    // In line with the tiles, whose corners the highlight shares.
                    .padding(GridListMetrics.contentMarginEdges)
            }
        }
    }

    #if os(macOS)
    private var effectiveSelectedIDs: Set<String> {
        selection?.selectedIDs ?? localSelectedIDs
    }

    private var effectiveMacClickStyle: MacGalleryClickStyle {
        selection?.macClickStyle ?? .open
    }

    private var marqueeRect: CGRect? {
        guard let marqueeStart, let marqueeCurrent else { return nil }
        return MacGridSelection.normalizedRect(from: marqueeStart, to: marqueeCurrent)
    }

    private var selectedGalleries: [Gallery] {
        guard !effectiveSelectedIDs.isEmpty else { return [] }
        return galleries.filter({ effectiveSelectedIDs.contains($0.id) })
    }

    private var selectedURLs: [URL] {
        selectedGalleries.compactMap(\.galleryURL)
    }

    private var macBody: some View {
        ScrollView {
            VStack(spacing: 0) {
                scrollContent
            }
            .frame(
                minWidth: scrollViewportSize.width,
                minHeight: scrollViewportSize.height,
                alignment: .topLeading
            )
            .background {
                MacGridMarqueeBackdrop(
                    canSelectAll: !galleries.isEmpty,
                    canCopySelection: !selectedURLs.isEmpty,
                    onEmptyClick: clearSelection,
                    onMarqueeStart: {
                        marqueeBaseSelection = effectiveSelectedIDs
                        selection?.onMacMarqueeStateChange?(true)
                    },
                    onMarqueeChange: { start, current, modifier in
                        marqueeStart = start
                        marqueeCurrent = current
                        let rect = MacGridSelection.normalizedRect(from: start, to: current)
                        let intersecting = MacGridSelection.intersectingIDs(
                            in: rect,
                            itemFrames: itemFrames
                        )
                        if let updateMacMarquee = selection?.updateMacMarquee {
                            updateMacMarquee(intersecting, marqueeBaseSelection, modifier)
                        } else {
                            localSelectedIDs = MacGridSelection.applyMarquee(
                                intersectingIDs: intersecting,
                                baseSelection: marqueeBaseSelection,
                                visibleIDs: galleries.map(\.id),
                                modifier: modifier
                            )
                        }
                    },
                    onMarqueeEnd: {
                        marqueeStart = nil
                        marqueeCurrent = nil
                        marqueeBaseSelection = []
                        selection?.onMacMarqueeStateChange?(false)
                    },
                    onSelectAll: selectAllVisible,
                    onCopySelection: {
                        MacGridSelectionPlatform.copyLinksToPasteboard(selectedURLs)
                    }
                )
            }
            .overlay(alignment: .topLeading) {
                if let marqueeRect {
                    Color.accentColor.opacity(0.15)
                        .overlay {
                            Rectangle()
                                .strokeBorder(Color.accentColor, lineWidth: 1)
                        }
                        .frame(width: marqueeRect.width, height: marqueeRect.height)
                        .offset(x: marqueeRect.minX, y: marqueeRect.minY)
                        .allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: GridListMetrics.marqueeCoordinateSpace)
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .focusable()
        .focusEffectDisabled()
        .focused($isMacGridFocused)
        .onKeyPress(.return) {
            guard effectiveMacClickStyle == .select,
                  effectiveSelectedIDs.count == 1,
                  let selectedID = effectiveSelectedIDs.first,
                  let gallery = galleries.first(where: { $0.id == selectedID })
            else { return .ignored }
            navigateAction?(gallery)
            return .handled
        }
        .onScrollGeometryChange(for: CGSize.self) { $0.containerSize } action: { _, size in
            scrollViewportSize = size
        }
        .onChange(of: galleries.map(\.id)) { _, ids in
            let idSet = Set(ids)
            itemFrames = itemFrames.filter({ idSet.contains($0.key) })
            guard selection == nil else { return }
            let pruned = MacGridSelection.prune(
                selection: localSelectedIDs,
                anchorID: localSelectionAnchorID,
                visibleIDs: ids
            )
            localSelectedIDs = pruned.selectedIDs
            localSelectionAnchorID = pruned.anchorID
        }
        .onExitCommand {
            clearSelection()
        }
        .scrollPosition(id: $scrollPositionID, anchor: .top)
    }

    private func clearSelection() {
        if let clearMac = selection?.clearMac {
            if !effectiveSelectedIDs.isEmpty {
                clearMac()
            }
            return
        }
        guard !localSelectedIDs.isEmpty || localSelectionAnchorID != nil else { return }
        localSelectedIDs.removeAll()
        localSelectionAnchorID = nil
    }

    private func selectAllVisible() {
        if let selectAllMac = selection?.selectAllMac {
            selectAllMac()
            return
        }
        let result = MacGridSelection.selectAll(
            visibleIDs: galleries.map(\.id),
            anchorID: localSelectionAnchorID
        )
        localSelectedIDs = result.selectedIDs
        localSelectionAnchorID = result.anchorID
    }

    private func handleMacTileSelection(id: String, modifier: MacGridSelectionModifier) {
        if effectiveMacClickStyle == .select {
            isMacGridFocused = true
        }
        if let selectMac = selection?.selectMac {
            selectMac(id, modifier)
            return
        }
        let result = MacGridSelection.applyClick(
            id: id,
            visibleIDs: galleries.map(\.id),
            currentSelection: localSelectedIDs,
            anchorID: localSelectionAnchorID,
            modifier: modifier
        )
        localSelectedIDs = result.selectedIDs
        localSelectionAnchorID = result.anchorID
    }
    #endif

    private var gridColumns: [GridItem] {
        #if os(macOS)
        [GridItem(.adaptive(minimum: 132, maximum: 170), spacing: 8, alignment: .top)]
        #else
        GalleryGridLayout.columns(
            minimumCellWidth: minCellWidth,
            gridWidth: gridWidth,
            dynamicTypeSize: dynamicTypeSize,
            keepsTwoColumns: keepsTwoColumns
        )
        #endif
    }

    private var grid: some View {
        LazyVGrid(
            columns: gridColumns,
            spacing: macGridRowSpacing
        ) {
            ForEach(galleries) { gallery in
                #if os(macOS)
                let batchTargets: [Gallery] = if effectiveSelectedIDs.contains(gallery.id),
                                                 effectiveSelectedIDs.count > 1 {
                    selectedGalleries
                } else {
                    [gallery]
                }
                GalleryGridTile(
                    gallery: gallery,
                    showsRating: showsRating,
                    downloadBadge: downloadBadges[gallery.gid],
                    navigateAction: navigateAction,
                    readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    selection: selection,
                    galleryFocus: galleryFocus,
                    macClickStyle: effectiveMacClickStyle,
                    isSelected: effectiveSelectedIDs.contains(gallery.id),
                    batchTargets: batchTargets,
                    onSelectTile: { modifier in
                        handleMacTileSelection(id: gallery.id, modifier: modifier)
                    },
                    onClearSelection: clearSelection
                )
                .onGeometryChange(for: CGRect.self) { geometry in
                    geometry.frame(in: .named(GridListMetrics.marqueeCoordinateSpace))
                } action: { _, frame in
                    itemFrames[gallery.id] = frame
                }
                .onScrollVisibilityChange(threshold: 0.1) { isVisible in
                    guard isVisible, gallery == galleries.last else { return }
                    fetchMoreAction?()
                }
                #else
                GalleryGridTile(
                    gallery: gallery,
                    showsRating: showsRating,
                    downloadBadge: downloadBadges[gallery.gid],
                    navigateAction: navigateAction,
                    readAction: readAction,
                    translateAction: translateAction,
                    favoriteActions: favoriteActions,
                    selection: selection,
                    galleryFocus: galleryFocus
                )
                .onScrollVisibilityChange(threshold: 0.1) { isVisible in
                    guard isVisible, gallery == galleries.last else { return }
                    fetchMoreAction?()
                }
                #endif
            }
        }
        .scrollTargetLayout()
        #if os(macOS)
        .padding(.horizontal, 12)
        .padding(.top, (notice == nil && !showsHeader) ? 8 : 0)
        .padding(.bottom, 8)
        #else
        .onGeometryChange(for: CGFloat.self, of: \.size.width) {
            gridWidth = $0
        }
        .padding(GridListMetrics.contentMarginEdges)
        #endif
    }

    private var macGridRowSpacing: CGFloat {
        #if os(macOS)
        8
        #else
        GalleryGridLayout.rowSpacing
        #endif
    }
}
