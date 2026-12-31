import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
public import GalleryListComponents
public import SwiftUI
import SystemNotification

extension View {
    /// Presents favorites mutation error toasts, diagnostic `ErrorInfoView` sheets, and the
    /// VoiceOver `FavoriteCategoryPickerSheet` driven by `GalleryFavoritesReducer`.
    public func galleryFavorites(
        _ store: StoreOf<GalleryFavoritesReducer>,
        onCategoryPickerDismiss: ((String) -> Void)? = nil
    ) -> some View {
        modifier(
            GalleryFavoritesPresentation(
                store: store,
                onCategoryPickerDismiss: onCategoryPickerDismiss
            )
        )
    }
}

private struct GalleryFavoritesPresentation: ViewModifier {
    #if os(macOS)
    @Environment(\.presentMacErrorInfo) private var presentMacErrorInfo
    #endif
    @Bindable var store: StoreOf<GalleryFavoritesReducer>
    let onCategoryPickerDismiss: ((String) -> Void)?
    @State private var activePickerGID: String?

    private var presentedPickerGID: String? {
        // A selection's picker was opened from the bar, so the system returns the focus there by itself.
        if case .categoryPicker(let request) = store.destination, !request.isForSelection {
            return request.id
        }
        return nil
    }

    func body(content: Content) -> some View {
        content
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
            #if os(macOS)
            .confirmationDialog($store.scope(\.$removeConfirmation, action: \.removeConfirmation))
            #else
            .sheet(item: $store.destination.errorInfo) { errorInfo in
                ErrorInfoView(errorInfo: errorInfo.wrappedValue)
                    .privacyMask()
            }
            #endif
            .sheet(
                item: $store.destination.categoryPicker,
                onDismiss: {
                    if let gid = activePickerGID {
                        onCategoryPickerDismiss?(gid)
                    }
                    activePickerGID = nil
                }
            ) { request in
                FavoriteCategoryPickerSheet(
                    user: store.user,
                    behavior: request.wrappedValue.behavior
                ) { slot in
                    let picker = request.wrappedValue
                    if picker.isForSelection {
                        store.send(.selectionCategoryPicked(gids: picker.galleries.map(\.gid), slot: slot))
                    } else if let gallery = picker.galleries.first {
                        store.send(.categoryPickerSelected(gallery, slot: slot))
                    }
                }
                .privacyMask()
            }
            .onChange(of: presentedPickerGID, initial: true) { _, newID in
                if let newID {
                    activePickerGID = newID
                }
            }
    }
}

extension GalleryListFavoriteActions {
    @MainActor
    public static func from(
        _ store: StoreOf<GalleryFavoritesReducer>,
        isSignedIn: Bool
    ) -> Self {
        Self(
            isSignedIn: isSignedIn,
            user: store.user,
            onAdd: { store.send(.add($0, slot: $1)) },
            onChangeCategory: { store.send(.move(gids: [$0.gid], slot: $1)) },
            onRemove: { store.send(.remove(gids: [$0.gid])) },
            onOpenCategoryPicker: { store.send(.openCategoryPicker($0)) },
            onAddBatch: { store.send(.addBatch($0, slot: $1)) },
            onChangeCategoryBatch: { store.send(.move(gids: $0.map(\.gid), slot: $1)) },
            onRemoveBatch: { galleries in
                if galleries.count > 1 {
                    store.send(.openRemoveConfirmation(gids: galleries.map(\.gid)))
                } else {
                    store.send(.remove(gids: galleries.map(\.gid)))
                }
            }
        )
    }
}
