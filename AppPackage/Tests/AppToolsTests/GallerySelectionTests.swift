import AppTools
import Testing

@Suite
struct GallerySelectionTests {
    private let visibleIDs = ["1", "2", "3"]

    @Test
    func beginTurnsSelectModeOnAndEndForgetsEverything() {
        var selection = GallerySelection()
        #expect(!selection.isActive)

        selection.begin()
        selection.toggle(id: "2", visibleIDs: visibleIDs)
        #expect(selection == GallerySelection(isActive: true, selectedIDs: ["2"], anchorID: "2"))

        selection.end()
        #expect(selection == GallerySelection())
    }

    @Test
    func toggleChoosesAndDropsOnlyListedGalleries() {
        var selection = GallerySelection(isActive: true)

        selection.toggle(id: "1", visibleIDs: visibleIDs)
        selection.toggle(id: "3", visibleIDs: visibleIDs)
        #expect(selection.selectedIDs == ["1", "3"])

        selection.toggle(id: "1", visibleIDs: visibleIDs)
        #expect(selection.selectedIDs == ["3"])

        selection.toggle(id: "9", visibleIDs: visibleIDs)
        #expect(selection.selectedIDs == ["3"])
    }

    @Test
    func selectAllAndDeselectAllWorkOnTheGivenList() {
        var selection = GallerySelection(isActive: true, selectedIDs: ["9"], anchorID: "9")

        selection.selectAll(visibleIDs: visibleIDs)
        #expect(selection.selectedIDs == ["1", "2", "3"])
        #expect(selection.anchorID == "1")

        selection.toggle(id: "9", visibleIDs: ["9"])
        selection.deselectAll(visibleIDs: visibleIDs)
        #expect(selection.selectedIDs == ["9"])
        #expect(selection.anchorID == "9")
        #expect(selection.isActive)
    }

    @Test
    func toggleAllSelectsTheRestBeforeItDeselects() {
        var selection = GallerySelection(isActive: true, selectedIDs: ["2"], anchorID: "2")

        selection.toggleAll(visibleIDs: visibleIDs)
        #expect(selection.selectedIDs == ["1", "2", "3"])
        #expect(selection.anchorID == "2")

        selection.toggleAll(visibleIDs: visibleIDs)
        #expect(selection.selectedIDs.isEmpty)
        #expect(selection.anchorID == nil)
    }

    @Test
    func pruneDropsGalleriesThatAreNoLongerLoaded() {
        var selection = GallerySelection(isActive: true, selectedIDs: ["1", "3"], anchorID: "3")

        selection.prune(loadedIDs: ["1", "2"])

        #expect(selection == GallerySelection(isActive: true, selectedIDs: ["1"]))
    }

    @Test
    func containsAllAnswersForTheGivenList() {
        let selection = GallerySelection(isActive: true, selectedIDs: ["1", "2", "3", "9"])

        #expect(selection.containsAll(of: visibleIDs))
        #expect(!selection.containsAll(of: ["1", "4"]))
        #expect(!selection.containsAll(of: []))
    }
}
