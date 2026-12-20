import CustomDump
import GalleryListComponents
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryListRefilterTests {
    @Test
    func aTailAppendOrAnUnchangedListNeedsNoReanchor() {
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("b", previousIDs: ["a", "b"], currentIDs: ["a", "b", "c", "d"]), nil
        )
        expectNoDifference(GalleryScrollAnchor.reanchoring("b", previousIDs: ["a", "b"], currentIDs: ["a", "b"]), nil)
        expectNoDifference(GalleryScrollAnchor.reanchoring(nil, previousIDs: ["a", "b"], currentIDs: ["b"]), nil)
    }

    @Test
    func aChangeAboveASurvivingAnchorKeepsTheAnchor() {
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("c", previousIDs: ["a", "b", "c", "d"], currentIDs: ["a", "c", "d"]), "c"
        )
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("c", previousIDs: ["a", "c", "d"], currentIDs: ["a", "b", "c", "d"]), "c"
        )
    }

    @Test
    func aChangeBelowTheRowsAboveTheAnchorLeavesTheListWhereItIs() {
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("b", previousIDs: ["a", "b", "c", "d"], currentIDs: ["a", "b", "d"]), nil
        )
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("b", previousIDs: ["a", "b", "c"], currentIDs: ["a", "c"]), nil
        )
    }

    @Test
    func aHiddenAnchorWithChangesAboveItMovesToItsNearestSurvivingNeighbour() {
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("c", previousIDs: ["a", "b", "c", "d"], currentIDs: ["a", "d"]), "d"
        )
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("c", previousIDs: ["a", "b", "c", "d"], currentIDs: ["b"]), "b"
        )
        expectNoDifference(
            GalleryScrollAnchor.reanchoring("c", previousIDs: ["a", "b", "c", "d"], currentIDs: []), nil
        )
    }

    @Test
    func aFocusedGalleryThatStaysKeepsTheFocus() {
        expectNoDifference(
            GalleryScrollAnchor.focusReplacement(for: "b", previousIDs: ["a", "b", "c"], currentIDs: ["b", "c"]), "b"
        )
    }

    @Test
    func aHiddenFocusedGalleryMovesTheFocusToTheNextThenThePreviousGallery() {
        expectNoDifference(
            GalleryScrollAnchor.focusReplacement(
                for: "b", previousIDs: ["a", "b", "c", "d"], currentIDs: ["a", "d"]
            ),
            "d"
        )
        expectNoDifference(
            GalleryScrollAnchor.focusReplacement(for: "c", previousIDs: ["a", "b", "c"], currentIDs: ["a"]), "a"
        )
    }

    @Test
    func aFocusedGalleryHiddenWithEveryOtherLeavesNoGalleryToFocus() {
        expectNoDifference(
            GalleryScrollAnchor.focusReplacement(for: "a", previousIDs: ["a", "b"], currentIDs: []), nil
        )
    }
}
