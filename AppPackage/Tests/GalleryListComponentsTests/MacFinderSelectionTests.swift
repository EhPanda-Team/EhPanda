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
}
