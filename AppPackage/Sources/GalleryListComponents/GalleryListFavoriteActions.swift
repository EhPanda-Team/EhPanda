public import AppModels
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
    public let onAddBatch: @MainActor ([Gallery], Int) -> Void
    public let onChangeCategoryBatch: @MainActor ([Gallery], Int) -> Void
    public let onRemoveBatch: @MainActor ([Gallery]) -> Void

    public init(
        isSignedIn: Bool,
        user: User,
        onAdd: @escaping @MainActor (Gallery, Int) -> Void,
        onChangeCategory: @escaping @MainActor (Gallery, Int) -> Void,
        onRemove: @escaping @MainActor (Gallery) -> Void,
        onOpenCategoryPicker: @escaping @MainActor (Gallery) -> Void,
        onAddBatch: (@MainActor ([Gallery], Int) -> Void)? = nil,
        onChangeCategoryBatch: (@MainActor ([Gallery], Int) -> Void)? = nil,
        onRemoveBatch: (@MainActor ([Gallery]) -> Void)? = nil
    ) {
        self.isSignedIn = isSignedIn
        self.user = user
        self.onAdd = onAdd
        self.onChangeCategory = onChangeCategory
        self.onRemove = onRemove
        self.onOpenCategoryPicker = onOpenCategoryPicker
        self.onAddBatch = onAddBatch ?? { galleries, slot in
            for gallery in galleries {
                onAdd(gallery, slot)
            }
        }
        self.onChangeCategoryBatch = onChangeCategoryBatch ?? { galleries, slot in
            for gallery in galleries {
                onChangeCategory(gallery, slot)
            }
        }
        self.onRemoveBatch = onRemoveBatch ?? { galleries in
            for gallery in galleries {
                onRemove(gallery)
            }
        }
    }
}
