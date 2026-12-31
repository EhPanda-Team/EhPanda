@testable import AppTools
import Foundation
@testable import GalleryListComponents
import Testing
import TestingSupport

/// What VoiceOver hears as a selection changes: each new count once, and nothing else.
@Suite(.isolatedAppStorage)
struct GallerySelectionAnnouncementTests {
    private static func selection(_ selectedIDs: Set<String>, isActive: Bool = true) -> GallerySelection {
        GallerySelection(isActive: isActive, selectedIDs: selectedIDs)
    }

    private static func spoken(_ current: GallerySelection, after previous: GallerySelection) -> String? {
        current.announcement(after: previous).map({ String(localized: $0) })
    }

    @Test
    func aNewCountIsSpokenOnce() {
        let none = Self.selection([])
        let one = Self.selection(["1"])
        let all = Self.selection(["1", "2", "3"])

        #expect(Self.spoken(one, after: none) == String(localized: one.title))
        // Select All is one change, so it is spoken once, with the final count.
        #expect(Self.spoken(all, after: one) == String(localized: all.title))
        // The last gallery dropped: the empty title.
        #expect(Self.spoken(none, after: all) == String(localized: none.title))
    }

    @Test
    func nothingIsSpokenWithoutANewCount() {
        let inactive = Self.selection([], isActive: false)

        // Select mode starts with nothing chosen, and ends.
        #expect(Self.spoken(Self.selection([]), after: inactive) == nil)
        #expect(Self.spoken(inactive, after: Self.selection(["1"])) == nil)
        // Another gallery for one already chosen leaves the count.
        #expect(Self.spoken(Self.selection(["2"]), after: Self.selection(["1"])) == nil)
    }

    @Test
    func startingOnAGallerySpeaksItsCount() {
        let chosen = Self.selection(["1"])

        #expect(Self.spoken(chosen, after: Self.selection([], isActive: false)) == String(localized: chosen.title))
    }
}
