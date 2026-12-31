import AppModels
@testable import AppTools
import Foundation
@testable import GalleryListComponents
import Resources
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct MacFinderSelectionTests {
    @Test
    func selectClickStyleSelectsWithoutOpeningWhileOpenStyleOpensOnPlainClick() {
        #expect(MacGalleryClickStyle.select.clickOutcome(modifier: .none) == .select(.none))
        #expect(MacGalleryClickStyle.select.clickOutcome(modifier: .toggle) == .select(.toggle))
        #expect(MacGalleryClickStyle.select.clickOutcome(modifier: .range) == .select(.range))

        #expect(MacGalleryClickStyle.open.clickOutcome(modifier: .none) == .openAndClearSelection)
        #expect(MacGalleryClickStyle.open.clickOutcome(modifier: .toggle) == .select(.toggle))
        #expect(MacGalleryClickStyle.open.clickOutcome(modifier: .range) == .select(.range))
    }

    @Test
    func galleryListSelectionDefaultsToOpenClickStyleForOtherPages() {
        let selection = GalleryListSelection(
            isActive: false,
            selectedIDs: [],
            toggle: { _ in },
            start: { _ in }
        )
        #expect(selection.macClickStyle == .open)
    }

    @Test
    func macSelectionAnnouncementsSpeakEachCountChangeAndMarqueeEndOnce() {
        let empty = GallerySelection()
        let one = GallerySelection(selectedIDs: ["1"], anchorID: "1")
        let four = GallerySelection(selectedIDs: ["1", "2", "3", "4"], anchorID: "4")

        #expect(
            one.announcement(after: empty).map({ String(localized: $0) })
                == String(localized: .RLocalizable.selectionCount(count: 1))
        )
        #expect(
            four.announcement(after: one).map({ String(localized: $0) })
                == String(localized: .RLocalizable.selectionCount(count: 4))
        )
        // Clearing to zero on macOS announces 0 Selected; leaving iOS select mode still announces nothing.
        #expect(
            empty.announcement(after: four).map({ String(localized: $0) })
                == String(localized: .RLocalizable.selectionCount(count: 0))
        )
        #expect(empty.announcement(after: GallerySelection(isActive: true, selectedIDs: ["1"])) == nil)
        // Ending a marquee drag uses the count from before the drag started.
        #expect(
            four.announcement(afterCount: 1, wasActive: false).map({ String(localized: $0) })
                == String(localized: .RLocalizable.selectionCount(count: 4))
        )
        #expect(one.announcement(afterCount: 1, wasActive: false) == nil)
    }

    @Test
    func batchMenuContentMatchesDrawnOrderForOneCategorySeveralCategoriesAndNonFavorites() {
        func gallery(gid: String, slot: Int?) -> Gallery {
            Gallery(
                gid: gid,
                token: "tok-\(gid)",
                title: "Gallery \(gid)",
                rating: 4.5,
                tags: [],
                category: .doujinshi,
                pageCount: 12,
                postedDate: Date(timeIntervalSince1970: 0),
                coverURL: nil,
                galleryURL: URL(string: "https://e-hentai.org/g/\(gid)/tok-\(gid)/"),
                favoriteTagIndex: slot,
                favoriteTagName: slot.map({ "Favorites \($0)" })
            )
        }

        // Inside one category: Copy Link, Open in Browser | Change Category (slot 2 disabled), Remove from Favorites.
        let oneCategory = GalleryGridBatchMenuLayout(
            targets: [gallery(gid: "1", slot: 2), gallery(gid: "2", slot: 2)],
            favoriteMarks: [:],
            isSignedIn: true,
            user: User()
        )
        #expect(oneCategory.sections == [
            [.copyLink, .openInBrowser],
            [.changeCategory(disabledSlot: 2), .removeFromFavorites]
        ])

        // Across several categories: no category disabled.
        let mixedCategories = GalleryGridBatchMenuLayout(
            targets: [gallery(gid: "1", slot: 2), gallery(gid: "2", slot: 5)],
            favoriteMarks: [:],
            isSignedIn: true,
            user: User()
        )
        #expect(mixedCategories.sections == [
            [.copyLink, .openInBrowser],
            [.changeCategory(disabledSlot: nil), .removeFromFavorites]
        ])

        // Mixed favorited and unfavorited: Add to Favorites stands above Change Category (G-10).
        let mixedFavorites = GalleryGridBatchMenuLayout(
            targets: [gallery(gid: "1", slot: 2), gallery(gid: "2", slot: nil)],
            favoriteMarks: [:],
            isSignedIn: true,
            user: User()
        )
        #expect(mixedFavorites.sections == [
            [.copyLink, .openInBrowser],
            [.addToFavorites, .changeCategory(disabledSlot: 2), .removeFromFavorites]
        ])

        // Unfavorited only: Add to Favorites alone in the favorites section.
        let noneFavorited = GalleryGridBatchMenuLayout(
            targets: [gallery(gid: "1", slot: nil), gallery(gid: "2", slot: nil)],
            favoriteMarks: [:],
            isSignedIn: true,
            user: User()
        )
        #expect(noneFavorited.sections == [
            [.copyLink, .openInBrowser],
            [.addToFavorites]
        ])

        // Signed out: only link actions.
        let signedOut = GalleryGridBatchMenuLayout(
            targets: [gallery(gid: "1", slot: 2), gallery(gid: "2", slot: 2)],
            favoriteMarks: [:],
            isSignedIn: false,
            user: User()
        )
        #expect(signedOut.sections == [[.copyLink, .openInBrowser]])
    }
}
