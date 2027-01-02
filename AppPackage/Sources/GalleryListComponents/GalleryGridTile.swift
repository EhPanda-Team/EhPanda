import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI

struct GalleryGridTile: View {
    @Environment(\.galleryHeroNamespace) private var galleryHeroNamespace
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]
    @State private var cellSize: CGSize?

    let gallery: Gallery
    let showsRating: Bool
    var heroScope: GalleryHeroScope?
    let downloadBadge: DownloadBadge?
    let navigateAction: ((Gallery) -> Void)?
    let readAction: ((Gallery) -> Void)?
    let translateAction: ((String) -> TagTranslationLookup)?
    let favoriteActions: GalleryListFavoriteActions?
    let selection: GalleryListSelection?
    let galleryFocus: AccessibilityFocusState<String?>.Binding
    #if os(macOS)
    var macClickStyle: MacGalleryClickStyle = .open
    var isSelected = false
    var batchTargets = [Gallery]()
    var onSelectTile: (MacGridSelectionModifier) -> Void = { _ in }
    var onClearSelection: () -> Void = {}
    #endif

    private var effectiveGallery: Gallery {
        favoriteActions.map({ gallery.applying(favoriteMarks: favoriteMarks, user: $0.user) }) ?? gallery
    }

    private var isSelecting: Bool {
        selection?.isActive == true
    }

    private var selectionMark: GallerySelectionMark? {
        selection?.mark(for: gallery.id)
    }

    /// `Select` of the context menu and the custom actions, where the page offers it.
    private var selectAction: (() -> Void)? {
        selection?.startAction.map { start in { start(gallery.id) } }
    }

    private var usesMacBatchContextMenu: Bool {
        #if os(macOS)
        batchTargets.count > 1
        #else
        false
        #endif
    }

    private var hasContextMenu: Bool {
        #if os(macOS)
        if usesMacBatchContextMenu {
            return batchTargets.contains(where: { $0.galleryURL != nil }) || favoriteActions?.isSignedIn == true
        }
        return !isSelecting
            && (readAction != nil || favoriteActions?.isSignedIn == true || gallery.galleryURL != nil)
        #else
        !isSelecting && (readAction != nil || favoriteActions?.isSignedIn == true || selectAction != nil)
        #endif
    }

    private var readerHeroID: ReaderHeroID? {
        guard !isSelecting, readAction != nil, let heroScope else { return nil }
        return ReaderHeroID.listCover(scope: heroScope, gid: gallery.gid)
    }

    private func tileContent(includesReaderHero: Bool) -> some View {
        GalleryThumbnailCell(
            gallery: gallery,
            translateAction: translateAction,
            downloadBadge: downloadBadge,
            showsRating: showsRating,
            selectionMark: selectionMark,
            readerHeroID: includesReaderHero ? readerHeroID : nil
        )
        .tint(.primary)
        .multilineTextAlignment(.leading)
    }

    #if os(macOS)
    private func handleMacActivation(_ defaultAction: () -> Void) {
        let modifier = MacGridSelectionPlatform.currentSelectionModifier()
        switch macClickStyle.clickOutcome(modifier: modifier) {
        case .select(let selectionModifier):
            onSelectTile(selectionModifier)
        case .openAndClearSelection:
            onClearSelection()
            defaultAction()
        }
    }
    #endif

    /// A tap on the tile: it chooses the gallery while selecting, else it opens it.
    private func activate() {
        if let selection, selection.isActive {
            selection.toggle(gallery.id)
            return
        }
        #if os(macOS)
        handleMacActivation { navigateAction?(gallery) }
        #else
        navigateAction?(gallery)
        #endif
    }

    var body: some View {
        let tileButton = Button {
            activate()
        } label: {
            tileContent(includesReaderHero: true)
                .contentShape(.rect(cornerRadius: 15))
                .onGeometryChange(for: CGSize.self, of: \.size) {
                    cellSize = $0
                }
        }
        #if os(macOS)
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        #else
        .buttonStyle(.borderless)
        .accessibilityAddTraits(selectionMark == .selected ? .isSelected : [])
        #endif

        applyChrome(to: tileContentView(for: tileButton))
            .platformMatchedTransitionSource(
                id: heroScope.map({ GalleryHeroID(scope: $0, gid: gallery.gid) }),
                in: galleryHeroNamespace,
                clipShape: .rect(cornerRadius: 15, style: .continuous)
            )
    }

    @ViewBuilder
    private func tileContentView(for tileButton: some View) -> some View {
        #if os(macOS)
        if macClickStyle == .select {
            // Finder-style clicks: single click selects immediately without waiting for a second click;
            // double-click anywhere on the tile (including the cover) opens the gallery.
            tileButton
                .simultaneousGesture(
                    TapGesture(count: 2)
                        .onEnded {
                            navigateAction?(gallery)
                        }
                )
        } else {
            tileButton
                .modifier(GalleryReadInteraction(
                    detailAction: {
                        handleMacActivation { navigateAction?(gallery) }
                    },
                    readAction: isSelecting ? nil : readAction.map { action in
                        {
                            handleMacActivation { action(gallery) }
                        }
                    },
                    includesAccessibilityAction: false
                ))
        }
        #else
        // While selecting, the tile is a plain button: a tap anywhere, the cover included, chooses it.
        tileButton
            .modifier(GalleryReadInteraction(
                detailAction: { navigateAction?(gallery) },
                readAction: isSelecting ? nil : readAction.map { action in
                    { action(gallery) }
                },
                includesAccessibilityAction: false
            ))
        #endif
    }

    private func applyChrome(to content: some View) -> some View {
        content.modifier(TileChromeModifier(
            gallery: gallery,
            effectiveGallery: effectiveGallery,
            isSelecting: isSelecting,
            hasContextMenu: hasContextMenu,
            usesMacBatchContextMenu: usesMacBatchContextMenu,
            readAction: readAction,
            selectAction: selectAction,
            favoriteActions: favoriteActions,
            galleryFocus: galleryFocus,
            cellSize: cellSize,
            tileContent: { tileContent(includesReaderHero: false) },
            isSelected: {
                #if os(macOS)
                isSelected
                #else
                false
                #endif
            }(),
            batchTargets: {
                #if os(macOS)
                batchTargets
                #else
                []
                #endif
            }()
        ))
    }
}

private struct TileChromeModifier<TileContent: View>: ViewModifier {
    let gallery: Gallery
    let effectiveGallery: Gallery
    let isSelecting: Bool
    let hasContextMenu: Bool
    let usesMacBatchContextMenu: Bool
    let readAction: ((Gallery) -> Void)?
    let selectAction: (() -> Void)?
    let favoriteActions: GalleryListFavoriteActions?
    let galleryFocus: AccessibilityFocusState<String?>.Binding
    let cellSize: CGSize?
    @ViewBuilder let tileContent: () -> TileContent
    let isSelected: Bool
    let batchTargets: [Gallery]

    func body(content: Content) -> some View {
        content
            .interactiveHover(.lift, in: .rect(cornerRadius: 15))
            .accessibilityIdentifier(AccessibilityIdentifiers.galleryListItem(id: gallery.id))
            .accessibilityFocused(galleryFocus, equals: gallery.id)
            .modifier(OptionalPreviewContextMenuModifier(
                isEnabled: hasContextMenu,
                menuItems: {
                    #if os(macOS)
                    if usesMacBatchContextMenu {
                        GalleryGridBatchContextMenu(
                            targets: batchTargets,
                            favoriteActions: favoriteActions
                        )
                    } else {
                        GalleryRowContextMenuContent(
                            gallery: gallery,
                            readAction: readAction,
                            favoriteActions: favoriteActions
                        )
                    }
                    #else
                    GalleryRowContextMenuContent(
                        gallery: gallery,
                        readAction: readAction,
                        selectAction: selectAction,
                        favoriteActions: favoriteActions
                    )
                    #endif
                },
                preview: {
                    GalleryLiftedCard(cellSize: cellSize) {
                        tileContent()
                    }
                }
            ))
            .accessibilityActions {
                if !isSelecting {
                    if let favoriteActions {
                        GalleryFavoritesAccessibilityActions(
                            isSignedIn: favoriteActions.isSignedIn,
                            isFavorite: effectiveGallery.isFavorite,
                            onAdd: { favoriteActions.onOpenCategoryPicker(effectiveGallery) },
                            onChangeCategory: { favoriteActions.onOpenCategoryPicker(effectiveGallery) },
                            onRemove: { favoriteActions.onRemove(effectiveGallery) }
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
            #if os(macOS)
            .padding(8)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            #endif
    }
}

/// A row's or tile's context menu.
///
/// The menu reads the live favorite marks itself, the source the row's heart reads, instead of taking a gallery with
/// the marks already applied. `Gallery` compares by `gid` alone, so a copy whose favorite changed compared equal to
/// the one before, SwiftUI kept the menu it had built, and the menu went on offering Add to Favorites beside a
/// filled heart after a refresh or a change made elsewhere, until the app was relaunched.
struct GalleryRowContextMenuContent: View {
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]

    let gallery: Gallery
    let readAction: ((Gallery) -> Void)?
    /// Enters select mode with this gallery; only iPhone and iPad have one.
    var selectAction: (() -> Void)?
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
        if let selectAction {
            Section {
                Button(action: selectAction) {
                    Label(.RLocalizable.myTagsSelect, systemSymbol: .checkmarkCircle)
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
        #if os(macOS)
        if let galleryURL = gallery.galleryURL {
            Section {
                Button {
                    MacGridSelectionPlatform.copyLinksToPasteboard([galleryURL])
                } label: {
                    Label(.RLocalizable.menuCopyLink, systemSymbol: .documentOnDocument)
                }
            }
        }
        #endif
    }
}

struct OptionalContextMenuModifier<MenuContent: View>: ViewModifier {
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

struct OptionalPreviewContextMenuModifier<MenuContent: View, Preview: View>: ViewModifier {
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
