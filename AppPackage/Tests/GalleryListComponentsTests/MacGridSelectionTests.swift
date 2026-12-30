#if os(macOS)
import AppKit
#endif
import AppModels
@testable import AppTools
import CoreGraphics
import Foundation
@testable import GalleryListComponents
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct MacGridSelectionTests {
    @Test
    func normalizedRectAndIntersectionHandleForwardAndBackwardDrags() {
        let forward = MacGridSelection.normalizedRect(
            from: CGPoint(x: 10, y: 20),
            to: CGPoint(x: 110, y: 120)
        )
        let backward = MacGridSelection.normalizedRect(
            from: CGPoint(x: 110, y: 120),
            to: CGPoint(x: 10, y: 20)
        )
        #expect(forward == backward)
        #expect(forward == CGRect(x: 10, y: 20, width: 100, height: 100))

        let frames: [String: CGRect] = [
            "1": CGRect(x: 0, y: 0, width: 50, height: 50),
            "2": CGRect(x: 60, y: 0, width: 50, height: 50),
            "3": CGRect(x: 200, y: 200, width: 50, height: 50)
        ]
        #expect(MacGridSelection.intersectingIDs(in: forward, itemFrames: frames) == ["1", "2"])
        #expect(MacGridSelection.intersectingIDs(in: .zero, itemFrames: frames).isEmpty)
    }

    @Test
    func clickAndMarqueeSupportReplaceToggleRangeSelectAllAndPrune() {
        let visible = ["a", "b", "c", "d"]

        let first = MacGridSelection.applyClick(
            id: "b",
            visibleIDs: visible,
            currentSelection: [],
            anchorID: nil,
            modifier: .toggle
        )
        #expect(first == MacGridSelectionResult(selectedIDs: ["b"], anchorID: "b"))

        let range = MacGridSelection.applyClick(
            id: "d",
            visibleIDs: visible,
            currentSelection: first.selectedIDs,
            anchorID: first.anchorID,
            modifier: .range
        )
        #expect(range.selectedIDs == ["b", "c", "d"])

        let untoggled = MacGridSelection.applyClick(
            id: "c",
            visibleIDs: visible,
            currentSelection: range.selectedIDs,
            anchorID: range.anchorID,
            modifier: .toggle
        )
        #expect(untoggled == MacGridSelectionResult(selectedIDs: ["b", "d"], anchorID: "c"))

        #expect(
            MacGridSelection.applyMarquee(
                intersectingIDs: ["a", "b"],
                baseSelection: ["b", "d"],
                visibleIDs: visible,
                modifier: .none
            ) == ["a", "b"]
        )
        #expect(
            MacGridSelection.applyMarquee(
                intersectingIDs: ["a", "b"],
                baseSelection: ["b", "d"],
                visibleIDs: visible,
                modifier: .toggle
            ) == ["a", "d"]
        )
        #expect(
            MacGridSelection.applyMarquee(
                intersectingIDs: ["a", "b"],
                baseSelection: ["b", "d"],
                visibleIDs: visible,
                modifier: .range
            ) == ["a", "b", "d"]
        )

        let all = MacGridSelection.selectAll(visibleIDs: visible, anchorID: nil)
        #expect(all == MacGridSelectionResult(selectedIDs: ["a", "b", "c", "d"], anchorID: "a"))

        let pruned = MacGridSelection.prune(
            selection: ["a", "b", "c"],
            anchorID: "c",
            visibleIDs: ["a", "b"]
        )
        #expect(pruned == MacGridSelectionResult(selectedIDs: ["a", "b"], anchorID: nil))
    }

    @MainActor
    @Test
    func favoriteActionsDefaultBatchCallbacksIterateGalleries() {
        var added = [(gid: String, slot: Int)]()
        var moved = [(gid: String, slot: Int)]()
        var removed = [String]()
        let actions = GalleryListFavoriteActions(
            isSignedIn: true,
            user: User(),
            onAdd: { added.append(($0.gid, $1)) },
            onChangeCategory: { moved.append(($0.gid, $1)) },
            onRemove: { removed.append($0.gid) },
            onOpenCategoryPicker: { _ in }
        )
        let first = sampleGallery(gid: "10")
        let second = sampleGallery(gid: "20")

        actions.onAddBatch([first, second], 3)
        actions.onChangeCategoryBatch([first, second], 5)
        actions.onRemoveBatch([first, second])

        #expect(added.map(\.gid) == ["10", "20"])
        #expect(added.map(\.slot) == [3, 3])
        #expect(moved.map(\.gid) == ["10", "20"])
        #expect(moved.map(\.slot) == [5, 5])
        #expect(removed == ["10", "20"])
    }

    #if os(macOS)
    @MainActor
    @Test
    func macBackdropMapsModifiersAndValidatesSelectAllAndCopyCommands() {
        #expect(MacGridSelectionPlatform.selectionModifier(for: []) == .none)
        #expect(MacGridSelectionPlatform.selectionModifier(for: .command) == .toggle)
        #expect(MacGridSelectionPlatform.selectionModifier(for: .shift) == .range)
        #expect(MacGridSelectionPlatform.selectionModifier(for: [.command, .shift]) == .toggle)

        let backdrop = MacGridMarqueeBackdropNSView()
        var selectAllCalls = 0
        var copyCalls = 0
        backdrop.onSelectAll = { selectAllCalls += 1 }
        backdrop.onCopySelection = { copyCalls += 1 }

        let selectAllItem = NSMenuItem(
            title: "Select All",
            action: #selector(NSResponder.selectAll(_:)),
            keyEquivalent: "a"
        )
        let copyItem = NSMenuItem(
            title: "Copy",
            action: #selector(MacGridMarqueeBackdropNSView.copy(_:)),
            keyEquivalent: "c"
        )

        #expect(!backdrop.validateUserInterfaceItem(selectAllItem))
        #expect(!backdrop.validateUserInterfaceItem(copyItem))

        backdrop.canSelectAll = true
        backdrop.canCopySelection = true
        #expect(backdrop.validateUserInterfaceItem(selectAllItem))
        #expect(backdrop.validateUserInterfaceItem(copyItem))

        backdrop.selectAll(nil)
        backdrop.copy(nil)
        #expect(selectAllCalls == 1)
        #expect(copyCalls == 1)
    }
    #endif

    private func sampleGallery(gid: String) -> Gallery {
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
            galleryURL: URL(string: "https://e-hentai.org/g/\(gid)/tok-\(gid)/")
        )
    }
}
