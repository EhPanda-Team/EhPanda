import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import GalleryListComponents
import Sharing
import SwiftUI
import Testing
import UIKit

/// VoiceOver custom action names, ordering, signed-out omission, selection-mode gating, and live
/// `@Shared(.favoriteMarks)` heart rendering for `GalleryList` rows and grid tiles (Phase 24).
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryListFavoritesAccessibilityTests {
    private static let hostSize = CGSize(width: 402, height: 600)

    private func makeGallery(
        gid: String = "4001",
        favoriteTagIndex: Int? = nil,
        favoriteTagName: String? = nil
    ) -> Gallery {
        Gallery(
            gid: gid,
            token: "tok-\(gid)",
            title: "Sample Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 24,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil,
            favoriteTagIndex: favoriteTagIndex,
            favoriteTagName: favoriteTagName
        )
    }

    private func withIsolatedStorage<Result>(
        marks: [String: FavoriteMark] = [:],
        user: User = User(favoriteCategories: [2: "Artbooks"]),
        _ body: () throws -> Result
    ) throws -> Result {
        let suiteName = "GalleryListFavoritesAccessibilityTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let memory = InMemoryStorage()
        return try withDependencies {
            $0.defaultAppStorage = defaults
            $0.defaultInMemoryStorage = memory
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            @Shared(.favoriteMarks) var sharedMarks
            $sharedMarks.withLock({ $0 = marks })
            return try body()
        }
    }

    private func itemElement(
        in elements: [NSObject],
        galleryID: String
    ) throws -> NSObject {
        let identifier = AccessibilityIdentifiers.galleryListItem(id: galleryID)
        return try #require(
            elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier }),
            "Missing list item with identifier \(identifier)"
        )
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func signedOutOmitsFavoritesActionsWithAndWithoutReadAction(displayMode: GalleryListDisplayMode) throws {
        let gallery = makeGallery(gid: "4001", favoriteTagIndex: 1, favoriteTagName: "Read Later")
        let signedOutActions = GalleryListFavoriteActions(
            isSignedIn: false,
            user: User(),
            onAdd: { _, _ in },
            onChangeCategory: { _, _ in },
            onRemove: { _ in },
            onOpenCategoryPicker: { _ in }
        )

        try withIsolatedStorage {
            let withRead = GalleryList(
                displayMode: displayMode,
                galleries: [gallery],
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                readAction: { _ in },
                favoriteActions: signedOutActions
            )
            .environment(\.locale, Locale(identifier: "en_US"))

            try AccessibilityElements.read(of: withRead, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, galleryID: gallery.id)
                let names = item.accessibilityCustomActions?.map(\.name) ?? []
                #expect(names == ["Read"])
            }

            let withoutRead = GalleryList(
                displayMode: displayMode,
                galleries: [gallery],
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                readAction: nil,
                favoriteActions: signedOutActions
            )
            .environment(\.locale, Locale(identifier: "en_US"))

            try AccessibilityElements.read(of: withoutRead, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, galleryID: gallery.id)
                let names = item.accessibilityCustomActions?.map(\.name) ?? []
                #expect(names.isEmpty)
            }
        }
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func signedInNonFavoriteListsReadAndAddToFavoritesAndTriggersPicker(
        displayMode: GalleryListDisplayMode
    ) throws {
        let gallery = makeGallery(gid: "4002")
        var openedPickerFor: [String] = []
        let actions = GalleryListFavoriteActions(
            isSignedIn: true,
            user: User(),
            onAdd: { _, _ in },
            onChangeCategory: { _, _ in },
            onRemove: { _ in },
            onOpenCategoryPicker: { openedPickerFor.append($0.gid) }
        )

        try withIsolatedStorage {
            let view = GalleryList(
                displayMode: displayMode,
                galleries: [gallery],
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                readAction: { _ in },
                favoriteActions: actions
            )
            .environment(\.locale, Locale(identifier: "en_US"))

            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, galleryID: gallery.id)
                let customActions = item.accessibilityCustomActions ?? []
                #expect(customActions.map(\.name) == ["Read", "Add to Favorites"])
                let addAction = try #require(customActions.first(where: { $0.name == "Add to Favorites" }))
                #expect(Self.activate(addAction))
            }
        }
        #expect(openedPickerFor == ["4002"])
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func signedInFavoriteListsReadChangeCategoryAndRemoveAndFiresCallbacks(
        displayMode: GalleryListDisplayMode
    ) throws {
        let gallery = makeGallery(gid: "4003", favoriteTagIndex: 2, favoriteTagName: "Artbooks")
        var openedPickerFor: [String] = []
        var removedGIDs: [String] = []
        let actions = GalleryListFavoriteActions(
            isSignedIn: true,
            user: User(favoriteCategories: [2: "Artbooks"]),
            onAdd: { _, _ in },
            onChangeCategory: { _, _ in },
            onRemove: { removedGIDs.append($0.gid) },
            onOpenCategoryPicker: { openedPickerFor.append($0.gid) }
        )

        try withIsolatedStorage {
            let view = GalleryList(
                displayMode: displayMode,
                galleries: [gallery],
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                readAction: { _ in },
                favoriteActions: actions
            )
            .environment(\.locale, Locale(identifier: "en_US"))

            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, galleryID: gallery.id)
                let customActions = item.accessibilityCustomActions ?? []
                #expect(customActions.map(\.name) == ["Read", "Change Category", "Remove from Favorites"])
                let changeAction = try #require(customActions.first(where: { $0.name == "Change Category" }))
                let removeAction = try #require(customActions.first(where: { $0.name == "Remove from Favorites" }))
                #expect(Self.activate(changeAction))
                #expect(Self.activate(removeAction))
            }
        }
        #expect(openedPickerFor == ["4003"])
        #expect(removedGIDs == ["4003"])
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func selectionActiveOmitsAllRowAndGridCustomActions(displayMode: GalleryListDisplayMode) throws {
        let gallery = makeGallery(gid: "4004", favoriteTagIndex: 1, favoriteTagName: "Read Later")
        let actions = GalleryListFavoriteActions(
            isSignedIn: true,
            user: User(),
            onAdd: { _, _ in },
            onChangeCategory: { _, _ in },
            onRemove: { _ in },
            onOpenCategoryPicker: { _ in }
        )

        try withIsolatedStorage {
            let view = GalleryList(
                displayMode: displayMode,
                galleries: [gallery],
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                readAction: { _ in },
                favoriteActions: actions,
                isSelectionActive: true
            )
            .environment(\.locale, Locale(identifier: "en_US"))

            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, galleryID: gallery.id)
                let names = item.accessibilityCustomActions?.map(\.name) ?? []
                #expect(names.isEmpty)
            }
        }
    }

    @Test
    func liveFavoriteMarksDriveHeartIndicatorOnDetailAndThumbnailCells() throws {
        // Static `favoriteTagIndex == nil` matches History and Downloads galleries.
        let unflaggedGallery = makeGallery(gid: "4005", favoriteTagIndex: nil, favoriteTagName: nil)

        try withIsolatedStorage(marks: ["4005": .favorited(2)]) {
            let detailCell = GalleryDetailCell(gallery: unflaggedGallery)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: detailCell, size: CGSize(width: 390, height: 220)) { elements in
                #expect(elements.contains(where: { $0.accessibilityLabel == "Favorited" }))
            }

            let thumbnailCell = GalleryThumbnailCell(gallery: unflaggedGallery)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: thumbnailCell, size: CGSize(width: 190, height: 340)) { elements in
                #expect(elements.contains(where: { $0.accessibilityLabel == "Favorited" }))
            }
        }

        // `.notFavorited` mark hides heart even when gallery snapshot carried a favorite index.
        let flaggedGallery = makeGallery(gid: "4006", favoriteTagIndex: 2, favoriteTagName: "Artbooks")

        try withIsolatedStorage(marks: ["4006": .notFavorited]) {
            let detailCell = GalleryDetailCell(gallery: flaggedGallery)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: detailCell, size: CGSize(width: 390, height: 220)) { elements in
                #expect(!elements.contains(where: { $0.accessibilityLabel == "Favorited" }))
            }

            let thumbnailCell = GalleryThumbnailCell(gallery: flaggedGallery)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: thumbnailCell, size: CGSize(width: 190, height: 340)) { elements in
                #expect(!elements.contains(where: { $0.accessibilityLabel == "Favorited" }))
            }
        }
    }

    private static func activate(_ action: UIAccessibilityCustomAction) -> Bool {
        if let handler = action.actionHandler {
            return handler(action)
        }
        guard let target = action.target as? NSObject else { return false }
        if NSStringFromSelector(action.selector).hasSuffix(":") {
            _ = target.perform(action.selector, with: action)
        } else {
            _ = target.perform(action.selector)
        }
        return true
    }
}
