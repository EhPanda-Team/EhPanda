import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import GalleryFeature
import GalleryListComponents
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI

/// A downloaded gallery rendered in either of the Library Downloads presentations.
///
/// The row and grid use the same action builders and status predicates. The child store remains
/// responsible for the per-gallery delete confirmation, so an observation tick can never retarget
/// a pending confirmation at a different gallery.
struct DownloadGalleryItem: View {
    enum Layout {
        case row
        case grid
    }

    @SharedReader(.user) private var user: User
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]
    @State private var gridCellWidth: CGFloat?
    #if os(macOS)
    @State private var showsMacInspector = false
    #endif

    @Bindable var store: StoreOf<DownloadsReducer>
    @Bindable var rowStore: StoreOf<DownloadRowReducer>
    let layout: Layout
    let isSignedIn: Bool
    let rowFocus: AccessibilityFocusState<String?>.Binding
    let openInspectorAction: () -> Void
    var onInspectorDismiss: () -> Void = {}

    private var download: DownloadedGallery { rowStore.download }
    private var isMacInspectorAnchored: Bool {
        #if os(macOS)
        store.destination?.inspector?.gid == rowStore.state.id
        #else
        false
        #endif
    }
    private var effectiveGallery: Gallery {
        download.gallery.applying(favoriteMarks: favoriteMarks, user: user)
    }

    var body: some View {
        switch layout {
        case .row:
            row
        case .grid:
            grid
        }
    }
}

private extension DownloadGalleryItem {
    var row: some View {
        rowContent
            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                inspectButton
                if canMove {
                    moveButton
                        .tint(.teal)
                }
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                if download.canTriggerUpdate {
                    updateButton
                        .tint(.orange)
                }
                if download.canTogglePause {
                    pauseButton
                        .tint(download.displayStatus == .inactive ? .accentColor : .indigo)
                }
                deleteButton(role: nil)
                    .tint(.red)
            }
            .accessibilityRepresentation {
                rowContent
            }
            .contextMenu {
                openSection
                managementMenu
            }
            .confirmationDialog(
                $rowStore.scope(\.$confirmationDialog, action: \.confirmationDialog)
            )
    }

    var rowContent: some View {
        DownloadListRow(
            download: download,
            rowFocus: rowFocus,
            readAction: { store.send(.openReading(download.gid)) }
        ) {
            store.send(.galleryTapped(download.gid))
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.downloadGallery(gid: download.gid))
        .accessibilityActions {
            favoritesAccessibilityActions
            ForEach(queueOperations.reversed(), id: \.self) { operation in
                queueButton(operation)
            }
        }
        // Swipe actions become native accessibility actions; queue operations and signed-in Favorites actions
        // have no swipe action, so the modifier above adds them in reverse rotor order. Read is provided by
        // the tap interaction.
    }

    var grid: some View {
        Button {
            store.send(.galleryTapped(download.gid))
        } label: {
            gridCell
                .contentShape(.rect(cornerRadius: 15))
                .onGeometryChange(for: CGFloat.self, of: \.size.width) {
                    gridCellWidth = $0
                }
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #else
        .buttonStyle(.borderless)
        #endif
        .modifier(GalleryReadInteraction(
            detailAction: { store.send(.galleryTapped(download.gid)) },
            readAction: { store.send(.openReading(download.gid)) },
            includesAccessibilityAction: false
        ))
        .interactiveHover(.lift, in: .rect(cornerRadius: 15))
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityFocused(rowFocus, equals: download.id)
        .accessibilityIdentifier(AccessibilityIdentifiers.downloadGallery(gid: download.gid))
        .contextMenu {
            managementMenu
        } preview: {
            gridCell
                .frame(width: gridCellWidth)
                .fixedSize(horizontal: false, vertical: true)
                .padding(12)
                .background(.background, in: .rect(cornerRadius: 24))
        }
        .accessibilityActions {
            deleteButton(role: .destructive)
            favoritesAccessibilityActions
            ForEach(queueOperations.reversed(), id: \.self) { operation in
                queueButton(operation)
            }
            if download.canTogglePause { pauseButton }
            if download.canTriggerUpdate { updateButton }
            if canMove { moveButton }
            inspectButton
            readButton
        }
        .confirmationDialog(
            $rowStore.scope(\.$confirmationDialog, action: \.confirmationDialog)
        )
        #if os(macOS)
        .padding(4)
        .overlay {
            if isMacInspectorAnchored {
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
        .onChange(of: isMacInspectorAnchored, initial: true) { _, isAnchored in
            if showsMacInspector != isAnchored {
                showsMacInspector = isAnchored
            }
        }
        .onChange(of: showsMacInspector) { _, isShown in
            if !isShown, isMacInspectorAnchored {
                store.send(.destination(.dismiss))
                onInspectorDismiss()
            }
        }
        .popover(isPresented: $showsMacInspector, arrowEdge: .trailing) {
            if let inspectorStore = $store.scope(\.$destination, action: \.destination).inspector.wrappedValue {
                DownloadInspectorView(store: inspectorStore)
                    .privacyMask()
            }
        }
        #endif
    }

    var gridCell: some View {
        GalleryThumbnailCell(
            gallery: download.gallery,
            coverSource: .static(download.coverURL),
            downloadBadge: download.badge,
            showsRating: false,
            onDownloadBadgeTap: macBadgeTapAction
        )
        .tint(.primary)
        .multilineTextAlignment(.leading)
    }

    private var macBadgeTapAction: (() -> Void)? {
        #if os(macOS)
        openInspectorAction
        #else
        nil
        #endif
    }

    var canMove: Bool {
        download.displayStatus != .active && !moveDestinations.isEmpty
    }

    var moveDestinations: [String] {
        store.folders.filter({ $0 != download.folderName })
    }

    var detailButton: some View {
        Button {
            store.send(.galleryTapped(download.gid))
        } label: {
            Label(.RLocalizable.detail, systemSymbol: .infoCircle)
        }
    }

    var readButton: some View {
        Button {
            store.send(.openReading(download.gid))
        } label: {
            Label(.RLocalizable.read, systemSymbol: .bookFill)
        }
    }

    var inspectButton: some View {
        Button {
            openInspectorAction()
        } label: {
            Label(.downloadStatus, systemSymbol: .listBulletRectanglePortrait)
        }
    }

    var moveButton: some View {
        Button {
            rowStore.send(.moveButtonTapped(destinations: moveDestinations))
        } label: {
            Label(.move, systemSymbol: .folder)
        }
    }

    var moveMenu: some View {
        Menu {
            ForEach(moveDestinations, id: \.self) { folder in
                Button(folder) {
                    store.send(.moveDownload(gid: download.gid, folderName: folder))
                }
            }
        } label: {
            Label(.moveToFolder, systemSymbol: .folder)
        }
    }

    var updateButton: some View {
        Button {
            store.send(.updateDownload(download.gid))
        } label: {
            Label(.RLocalizable.update, systemSymbol: .arrowTrianglehead2ClockwiseRotate90)
        }
    }

    var pauseButton: some View {
        Button {
            store.send(.toggleDownloadPause(download.gid))
        } label: {
            Label(
                download.displayStatus == .inactive ? .resume : .pause,
                systemSymbol: download.displayStatus == .inactive ? .playFill : .pauseFill
            )
        }
    }

    var queueOperations: [DownloadQueueOperation] {
        DownloadQueueOperation.allCases.filter({ operation in
            operation.isApplicable(status: download.displayStatus, place: download.queuePlace)
        })
    }

    func queueButton(_ operation: DownloadQueueOperation) -> some View {
        Button {
            store.send(.performQueueOperation(gid: download.gid, operation: operation))
        } label: {
            Label(operation.title, systemSymbol: operation.symbol)
        }
    }

    @ViewBuilder
    var queueMenuItems: some View {
        ForEach(queueOperations.filter({ !$0.sitsInReorderMenu }), id: \.self) { operation in
            queueButton(operation)
        }
        let reorderOperations = queueOperations.filter({ $0.sitsInReorderMenu })
        if !reorderOperations.isEmpty {
            Menu {
                ForEach(reorderOperations, id: \.self) { operation in
                    queueButton(operation)
                }
            } label: {
                Label(.reorder, systemSymbol: .arrowUpArrowDown)
            }
        }
    }

    func deleteButton(role: ButtonRole?) -> some View {
        Button(role: role) {
            rowStore.send(.deleteButtonTapped)
        } label: {
            Label(.RLocalizable.delete, systemSymbol: .trash)
        }
    }

    /// Whether the queue section has an item. The section is left out when it has none, so a finished
    /// download shows no empty group and no doubled divider.
    var hasQueueSection: Bool {
        download.canTriggerUpdate || download.canTogglePause || !queueOperations.isEmpty
    }

    /// The list row's first context-menu section: where the download opens.
    @ViewBuilder
    var openSection: some View {
        Section {
            detailButton
            readButton
        }
    }

    var favoritesAccessibilityActions: some View {
        GalleryFavoritesAccessibilityActions(
            isSignedIn: isSignedIn,
            isFavorite: effectiveGallery.isFavorite,
            onAdd: { store.send(.favorites(.openCategoryPicker(effectiveGallery))) },
            onChangeCategory: { store.send(.favorites(.openCategoryPicker(effectiveGallery))) },
            onRemove: { store.send(.favorites(.remove(gids: [effectiveGallery.gid]))) }
        )
    }

    /// The context menu both presentations share, in sections without headers: this download, the queue
    /// (only when it has an item), signed-in Favorites actions, and Delete on its own.
    @ViewBuilder
    var managementMenu: some View {
        Section {
            inspectButton
            if canMove {
                moveMenu
            }
        }
        if hasQueueSection {
            Section {
                if download.canTriggerUpdate {
                    updateButton
                }
                if download.canTogglePause {
                    pauseButton
                }
                queueMenuItems
            }
        }
        GalleryFavoritesMenuSection(
            isSignedIn: isSignedIn,
            isFavorite: effectiveGallery.isFavorite,
            currentSlot: effectiveGallery.favoriteTagIndex,
            user: user,
            onAdd: { store.send(.favorites(.add(effectiveGallery, slot: $0))) },
            onChangeCategory: { store.send(.favorites(.move(gids: [effectiveGallery.gid], slot: $0))) },
            onRemove: { store.send(.favorites(.remove(gids: [effectiveGallery.gid]))) }
        )
        Section {
            deleteButton(role: .destructive)
        }
    }
}

private extension DownloadQueueOperation {
    var title: LocalizedStringResource {
        switch self {
        case .downloadNow:
            .downloadNow
        case .downloadNext:
            .downloadNext
        case .moveUp:
            .moveUp
        case .moveDown:
            .moveDown
        case .downloadLast:
            .downloadLast
        }
    }

    var symbol: SFSymbol {
        switch self {
        case .downloadNow:
            .arrowDownCircle
        case .downloadNext:
            .textLineFirstAndArrowtriangleForward
        case .moveUp:
            .arrowUp
        case .moveDown:
            .arrowDown
        case .downloadLast:
            .textLineLastAndArrowtriangleForward
        }
    }

    /// The three position moves share the Reorder submenu; Download Next stays directly in the menu (B-5).
    var sitsInReorderMenu: Bool {
        switch self {
        case .moveUp, .moveDown, .downloadLast:
            true
        case .downloadNow, .downloadNext:
            false
        }
    }
}
