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
    @SharedReader(.didLogin) private var didLogin: Bool
    @AccessibilityFocusState private var focusedRowID: String?
    @State private var inspectorOriginID: String?
    #if !os(macOS)
    @ScaledMetric(relativeTo: .callout) private var minCellWidth: CGFloat = 180
    #endif
    @Bindable private var store: StoreOf<DownloadsReducer>

    private let showsFolderManagement: Bool
    private let libraryTitleMenu: LibraryTitleMenu?

    public init(
        store: StoreOf<DownloadsReducer>, showsFolderManagement: Bool = false,
        libraryTitleMenu: LibraryTitleMenu? = nil
    ) {
        self.store = store
        self.showsFolderManagement = showsFolderManagement
        self.libraryTitleMenu = libraryTitleMenu
    }

    public var body: some View {
        GalleryNavigationContainer(
            store: store,
            state: \.path,
            action: \.path
        ) {
            downloadsList
                .platformScrollEdgeEffect(.soft, for: .top)
                .overlay {
                    emptyStateView
                        .padding(.horizontal, 24)
                        .animation(.default) {
                            $0.visible(showsEmptyState)
                        }
                }
                .searchable(text: $store.keyword, placement: .platformDrawer)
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
                .platformFullScreenCover(
                    item: $store.scope(\.$destination, action: \.destination).reading
                ) { store in
                    ReadingView(store: store)
                    .privacyMask()
                }
                // Reports refused Pause/Resume and default-folder creation failures.
                .toast($store.scope(\.$toast, action: \.toast))
                .galleryFavorites(store.scope(\.favorites, action: \.favorites)) { gid in
                    focusedRowID = gid
                }
                .modifier(LibraryNavigationTitle(
                    title: String(localized: .RLocalizable.downloads), menu: libraryTitleMenu
                ))
                .toolbar(content: toolbar)
        }
    }
}

// MARK: Subviews
private extension DownloadsView {
    @ContentBuilder private var downloadsList: some View {
        switch store.loadingState {
        case .loading where store.downloads.isEmpty:
            LoadingView()

        default:
            downloadContent(for: effectiveDisplayMode)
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
        #if os(macOS)
        .grid
        #else
        store.setting.galleryListPresentation[.downloads]
        #endif
    }

    private var gridColumns: [GridItem] {
        #if os(macOS)
        [GridItem(.adaptive(minimum: 132, maximum: 170), spacing: 12, alignment: .top)]
        #else
        [GridItem(.adaptive(minimum: minCellWidth), spacing: 12, alignment: .top)]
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
            ScrollView {
                LazyVGrid(
                    columns: gridColumns,
                    spacing: 16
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
                #if os(macOS)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                #else
                .padding(.horizontal)
                #endif
                .platformScrollEdgeEffect(.soft, for: .top)
            }
            .scrollPosition(id: $store.visibleGalleryID, anchor: .top)
        }
    }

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
        ToolbarItemGroup(placement: .platformTopBarTrailing) {
            #if !os(macOS)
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
    }

    private var hasArmedConfirmation: Bool {
        store.rows.contains(where: { $0.confirmationDialog != nil })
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
