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

    @Environment(\.galleryHeroNamespace) private var galleryHeroNamespace
    @SharedReader(.user) private var user: User
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]
    @State private var gridCellSize: CGSize?
    #if os(macOS)
    @Environment(\.openURL) private var openURL
    @State private var showsMacInspector = false
    #endif

    @Bindable var store: StoreOf<DownloadsReducer>
    @Bindable var rowStore: StoreOf<DownloadRowReducer>
    let layout: Layout
    let isSignedIn: Bool
    let rowFocus: AccessibilityFocusState<String?>.Binding
    let openInspectorAction: () -> Void
    var onInspectorDismiss: () -> Void = {}
    var onMacSelect: () -> Void = {}

    private var download: DownloadedGallery { rowStore.download }
    /// How this gallery draws while the page is selecting galleries, `nil` otherwise. macOS never turns the mode on.
    private var selectionMark: GallerySelectionMark? {
        guard store.selection.isActive else { return nil }
        return store.selection.selectedIDs.contains(download.gid) ? .selected : .unselected
    }
    /// While selecting, a gallery only chooses: it has no read, swipe action, context menu or custom action (D-08).
    private var isSelecting: Bool { selectionMark != nil }
    private var isSelected: Bool {
        #if os(macOS)
        store.selection.selectedIDs.contains(download.gid)
        #else
        selectionMark == .selected
        #endif
    }
    private var isMacInspectorAnchored: Bool {
        #if os(macOS)
        store.destination?.inspector?.gid == rowStore.state.id
        #else
        false
        #endif
    }
    private var macTextBottomPadding: CGFloat? {
        #if os(macOS)
        0
        #else
        nil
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
        rowContent(includesReaderHero: true)
            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                if !isSelecting {
                    inspectButton
                    if canMove {
                        moveButton
                            .tint(.teal)
                    }
                }
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                if !isSelecting {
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
            }
            .accessibilityRepresentation {
                rowContent(includesReaderHero: false)
            }
            .contextMenu {
                if !isSelecting {
                    openSection
                    selectSection
                    managementMenu
                }
            }
            .confirmationDialog(
                $rowStore.scope(\.$confirmationDialog, action: \.confirmationDialog)
            )
            .platformMatchedTransitionSource(
                id: heroID,
                in: galleryHeroNamespace,
                clipShape: .rect(cornerRadius: 10, style: .continuous)
            )
    }

    func rowContent(includesReaderHero: Bool) -> some View {
        DownloadListRow(
            download: download,
            rowFocus: rowFocus,
            selectionMark: selectionMark,
            readAction: isSelecting ? nil : { store.send(.openReading(download.gid)) },
            selectAction: rowSelectAction,
            readerHeroID: (!isSelecting && includesReaderHero) ? readerHeroID : nil
        ) {
            activate()
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.downloadGallery(gid: download.gid))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityActions {
            if !isSelecting {
                favoritesAccessibilityActions
                ForEach(queueOperations.reversed(), id: \.self) { operation in
                    queueButton(operation)
                }
            }
        }
        // Swipe actions become native accessibility actions; queue operations and signed-in Favorites actions
        // have no swipe action, so the modifier above adds them in reverse rotor order. Read is provided by
        // the tap interaction, and Select by the row under it.
    }

    private var rowSelectAction: (() -> Void)? {
        #if os(iOS)
        isSelecting ? nil : { store.send(.selectGalleryTapped(gid: download.gid)) }
        #else
        nil
        #endif
    }

    private var heroID: GalleryHeroID {
        GalleryHeroID(scope: .downloads, gid: download.gid)
    }

    private var readerHeroID: ReaderHeroID {
        ReaderHeroID.listCover(scope: .downloads, gid: download.gid)
    }

    /// The tap and default action of a row or a cell: it chooses the gallery while selecting, else opens it.
    func activate() {
        if isSelecting {
            store.send(.toggleSelection(gid: download.gid))
        } else {
            store.send(.galleryHeroTapped(download.gid, heroOrigin: heroID))
        }
    }

    var grid: some View {
        Button {
            #if os(macOS)
            onMacSelect()
            let modifier = MacDownloadsModifierHelper.currentSelectionModifier()
            store.send(.selectGallery(gid: download.gid, modifier: modifier))
            #else
            activate()
            #endif
        } label: {
            gridCell(includesReaderHero: true)
                .contentShape(.rect(cornerRadius: 15))
                .onGeometryChange(for: CGSize.self, of: \.size) {
                    gridCellSize = $0
                }
        }
        #if os(macOS)
        .buttonStyle(.plain)
        .simultaneousGesture(
            TapGesture(count: 2)
                .onEnded {
                    store.send(.galleryHeroTapped(download.gid, heroOrigin: heroID))
                }
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        #else
        .buttonStyle(.borderless)
        // While selecting, the cell is a plain button: a tap anywhere, the cover included, chooses the gallery.
        .modifier(GalleryReadInteraction(
            detailAction: { store.send(.galleryHeroTapped(download.gid, heroOrigin: heroID)) },
            readAction: isSelecting ? nil : { store.send(.openReading(download.gid)) },
            includesAccessibilityAction: false
        ))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        #endif
        .interactiveHover(.lift, in: .rect(cornerRadius: 15))
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityFocused(rowFocus, equals: download.id)
        .accessibilityIdentifier(AccessibilityIdentifiers.downloadGallery(gid: download.gid))
        .contextMenu {
            if !isSelecting {
                if usesBatchContextMenu {
                    macBatchContextMenu
                } else {
                    selectSection
                    managementMenu
                }
            }
        } preview: {
            GalleryLiftedCard(cellSize: gridCellSize) {
                gridCell(includesReaderHero: false)
            }
        }
        .accessibilityActions {
            if !isSelecting {
                deleteButton(role: .destructive)
                favoritesAccessibilityActions
                ForEach(queueOperations.reversed(), id: \.self) { operation in
                    queueButton(operation)
                }
                if download.canTogglePause { pauseButton }
                if download.canTriggerUpdate { updateButton }
                if canMove { moveButton }
                inspectButton
                selectButton
                readButton
            }
        }
        .confirmationDialog(
            $rowStore.scope(\.$confirmationDialog, action: \.confirmationDialog)
        )
        .platformMatchedTransitionSource(
            id: heroID,
            in: galleryHeroNamespace,
            clipShape: .rect(cornerRadius: 15, style: .continuous)
        )
        #if os(macOS)
        .padding(8)
        .overlay {
            if isSelected || isMacInspectorAnchored {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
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
        .popover(isPresented: $showsMacInspector, attachmentAnchor: .rect(.bounds), arrowEdge: .trailing) {
            if let inspectorStore = $store.scope(\.$destination, action: \.destination).inspector.wrappedValue {
                DownloadInspectorView(store: inspectorStore)
                    .privacyMask()
            }
        }
        #endif
    }

    func gridCell(includesReaderHero: Bool) -> some View {
        GalleryThumbnailCell(
            gallery: download.gallery,
            coverSource: .static(download.coverURL),
            downloadBadge: download.badge,
            showsRating: false,
            textBottomPadding: macTextBottomPadding,
            onDownloadBadgeTap: macBadgeTapAction,
            selectionMark: selectionMark,
            readerHeroID: (!isSelecting && includesReaderHero) ? readerHeroID : nil
        )
        .tint(.primary)
        .multilineTextAlignment(.leading)
    }

    private var usesBatchContextMenu: Bool {
        #if os(macOS)
        effectiveBatchTargets.count > 1
        #else
        false
        #endif
    }

    @ViewBuilder
    private var macBatchContextMenu: some View {
        #if os(macOS)
        batchManagementMenu(for: effectiveBatchTargets)
        #endif
    }

    #if os(macOS)
    private var effectiveBatchTargets: [DownloadedGallery] {
        let selectedIDs = store.selection.selectedIDs
        guard selectedIDs.contains(download.gid), selectedIDs.count > 1 else {
            return [download]
        }
        let selected = store.filteredDownloads.filter({ selectedIDs.contains($0.gid) })
        return selected.count > 1 ? selected : [download]
    }

    @ViewBuilder
    private func batchManagementMenu(for targets: [DownloadedGallery]) -> some View {
        let layout = DownloadsMacBatchMenuLayout(
            targets: targets,
            folders: store.folders,
            favoriteMarks: favoriteMarks,
            isSignedIn: isSignedIn,
            user: user
        )
        ForEach(Array(layout.sections.enumerated()), id: \.offset) { _, items in
            Section {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    batchMenuItemView(item, layout: layout)
                }
            }
        }
    }

    @ViewBuilder
    private func batchMenuItemView(
        _ item: DownloadsMacBatchMenuLayout.Item, layout: DownloadsMacBatchMenuLayout
    ) -> some View {
        switch item {
        case .copyLink:
            Button {
                MacGridSelectionPlatform.copyLinksToPasteboard(layout.targetURLs)
            } label: {
                Label(.RLocalizable.menuCopyLink, systemSymbol: .documentOnDocument)
            }

        case .openInBrowser:
            Button {
                for url in layout.targetURLs {
                    openURL(url)
                }
            } label: {
                Label(.RLocalizable.openInBrowser, systemSymbol: .safari)
            }

        case .moveTo(let folders):
            Menu {
                ForEach(folders, id: \.self) { folder in
                    Button(folder) {
                        store.send(.moveDownloads(gids: layout.targetGIDs, folderName: folder))
                    }
                }
            } label: {
                Label(.moveToFolder, systemSymbol: .folder)
            }

        case .update(let updatableGIDs):
            Button {
                store.send(.updateDownloads(gids: updatableGIDs))
            } label: {
                Label(.RLocalizable.update, systemSymbol: .arrowTrianglehead2ClockwiseRotate90)
            }

        case .pause(let pausableGIDs):
            Button {
                store.send(.pauseDownloads(gids: pausableGIDs))
            } label: {
                Label(.pause, systemSymbol: .pauseFill)
            }

        case .resume(let resumableGIDs):
            Button {
                store.send(.resumeDownloads(gids: resumableGIDs))
            } label: {
                Label(.resume, systemSymbol: .playFill)
            }

        case .addToFavorites:
            Menu {
                GalleryFavoritesCategoryMenuItems(user: user, behavior: .add) { slot in
                    store.send(.addFavorites(galleries: layout.unfavorited, slot: slot))
                }
            } label: {
                Label(.RLocalizable.addToFavorites, systemSymbol: .heart)
            }

        case .changeCategory(let disabledSlot):
            Menu {
                GalleryFavoritesCategoryMenuItems(
                    user: user,
                    behavior: .changeDisablingCurrent(disabledSlot)
                ) { slot in
                    store.send(.favorites(.move(gids: layout.favoritedGIDs, slot: slot)))
                }
            } label: {
                Label(.RLocalizable.changeCategory, systemSymbol: .heartFill)
            }

        case .removeFromFavorites:
            Button(role: .destructive) {
                if layout.favoritedGIDs.count > 1 {
                    store.send(.favorites(.openRemoveConfirmation(gids: layout.favoritedGIDs)))
                } else {
                    store.send(.favorites(.remove(gids: layout.favoritedGIDs)))
                }
            } label: {
                Label(.RLocalizable.removeFromFavorites, systemSymbol: .heartSlash)
            }

        case .delete(let count):
            Button(role: .destructive) {
                store.send(.deleteDownloadsButtonTapped(gids: layout.targetGIDs))
            } label: {
                Label(.downloadsDeleteConfirmationAction(count: count), systemSymbol: .trash)
            }
        }
    }
    #endif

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

    /// `Select` in a gallery's press-and-hold menu, in a section of its own, and among its VoiceOver actions (G-20):
    /// it enters select mode with this gallery chosen. iPhone and iPad only.
    @ViewBuilder
    var selectSection: some View {
        #if os(iOS)
        Section {
            selectButton
        }
        #endif
    }

    @ViewBuilder
    var selectButton: some View {
        #if os(iOS)
        Button {
            store.send(.selectGalleryTapped(gid: download.gid))
        } label: {
            Label(.RLocalizable.myTagsSelect, systemSymbol: .checkmarkCircle)
        }
        #endif
    }

    var detailButton: some View {
        Button {
            store.send(.galleryHeroTapped(download.gid, heroOrigin: heroID))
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

/// The sections and items of the macOS multi-selection menu for downloads, in display order, computed from plain
/// values so unit tests can inspect it without hosting a view.
struct DownloadsMacBatchMenuLayout: Equatable, Sendable {
    enum Item: Equatable, Sendable {
        case copyLink
        case openInBrowser
        case moveTo(folders: [String])
        case update([String])
        case pause([String])
        case resume([String])
        case addToFavorites
        case changeCategory(disabledSlot: Int?)
        case removeFromFavorites
        case delete(count: Int)
    }

    let targetGIDs: [String]
    let targetURLs: [URL]
    let unfavorited: [Gallery]
    let favoritedGIDs: [String]
    let sections: [[Item]]

    init(
        targets: [DownloadedGallery],
        folders: [String],
        favoriteMarks: [String: FavoriteMark],
        isSignedIn: Bool,
        user: User
    ) {
        targetGIDs = targets.map(\.gid)
        targetURLs = targets.compactMap(\.gallery.galleryURL)

        var builtSections = [[Item]]()
        if !targetURLs.isEmpty {
            builtSections.append([.copyLink, .openInBrowser])
        }

        let moveFolders = folders.filter { folder in
            targets.contains(where: { $0.displayStatus != .active && $0.folderName != folder })
        }
        if !moveFolders.isEmpty {
            builtSections.append([.moveTo(folders: moveFolders)])
        }

        let updatableGIDs = targets.filter(\.canTriggerUpdate).map(\.gid)
        let pausableGIDs = targets
            .filter({ $0.displayStatus == .active || $0.displayStatus == .queued })
            .map(\.gid)
        let resumableGIDs = targets
            .filter({ $0.displayStatus == .inactive || $0.displayStatus == .error })
            .map(\.gid)
        var queueItems = [Item]()
        if !updatableGIDs.isEmpty {
            queueItems.append(.update(updatableGIDs))
        }
        if !pausableGIDs.isEmpty {
            queueItems.append(.pause(pausableGIDs))
        }
        if !resumableGIDs.isEmpty {
            queueItems.append(.resume(resumableGIDs))
        }
        if !queueItems.isEmpty {
            builtSections.append(queueItems)
        }

        if isSignedIn {
            let galleries = targets.map({
                $0.gallery.applying(favoriteMarks: favoriteMarks, user: user)
            })
            unfavorited = galleries.filter({ !$0.isFavorite })
            let favorited = galleries.filter(\.isFavorite)
            favoritedGIDs = favorited.map(\.gid)
            let distinctSlots = Set(favorited.compactMap(\.favoriteTagIndex))
            let sharedSlot = distinctSlots.count == 1 ? distinctSlots.first : nil

            var favoritesItems = [Item]()
            if !unfavorited.isEmpty {
                favoritesItems.append(.addToFavorites)
            }
            if !favoritedGIDs.isEmpty {
                favoritesItems.append(.changeCategory(disabledSlot: sharedSlot))
                favoritesItems.append(.removeFromFavorites)
            }
            if !favoritesItems.isEmpty {
                builtSections.append(favoritesItems)
            }
        } else {
            unfavorited = []
            favoritedGIDs = []
        }

        if !targetGIDs.isEmpty {
            builtSections.append([.delete(count: targetGIDs.count)])
        }

        sections = builtSections
    }
}
