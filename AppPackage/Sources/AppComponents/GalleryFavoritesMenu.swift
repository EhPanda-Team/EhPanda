public import AppModels
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// An enabled menu item carrying a native leading system checkmark without optimistic toggle state.
public struct CheckedMenuAction: View {
    @State private var isOn = true

    private let title: String
    private let action: () -> Void

    public init(title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Toggle(title, isOn: $isOn)
            .onChange(of: isOn) { _, newValue in
                guard !newValue else { return }
                isOn = true
                action()
            }
    }
}

/// A checked, disabled menu item carrying a native leading system checkmark.
public struct DisabledCheckedMenuLabel: View {
    private let title: String

    public init(title: String) {
        self.title = title
    }

    public var body: some View {
        Toggle(title, isOn: .constant(true))
            .disabled(true)
    }
}

/// Renders the 10 plain-text favorite category menu items with the checkmark/enabled rules for a mode.
public struct GalleryFavoritesCategoryMenuItems: View {
    private let user: User
    private let behavior: FavoriteCategoryPickerSheet.SelectionBehavior
    private let onSelect: (Int) -> Void

    public init(
        user: User,
        behavior: FavoriteCategoryPickerSheet.SelectionBehavior,
        onSelect: @escaping (Int) -> Void
    ) {
        self.user = user
        self.behavior = behavior
        self.onSelect = onSelect
    }

    public var body: some View {
        ForEach(0..<10, id: \.self) { slot in
            let title = user.getFavoriteCategory(index: slot)
            if behavior.isSelected(slot: slot) {
                if behavior.isDisabled(slot: slot) {
                    DisabledCheckedMenuLabel(title: title)
                } else {
                    CheckedMenuAction(title: title) {
                        onSelect(slot)
                    }
                }
            } else {
                Button(title) {
                    onSelect(slot)
                }
            }
        }
    }
}

/// Shared context-menu Favorites section for gallery lists and downloads cells.
public struct GalleryFavoritesMenuSection: View {
    private let isSignedIn: Bool
    private let isFavorite: Bool
    private let currentSlot: Int?
    private let user: User
    private let onAdd: (Int) -> Void
    private let onChangeCategory: (Int) -> Void
    private let onRemove: () -> Void

    public init(
        isSignedIn: Bool,
        isFavorite: Bool,
        currentSlot: Int?,
        user: User,
        onAdd: @escaping (Int) -> Void,
        onChangeCategory: @escaping (Int) -> Void,
        onRemove: @escaping () -> Void
    ) {
        self.isSignedIn = isSignedIn
        self.isFavorite = isFavorite
        self.currentSlot = currentSlot
        self.user = user
        self.onAdd = onAdd
        self.onChangeCategory = onChangeCategory
        self.onRemove = onRemove
    }

    @ViewBuilder public var body: some View {
        if isSignedIn {
            Section {
                if isFavorite {
                    Menu {
                        GalleryFavoritesCategoryMenuItems(
                            user: user,
                            behavior: .changeDisablingCurrent(currentSlot),
                            onSelect: onChangeCategory
                        )
                    } label: {
                        Label(.RLocalizable.changeCategory, systemSymbol: .heartFill)
                    }
                    Button(role: .destructive, action: onRemove) {
                        Label(.RLocalizable.removeFromFavorites, systemSymbol: .heartSlash)
                    }
                } else {
                    Menu {
                        GalleryFavoritesCategoryMenuItems(
                            user: user,
                            behavior: .add,
                            onSelect: onAdd
                        )
                    } label: {
                        Label(.RLocalizable.addToFavorites, systemSymbol: .heart)
                    }
                }
            }
        }
    }
}

/// Shared VoiceOver Actions rotor items matching `GalleryFavoritesMenuSection`.
///
/// Declared in reverse rotor order because SwiftUI hands `.accessibilityActions` items to UIKit in reverse
/// declaration order, so VoiceOver reads `Change Category` before `Remove from Favorites`.
public struct GalleryFavoritesAccessibilityActions: View {
    private let isSignedIn: Bool
    private let isFavorite: Bool
    private let onAdd: () -> Void
    private let onChangeCategory: () -> Void
    private let onRemove: () -> Void

    public init(
        isSignedIn: Bool,
        isFavorite: Bool,
        onAdd: @escaping () -> Void,
        onChangeCategory: @escaping () -> Void,
        onRemove: @escaping () -> Void
    ) {
        self.isSignedIn = isSignedIn
        self.isFavorite = isFavorite
        self.onAdd = onAdd
        self.onChangeCategory = onChangeCategory
        self.onRemove = onRemove
    }

    @ViewBuilder public var body: some View {
        if isSignedIn {
            if isFavorite {
                Button(.RLocalizable.removeFromFavorites, role: .destructive, action: onRemove)
                Button(.RLocalizable.changeCategory, action: onChangeCategory)
            } else {
                Button(.RLocalizable.addToFavorites, action: onAdd)
            }
        }
    }
}
