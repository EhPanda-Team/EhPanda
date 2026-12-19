import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import GalleryFeature
import Sharing
import SwiftUI
import Testing
import UIKit

/// VoiceOver labels, values, traits, custom rotor actions, and category picker sheet semantics for Gallery Detail
/// favorites controls (Phase 24 UI-SPEC).
@MainActor
@Suite(.accessibilityRuntime)
struct HeaderSectionFavoriteAccessibilityTests {
    private struct HeaderHost: View {
        @AccessibilityFocusState var readFocus: Bool

        let gallery: Gallery
        let galleryDetail: GalleryDetail
        let openFavoriteCategoryPickerAction: () -> Void

        var body: some View {
            HeaderSection(
                gallery: gallery,
                galleryDetail: galleryDetail,
                downloadBadge: nil,
                downloadNeedsRepair: false,
                downloadFolders: [],
                isPreparingDownload: false,
                canDownload: true,
                displayJapaneseTitle: false,
                showFullTitle: false,
                showFullTitleAction: {},
                downloadAction: {},
                downloadToFolderAction: { _ in },
                manageFoldersAction: {},
                createDefaultFolderAction: {},
                favorAction: { _ in },
                unfavorAction: {},
                readingProgress: 0,
                isReaderOnScreen: false,
                navigateReadingAction: {},
                readButtonFocus: $readFocus,
                navigateUploaderAction: {},
                copyTextAction: { _ in },
                openFavoriteCategoryPickerAction: openFavoriteCategoryPickerAction
            )
        }
    }

    private func makeHeaderData(
        isFavorited: Bool,
        favoriteTagIndex: Int?,
        favoriteTagName: String?
    ) -> (gallery: Gallery, detail: GalleryDetail) {
        var gallery = Gallery.preview
        gallery.favoriteTagIndex = favoriteTagIndex
        gallery.favoriteTagName = favoriteTagName
        var detail = GalleryDetail.preview
        detail.isFavorited = isFavorited
        detail.favoriteTagIndex = favoriteTagIndex
        detail.favoriteTagName = favoriteTagName
        return (gallery, detail)
    }

    private func withIsolatedUser<Result>(
        _ user: User,
        isLoggedIn: Bool,
        marks: [String: FavoriteMark] = [:],
        _ body: () throws -> Result
    ) throws -> Result {
        let suiteName = "HeaderSectionFavoriteAccessibilityTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        return try withDependencies {
            $0.defaultAppStorage = defaults
            $0.defaultInMemoryStorage = InMemoryStorage()
            $0.cookieClient = isLoggedIn ? .previewLoggedIn : .noop
        } operation: {
            @Shared(.user) var sharedUser
            $sharedUser.withLock({ $0 = user })
            @Shared(.favoriteMarks) var sharedMarks
            $sharedMarks.withLock({ $0 = marks })
            return try body()
        }
    }

    /// FAV-08: the heart follows the live favorite mark while the page is on screen, over the page's own reading of
    /// the site. Removing the gallery from a Detail Search row and going back to its page showed the heart still
    /// filled; adding it elsewhere must fill it in the slot's name.
    @Test
    func heartFollowsTheLiveFavoriteMarkWhileThePageIsShown() throws {
        let user = User(favoriteCategories: [2: "Artbooks", 4: "Read Later"])
        let (gallery, detail) = makeHeaderData(isFavorited: true, favoriteTagIndex: 2, favoriteTagName: "Artbooks")
        try withIsolatedUser(user, isLoggedIn: true) {
            @Shared(.favoriteMarks) var marks
            let view = HeaderHost(gallery: gallery, galleryDetail: detail, openFavoriteCategoryPickerAction: {})
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements, root in
                #expect(elements.contains(where: { $0.accessibilityLabel == "Remove from Favorites" }))
                #expect(!elements.contains(where: { $0.accessibilityLabel == "Add to Favorites" }))

                $marks.withLock({ $0[gallery.gid] = .notFavorited })
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
                let removed = AccessibilityElements.elements(under: root)
                #expect(removed.contains(where: { $0.accessibilityLabel == "Add to Favorites" }))
                #expect(!removed.contains(where: { $0.accessibilityLabel == "Remove from Favorites" }))

                $marks.withLock({ $0[gallery.gid] = .favorited(4) })
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
                let readded = AccessibilityElements.elements(under: root)
                let heart = try #require(readded.first(where: { $0.accessibilityLabel == "Remove from Favorites" }))
                #expect(heart.accessibilityValue == "Read Later")
                #expect(!readded.contains(where: { $0.accessibilityLabel == "Add to Favorites" }))
            }
        }
    }

    /// A page opened on a gallery the session already knows was removed shows it unfavorited even before its own
    /// reading of the site agrees.
    @Test
    func aNotFavoritedMarkOutranksAFavoritedDetailPage() throws {
        let (gallery, detail) = makeHeaderData(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Favorites 1")
        try withIsolatedUser(User(), isLoggedIn: true, marks: [gallery.gid: .notFavorited]) {
            let view = HeaderHost(gallery: gallery, galleryDetail: detail, openFavoriteCategoryPickerAction: {})
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                #expect(elements.contains(where: { $0.accessibilityLabel == "Add to Favorites" }))
                #expect(!elements.contains(where: { $0.accessibilityLabel == "Remove from Favorites" }))
            }
        }
    }

    @Test
    func unfavoritedSignedInHeartAnnouncesAddWithoutSelectedTraitOrChangeAction() throws {
        let (gallery, detail) = makeHeaderData(isFavorited: false, favoriteTagIndex: nil, favoriteTagName: nil)
        try withIsolatedUser(User(), isLoggedIn: true) {
            let view = HeaderHost(gallery: gallery, galleryDetail: detail, openFavoriteCategoryPickerAction: {})
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                let heart = try #require(
                    elements.first(where: { $0.accessibilityLabel == "Add to Favorites" })
                )
                #expect(!heart.accessibilityTraits.contains(.selected))
                let customActionNames = heart.accessibilityCustomActions?.map(\.name) ?? []
                #expect(!customActionNames.contains("Change Favorite Category"))
            }
        }
    }

    @Test
    func favoritedSignedInHeartWithKnownSlotAnnouncesCategoryNameSelectedTraitAndChangeAction() throws {
        let customUser = User(favoriteCategories: [2: "Artbooks"])
        let (gallery, detail) = makeHeaderData(isFavorited: true, favoriteTagIndex: 2, favoriteTagName: "Artbooks")
        var didOpenPicker = false
        try withIsolatedUser(customUser, isLoggedIn: true) {
            let view = HeaderHost(
                gallery: gallery,
                galleryDetail: detail,
                openFavoriteCategoryPickerAction: { didOpenPicker = true }
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                let heart = try #require(
                    elements.first(where: { $0.accessibilityLabel == "Remove from Favorites" })
                )
                #expect(heart.accessibilityTraits.contains(.selected))
                #expect(heart.accessibilityValue == "Artbooks")
                let changeAction = try #require(
                    heart.accessibilityCustomActions?.first(where: { $0.name == "Change Favorite Category" })
                )
                #expect(Self.activate(changeAction))
            }
        }
        #expect(didOpenPicker)

        let defaultUser = User()
        let (defaultGallery, defaultDetail) = makeHeaderData(
            isFavorited: true,
            favoriteTagIndex: 5,
            favoriteTagName: nil
        )
        try withIsolatedUser(defaultUser, isLoggedIn: true) {
            let view = HeaderHost(
                gallery: defaultGallery,
                galleryDetail: defaultDetail,
                openFavoriteCategoryPickerAction: {}
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                let heart = try #require(
                    elements.first(where: { $0.accessibilityLabel == "Remove from Favorites" })
                )
                #expect(heart.accessibilityTraits.contains(.selected))
                #expect(heart.accessibilityValue == "Favorites 5")
            }
        }
    }

    @Test
    func favoritedSignedInHeartWithUnknownSlotHasEmptyValueAndStillOffersChangeAction() throws {
        let (gallery, detail) = makeHeaderData(isFavorited: true, favoriteTagIndex: nil, favoriteTagName: nil)
        try withIsolatedUser(User(), isLoggedIn: true) {
            let view = HeaderHost(gallery: gallery, galleryDetail: detail, openFavoriteCategoryPickerAction: {})
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                let heart = try #require(
                    elements.first(where: { $0.accessibilityLabel == "Remove from Favorites" })
                )
                #expect(heart.accessibilityTraits.contains(.selected))
                #expect((heart.accessibilityValue ?? "").isEmpty)
                let customActionNames = heart.accessibilityCustomActions?.map(\.name) ?? []
                #expect(customActionNames.contains("Change Favorite Category"))
            }
        }
    }

    @Test
    func favoritedSignedOutHeartIsDisabledAndOmitsChangeAction() throws {
        let (gallery, detail) = makeHeaderData(isFavorited: true, favoriteTagIndex: 1, favoriteTagName: "Favorites 1")
        try withIsolatedUser(User(), isLoggedIn: false) {
            let view = HeaderHost(gallery: gallery, galleryDetail: detail, openFavoriteCategoryPickerAction: {})
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 402, height: 400)) { elements in
                let heart = try #require(
                    elements.first(where: { $0.accessibilityLabel == "Remove from Favorites" })
                )
                #expect(heart.accessibilityTraits.contains(.notEnabled))
                let customActionNames = heart.accessibilityCustomActions?.map(\.name) ?? []
                #expect(!customActionNames.contains("Change Favorite Category"))
            }
        }
    }

    @Test
    func categoryPickerSheetExposesAllTenRowsWithExpectedSelectedAndDisabledTraits() throws {
        let user = User(favoriteCategories: [1: "Read Later"])
        let expectedLabels = (0..<10).map({ slot in slot == 1 ? "Read Later" : "Favorites \(slot)" })

        func inspect(
            behavior: FavoriteCategoryPickerSheet.SelectionBehavior,
            expectedSelectedSlot: Int?,
            expectedDisabledSlot: Int?
        ) throws {
            let view = FavoriteCategoryPickerSheet(user: user, behavior: behavior, onSelect: { _ in })
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: CGSize(width: 390, height: 844)) { elements in
                for (slot, label) in expectedLabels.enumerated() {
                    let row = try #require(
                        elements.first(where: { $0.accessibilityLabel == label }),
                        "Missing category row \(label) for \(behavior)"
                    )
                    #expect(row.accessibilityTraits.contains(.selected) == (slot == expectedSelectedSlot))
                    #expect(row.accessibilityTraits.contains(.notEnabled) == (slot == expectedDisabledSlot))
                }
            }
        }

        try inspect(behavior: .add, expectedSelectedSlot: nil, expectedDisabledSlot: nil)
        try inspect(behavior: .changeDisablingCurrent(1), expectedSelectedSlot: 1, expectedDisabledSlot: 1)
        try inspect(behavior: .changeDisablingCurrent(nil), expectedSelectedSlot: nil, expectedDisabledSlot: nil)
        try inspect(behavior: .changeAllowingRemoval(1), expectedSelectedSlot: 1, expectedDisabledSlot: nil)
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
