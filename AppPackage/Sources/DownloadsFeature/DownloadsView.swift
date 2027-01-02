public import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import CookieClient
import GalleryFeature
import GalleryListComponents
import ReadingFeature
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
public import SwiftUI
import SystemNotification

public struct DownloadsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.heroMountedRegistry) private var heroMountedRegistry
    @Namespace private var readerHeroNamespace
    @State private var fallbackMountedRegistry = HeroMountedSourceRegistry()
    @State private var readerHeroOrigin: ReaderHeroID?
    #if os(macOS)
    @Environment(\.presentMacErrorInfo) private var presentMacErrorInfo
    #endif
    @SharedReader(.didLogin) private var didLogin: Bool
    @AccessibilityFocusState private var focusedRowID: String?
    @AccessibilityFocusState private var isEmptyStateFocused: Bool
    @State private var inspectorOriginID: String?
    /// The search field comes back open after select mode when the list is at its top (`selectionListTop`).
    @State private var returnsSearchExpanded = false
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    /// The layout switch of select mode writes the list's layout.
    @Shared(.setting) private var setting: Setting
    /// The width of the page, which decides the room the selection bar has for its title.
    @State private var pageWidth: CGFloat = 0
    #endif
    #if os(macOS)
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
    @Bindable private var store: StoreOf<DownloadsReducer>

    private nonisolated static let marqueeCoordinateSpace = "downloads_grid_marquee"

    private let showsFolderManagement: Bool
    private let hidesTabBarWhileSelecting: Bool
    private let libraryTitleMenu: LibraryTitleMenu?
    private let embedsNavigationStack: Bool

    public init(
        store: StoreOf<DownloadsReducer>, showsFolderManagement: Bool = false,
        hidesTabBarWhileSelecting: Bool = false,
        libraryTitleMenu: LibraryTitleMenu? = nil, embedsNavigationStack: Bool = true
    ) {
        self.store = store
        self.showsFolderManagement = showsFolderManagement
        self.hidesTabBarWhileSelecting = hidesTabBarWhileSelecting
        self.libraryTitleMenu = libraryTitleMenu
        self.embedsNavigationStack = embedsNavigationStack
    }

    public var body: some View {
        if embedsNavigationStack {
            GalleryNavigationContainer(
                store: store,
                state: \.path,
                action: \.path
            ) {
                rootContent
            }
        } else {
            rootContent
        }
    }

    private var selectionTitle: LocalizedStringResource? {
        store.selection.isActive ? store.selection.title : nil
    }

    /// The compact Library hides the field while selecting; the iPad sidebar layout keeps it (G-12).
    private var hidesSearchField: Bool {
        store.selection.isActive && showsFolderManagement
    }

    /// Where VoiceOver goes after a deletion, once the page shows it: the empty page comes with the snapshot that
    /// drops the last gallery, which may follow the end of the deletion.
    private var dueVoiceOverFocus: DownloadsReducer.VoiceOverFocusTarget? {
        store.pendingVoiceOverFocus == .empty && !showsEmptyState ? nil : store.pendingVoiceOverFocus
    }

    private var effectiveMountedRegistry: HeroMountedSourceRegistry {
        heroMountedRegistry ?? fallbackMountedRegistry
    }

    private var rootContent: some View {
        let currentReaderOrigin = readerHeroOrigin
            ?? store.destination?.reading.map({ ReaderHeroID.listCover(scope: .downloads, gid: $0.gallery.gid) })
        let resolvedReaderID = effectiveMountedRegistry.resolvedReaderSourceID(
            origin: currentReaderOrigin,
            currentPage: nil
        )
        return downloadsList
            .environment(\.readerHeroNamespace, readerHeroNamespace)
            .environment(\.heroMountedRegistry, effectiveMountedRegistry)
            .platformScrollEdgeEffect(.soft, for: .top)
            .overlay {
                if showsEmptyState {
                    emptyStateView
                        .padding(.horizontal, 24)
                        .accessibilityFocused($isEmptyStateFocused)
                        .transition(.opacity.animation(.default))
                }
            }
            .selectionMotion(store.selection)
            #if os(macOS)
            .selectionAnnouncements(store.selection, isPaused: marqueeStart != nil)
            #else
            .selectionAnnouncements(store.selection)
            #endif
            .selectionSearchable(
                text: $store.keyword, isSelecting: store.selection.isActive, isHidden: hidesSearchField,
                isExpanded: returnsSearchExpanded
            )
            .macFindFocusable()
            #if !os(macOS)
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).inspector,
                onDismiss: restoreInspectorFocus
            ) { store in
                NavigationStack {
                    DownloadInspectorView(store: store)
                }
                .privacyMask()
            }
            #endif
            .sheet(
                item: $store.scope(\.$destination, action: \.destination).folderManager
            ) { folderStore in
                FolderManagerView(store: folderStore)
                    #if os(macOS)
                    .frame(minWidth: 440, idealWidth: 480, minHeight: 400, idealHeight: 480)
                    #endif
                    .privacyMask()
            }
            .onChange(of: store.destination?.reading?.gallery.gid) { _, newGID in
                if let newGID {
                    readerHeroOrigin = .listCover(scope: .downloads, gid: newGID)
                }
            }
            .platformFullScreenCover(
                item: $store.scope(\.$destination, action: \.destination).reading,
                onDismiss: {
                    readerHeroOrigin = nil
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
            // Reports refused Pause/Resume, failed batches and default-folder creation failures.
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
            #if !os(macOS)
            .sheet(item: $store.destination.errorInfo) { errorInfo in
                ErrorInfoView(errorInfo: errorInfo.wrappedValue)
                    .privacyMask()
            }
            #endif
            // On iPhone and iPad the question about several downloads hangs on the action row's Delete.
            #if os(macOS)
            .confirmationDialog($store.scope(\.$confirmationDialog, action: \.confirmationDialog))
            #endif
            .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
                guard store.pendingVoiceOverFocus == nil else { return }
                focusedRowID = gid
            }
            .onChange(of: dueVoiceOverFocus) { _, target in
                guard let target else { return }
                switch target {
                case .gallery(let id):
                    focusedRowID = id
                case .empty:
                    focusedRowID = nil
                    isEmptyStateFocused = true
                }
                store.send(.clearPendingVoiceOverFocus)
            }
            #if os(macOS)
            .onExitCommand {
                if !store.selection.selectedIDs.isEmpty {
                    store.send(.endSelection)
                }
            }
            #endif
            .modifier(LibraryNavigationTitle(
                title: String(localized: .RLocalizable.downloads), menu: libraryTitleMenu,
                selectionTitle: selectionTitle
            ))
            .toolbar(content: toolbar)
            // In a collapsed split view the way back to the categories would leave the selection open behind it.
            .platformNavigationBarBackButtonHidden(store.selection.isActive)
            // macOS has no tab bar and no select mode.
            #if os(iOS)
            .toolbar(store.selection.isActive && hidesTabBarWhileSelecting ? .hidden : .automatic, for: .tabBar)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { pageWidth = $0 }
            .safeAreaBar(edge: .bottom, spacing: 0) {
                if store.selection.isActive {
                    selectionActions
                }
            }
            #endif
    }
}

// MARK: Subviews
extension DownloadsView {
    static func showsInitialSkeleton(loadingState: LoadingState, downloadsIsEmpty: Bool) -> Bool {
        loadingState == .loading && downloadsIsEmpty
    }
}

private extension DownloadsView {
    @ContentBuilder private var downloadsList: some View {
        SkeletonSwapView(
            isShowingSkeleton: Self.showsInitialSkeleton(
                loadingState: store.loadingState,
                downloadsIsEmpty: store.downloads.isEmpty
            )
        ) {
            GalleryListSkeleton(
                displayMode: effectiveDisplayMode,
                showsGridRating: false,
                showsTags: store.setting.showTagsInList
            )
        } content: {
            downloadContent(for: effectiveDisplayMode)
                .selectionListTop(isSearchHidden: hidesSearchField, returnsSearchExpanded: $returnsSearchExpanded)
                // One request on the selection at a time (G-03).
                .disabled(store.selection.isActive && store.runningBatch != nil)
                #if os(iOS)
                // The action row's edge is the system's effect on the scrolling page. Outside select mode it
                // stays as the Library sets it.
                .platformScrollEdgeEffect(
                    store.selection.isActive || tabBarPlacement == .bottomBar ? .soft : .automatic, for: .bottom
                )
                #endif
                .accessibilityIdentifier(AccessibilityIdentifiers.downloadsGalleryList)
                .refreshable { store.send(.refreshDownloads) }
                // Scoped to row IDENTITY, never to the snapshot: `observeDownloads` re-emits the whole
                // list as pages land, so animating on `filteredDownloads` would animate every progress
                // tick. Keyed on the id list, only membership moves — a confirmed delete, a folder or
                // keyword filter change — so the deletion reads as the standard List collapse instead
                // of the snapshot snapping the row out with no transition at all.
                // Under Reduce Motion the row snaps out instead of collapsing; delete flow and manifest unchanged.
                .animation(reduceMotion ? nil : .default, value: store.filteredDownloads.map(\.id))
                .onChange(of: store.filteredDownloads.map(\.id), initial: true) { previousIDs, ids in
                    store.visibleGalleryID = GalleryScrollAnchor.retaining(
                        store.visibleGalleryID, previousIDs: previousIDs, currentIDs: ids
                    )
                }
        }
    }

    private var effectiveDisplayMode: GalleryListDisplayMode {
        #if os(macOS) || os(visionOS)
        .grid
        #else
        store.setting.galleryListPresentation[.downloads]
        #endif
    }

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

    @ContentBuilder
    private func downloadContent(for displayMode: GalleryListDisplayMode) -> some View {
        switch displayMode {
        case .row:
            DownloadRows(
                store: store,
                rows: visibleRows,
                isSignedIn: didLogin,
                rowFocus: $focusedRowID,
                scrollPositionID: $store.visibleGalleryID,
                openInspectorAction: openInspector
            )

        case .grid:
            #if os(macOS)
            ScrollView {
                LazyVGrid(
                    columns: gridColumns,
                    spacing: 8
                ) {
                    ForEach(visibleRows, id: \.state.id) { rowStore in
                        DownloadGalleryItem(
                            store: store,
                            rowStore: rowStore,
                            layout: .grid,
                            isSignedIn: didLogin,
                            rowFocus: $focusedRowID,
                            openInspectorAction: { openInspector(rowStore.state.id) },
                            onInspectorDismiss: restoreInspectorFocus,
                            onMacSelect: { isMacGridFocused = true }
                        )
                        .id(rowStore.state.id)
                        .onGeometryChange(for: CGRect.self) { geometry in
                            geometry.frame(in: .named(Self.marqueeCoordinateSpace))
                        } action: { _, frame in
                            itemFrames[rowStore.state.id] = frame
                        }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(
                    minWidth: scrollViewportSize.width,
                    minHeight: scrollViewportSize.height,
                    alignment: .topLeading
                )
                .background {
                    let selectedURLs = store.filteredDownloads
                        .filter({ store.selection.selectedIDs.contains($0.gid) })
                        .compactMap(\.gallery.galleryURL)
                    MacMarqueeBackdropView(
                        canSelectAll: !visibleRows.isEmpty,
                        canCopySelection: !selectedURLs.isEmpty,
                        onEmptyClick: {
                            if !store.selection.selectedIDs.isEmpty {
                                store.send(.endSelection)
                            }
                        },
                        onMarqueeStart: {
                            marqueeBaseSelection = store.selection.selectedIDs
                        },
                        onMarqueeChange: { start, current, modifier in
                            marqueeStart = start
                            marqueeCurrent = current
                            let rect = DownloadsMarqueeSelection.normalizedRect(from: start, to: current)
                            let intersecting = DownloadsMarqueeSelection.intersectingIDs(
                                in: rect,
                                itemFrames: itemFrames
                            )
                            store.send(.updateMarqueeSelection(
                                intersectingGIDs: intersecting,
                                baseSelection: marqueeBaseSelection,
                                modifier: modifier
                            ))
                        },
                        onMarqueeEnd: {
                            marqueeStart = nil
                            marqueeCurrent = nil
                            marqueeBaseSelection = []
                        },
                        onSelectAll: {
                            store.send(.selectAllVisible)
                        },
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
                .coordinateSpace(name: Self.marqueeCoordinateSpace)
                .platformScrollEdgeEffect(.soft, for: .top)
            }
            .focusable()
            .focusEffectDisabled()
            .focused($isMacGridFocused)
            .onKeyPress(.return) {
                guard store.selection.selectedIDs.count == 1,
                      let selectedGID = store.selection.selectedIDs.first,
                      store.filteredDownloads.contains(where: { $0.gid == selectedGID })
                else { return .ignored }
                store.send(.galleryHeroTapped(
                    selectedGID, heroOrigin: GalleryHeroID(scope: .downloads, gid: selectedGID)
                ))
                return .handled
            }
            .onScrollGeometryChange(for: CGSize.self) { $0.containerSize } action: { _, size in
                scrollViewportSize = size
            }
            .onChange(of: visibleRows.map(\.state.id)) { _, ids in
                let idSet = Set(ids)
                itemFrames = itemFrames.filter({ idSet.contains($0.key) })
            }
            .scrollPosition(id: $store.visibleGalleryID, anchor: .top)
            #else
            ScrollView {
                LazyVGrid(
                    columns: gridColumns,
                    spacing: GalleryGridLayout.rowSpacing
                ) {
                    ForEach(visibleRows, id: \.state.id) { rowStore in
                        DownloadGalleryItem(
                            store: store,
                            rowStore: rowStore,
                            layout: .grid,
                            isSignedIn: didLogin,
                            rowFocus: $focusedRowID,
                            openInspectorAction: { openInspector(rowStore.state.id) },
                            onInspectorDismiss: restoreInspectorFocus
                        )
                        .id(rowStore.state.id)
                    }
                }
                .scrollTargetLayout()
                .onGeometryChange(for: CGFloat.self, of: \.size.width) {
                    gridWidth = $0
                }
                .padding(.trailing)
                .platformScrollEdgeEffect(.soft, for: .top)
            }
            .scrollPosition(id: $store.visibleGalleryID, anchor: .top)
            .gridLeadingMargin()
            #endif
        }
    }

    #if os(macOS)
    private var marqueeRect: CGRect? {
        guard let marqueeStart, let marqueeCurrent else { return nil }
        return DownloadsMarqueeSelection.normalizedRect(from: marqueeStart, to: marqueeCurrent)
    }
    #endif

    private var showsEmptyState: Bool {
        store.loadingState == .idle && store.filteredDownloads.isEmpty
    }

    /// The row stores the current keyword and folder filter admit.
    private var visibleRows: [StoreOf<DownloadRowReducer>] {
        let visible = Set(store.filteredDownloads.map(\.id))
        return store.scope(\.rows, action: \.rows).filter({ visible.contains($0.state.id) })
    }

    private func openInspector(_ id: String) {
        inspectorOriginID = id
        store.send(.inspectorButtonTapped(id))
    }

    private func restoreInspectorFocus() {
        defer { inspectorOriginID = nil }
        guard let inspectorOriginID,
              visibleRows.contains(where: { $0.state.id == inspectorOriginID })
        else { return }
        focusedRowID = inspectorOriginID
    }

    @ContentBuilder private var emptyStateView: some View {
        if store.downloads.isEmpty {
            ContentUnavailableView {
                Label(.downloadsEmptyTitle, systemSymbol: .squareAndArrowDown)
            } description: {
                Text(.downloadsEmptyDescription)
            }
        } else {
            ContentUnavailableView {
                Label(.noMatchingFilters, systemSymbol: .line3HorizontalDecreaseCircle)
            } actions: {
                Button(.clearFilters) {
                    store.keyword = ""
                    store.folderFilter = .all
                }
                .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                .interactiveHover(.highlight, in: .capsule)
                .padding()
            }
        }
    }

    @ContentBuilder private func toolbar() -> some ToolbarContent {
        #if os(iOS)
        if store.selection.isActive {
            selectionToolbar()
        } else {
            browsingToolbar()
        }
        #else
        browsingToolbar()
        #endif
    }

    #if os(iOS)
    private func selectionToolbar() -> some ToolbarContent {
        let loadedIDs = store.filteredDownloads.map(\.gid)
        return SelectionBarContent(
            selectedCount: store.selection.selectedIDs.count,
            loadedCount: loadedIDs.count,
            pageWidth: pageWidth,
            areAllSelected: store.selection.containsAll(of: loadedIDs),
            layout: Binding($setting).galleryListPresentation[.downloads],
            isDisabled: store.runningBatch != nil,
            isLayoutSwitchDisabled: hasArmedConfirmation,
            toggleSelectAll: { store.send(.toggleSelectAll) },
            confirm: { store.send(.endSelection) }
        )
    }

    /// Pause, Resume and Delete on the selected downloads, each off while it applies to none of them (D-12). One runs
    /// at a time.
    private var selectionActions: some View {
        let running = store.runningBatch
        return SelectionToolbar {
            SelectionToolbarButton(.pause, systemSymbol: .pauseFill, isRunning: running == .pause) {
                store.send(.pauseSelectionTapped)
            }
            .disabled(running != nil || !store.canPauseSelection)
            .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionPause)
            SelectionToolbarButton(
                .resume, systemSymbol: .playFill, colorRole: .tinted, isRunning: running == .resume
            ) {
                store.send(.resumeSelectionTapped)
            }
            .disabled(running != nil || !store.canResumeSelection)
            .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionResume)
            SelectionToolbarButton(
                .RLocalizable.delete, systemSymbol: .trash, colorRole: .destructive, isRunning: running == .delete
            ) {
                store.send(.deleteSelectionTapped)
            }
            .disabled(running != nil || !store.canDeleteSelection)
            .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionDelete)
            // On the control that asks, so the confirmation points at it.
            .confirmationDialog($store.scope(\.$confirmationDialog, action: \.confirmationDialog))
        }
        // The board stands the row 4 pt above the safe area on iPhone and 12 pt above it in a wide window.
        .padding(.bottom, horizontalSizeClass == .regular ? 12 : 4)
    }
    #endif

    @ContentBuilder private func browsingToolbar() -> some ToolbarContent {
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if os(iOS)
            GalleryLayoutPicker(scope: .downloads)
                .disabled(hasArmedConfirmation)
            #endif
            Menu {
                Picker(selection: $store.folderFilter) {
                    Text(DownloadFolderFilter.all.title).tag(DownloadFolderFilter.all)
                    ForEach(store.folders, id: \.self) { folder in
                        Text(DownloadFolderFilter.folder(folder).title).tag(DownloadFolderFilter.folder(folder))
                    }
                } label: {
                    Text(.RLocalizable.filters)
                }
                .pickerStyle(.inline)
                if showsFolderManagement {
                    Divider()
                    Button {
                        store.send(.folderManagerButtonTapped)
                    } label: {
                        #if os(macOS)
                        Label(.RLocalizable.menuManageFolders, systemSymbol: .folderBadgeGearshape)
                        #else
                        Label(.RLocalizable.manageFolders, systemSymbol: .folderBadgeGearshape)
                        #endif
                    }
                    if store.folders.isEmpty {
                        Button {
                            store.send(.createDefaultFolder)
                        } label: {
                            Label(.RLocalizable.createDefaultFolder, systemSymbol: .folderBadgePlus)
                        }
                        .disabled(store.isCreatingDefaultFolder)
                    }
                }
            } label: {
                Label(.RLocalizable.filters, systemSymbol: .dialLow)
                    .symbolRenderingMode(.hierarchical)
            }
            #if os(macOS)
            .menuIndicator(.hidden)
            #endif
        }
        #if os(iOS)
        // Last in the bar, with Select as its only row (G-01).
        PlatformToolbarOverflowMenu {
            SelectGalleriesMenuSection(isDisabled: store.filteredDownloads.isEmpty) {
                store.send(.selectTapped)
            }
        }
        #endif
    }

    private var hasArmedConfirmation: Bool {
        store.confirmationDialog != nil || store.rows.contains(where: { $0.confirmationDialog != nil })
    }

}

/// Native List supplies swipe actions; its anchored rows bridge scroll restoration to the grid.
private struct DownloadRows: View {
    let store: StoreOf<DownloadsReducer>
    let rows: [StoreOf<DownloadRowReducer>]
    let isSignedIn: Bool
    let rowFocus: AccessibilityFocusState<String?>.Binding
    @Binding var scrollPositionID: String?
    let openInspectorAction: (String) -> Void

    init(
        store: StoreOf<DownloadsReducer>,
        rows: [StoreOf<DownloadRowReducer>],
        isSignedIn: Bool,
        rowFocus: AccessibilityFocusState<String?>.Binding,
        scrollPositionID: Binding<String?>,
        openInspectorAction: @escaping (String) -> Void
    ) {
        self.store = store
        self.rows = rows
        self.isSignedIn = isSignedIn
        self.rowFocus = rowFocus
        _scrollPositionID = scrollPositionID
        self.openInspectorAction = openInspectorAction
    }

    var body: some View {
        GalleryAnchoredList(anchorID: $scrollPositionID, ids: rows.map(\.state.id)) {
            ForEach(rows, id: \.state.id) { rowStore in
                DownloadGalleryItem(
                    store: store,
                    rowStore: rowStore,
                    layout: .row,
                    isSignedIn: isSignedIn,
                    rowFocus: rowFocus,
                    openInspectorAction: { openInspectorAction(rowStore.state.id) }
                )
                .id(rowStore.state.id)
                .galleryRowAnchor(rowStore.state.id)
            }
        }
    }
}

#Preview("Initial") {
    DownloadsView(
        store: .init(
            initialState: {
                func manifest(gid: String, title: String, rating: Float, pageCount: Int) -> DownloadManifest {
                    .init(
                        gid: gid, host: .ehentai, token: "", title: title, jpnTitle: nil,
                        category: .doujinshi, language: .english, remoteCoverURL: nil,
                        uploader: "Anonymous", tags: [], postedDate: .now, rating: rating,
                        pages: Dictionary(uniqueKeysWithValues: (1...pageCount).map { ($0, "") })
                    )
                }
                var state = DownloadsReducer.State()
                state.loadingState = .idle
                state.downloads = [
                    .init(
                        manifest: manifest(gid: "1", title: "Sample Download 1", rating: 4.5, pageCount: 24),
                        folderURL: .mock, folderName: "[1] Sample Download 1",
                        localCoverURL: nil, localPageURLs: [:], modificationDate: .now,
                        displayStatus: .completed
                    ),
                    .init(
                        manifest: manifest(gid: "2", title: "Sample Download 2", rating: 3.0, pageCount: 40),
                        folderURL: .mock, folderName: "[2] Sample Download 2",
                        localCoverURL: nil, localPageURLs: [:], modificationDate: .now,
                        displayStatus: .active
                    )
                ]
                return state
            }(),
            reducer: DownloadsReducer.init
        )
    )
}
