#if os(macOS)
import AppKit
#endif
import AnalyticsClient
import AppModels
import AppTools
import ComposableArchitecture
import CoreGraphics
import DownloadClient
@testable import DownloadsFeature
import FavoritesClient
import Foundation
import HapticsClient
import Sharing
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct DownloadsSelectionTests: DownloadFeatureTestCase {
    @Test
    func marqueeNormalizedRectHandlesAllDragDirections() {
        let forward = DownloadsMarqueeSelection.normalizedRect(
            from: CGPoint(x: 10, y: 20),
            to: CGPoint(x: 110, y: 140)
        )
        #expect(forward == CGRect(x: 10, y: 20, width: 100, height: 120))

        let backward = DownloadsMarqueeSelection.normalizedRect(
            from: CGPoint(x: 110, y: 140),
            to: CGPoint(x: 10, y: 20)
        )
        #expect(backward == CGRect(x: 10, y: 20, width: 100, height: 120))
    }

    @Test
    func marqueeIntersectingIDsMatchesOverlappingFramesAndIgnoresZeroRect() {
        let frames: [String: CGRect] = [
            "1": CGRect(x: 20, y: 20, width: 140, height: 220),
            "2": CGRect(x: 180, y: 20, width: 140, height: 220),
            "3": CGRect(x: 20, y: 260, width: 140, height: 220)
        ]

        let partialOverlap = CGRect(x: 150, y: 100, width: 60, height: 40)
        #expect(
            DownloadsMarqueeSelection.intersectingIDs(in: partialOverlap, itemFrames: frames)
                == ["1", "2"]
        )

        let zeroRect = CGRect(x: 50, y: 50, width: 0, height: 0)
        #expect(
            DownloadsMarqueeSelection.intersectingIDs(in: zeroRect, itemFrames: frames).isEmpty
        )
    }

    @MainActor
    @Test
    func singleToggleRangeSelectAllAndEndSelectionUpdateState() async {
        let downloads = [
            sampleDownload(gid: "101", title: "Alpha", status: .completed, folderName: "Folder A"),
            sampleDownload(gid: "102", title: "Beta", status: .completed, folderName: "Folder A"),
            sampleDownload(gid: "103", title: "Gamma", status: .completed, folderName: "Folder A"),
            sampleDownload(gid: "104", title: "Delta", status: .completed, folderName: "Folder B")
        ]
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = downloads
        initialState.folderFilter = .folder("Folder A")

        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
        }

        // Single click selects 101 and anchors it.
        await store.send(.selectGallery(gid: "101", modifier: .none)) {
            $0.selection.selectedIDs = ["101"]
            $0.selection.anchorID = "101"
        }

        // Shift-click on 103 extends range across visible Folder A items [101, 102, 103].
        await store.send(.selectGallery(gid: "103", modifier: .range)) {
            $0.selection.selectedIDs = ["101", "102", "103"]
        }

        // Command-click on 102 toggles it off without clearing the rest.
        await store.send(.selectGallery(gid: "102", modifier: .toggle)) {
            $0.selection.selectedIDs = ["101", "103"]
            $0.selection.anchorID = "102"
        }

        // Command-click on 102 again toggles it back on.
        await store.send(.selectGallery(gid: "102", modifier: .toggle)) {
            $0.selection.selectedIDs = ["101", "102", "103"]
        }

        // Plain click on 102 replaces multi-selection with [102].
        await store.send(.selectGallery(gid: "102", modifier: .none)) {
            $0.selection.selectedIDs = ["102"]
        }

        // Select All only selects visible galleries in Folder A (never Folder B's 104).
        await store.send(.selectAllVisible) {
            $0.selection.selectedIDs = ["101", "102", "103"]
        }

        // Ending the selection drops both the chosen galleries and the anchor.
        await store.send(.endSelection) {
            $0.selection = GallerySelection()
        }

        // Filtering via binding prunes selection to matching items.
        await store.send(.selectAllVisible) {
            $0.selection.selectedIDs = ["101", "102", "103"]
            $0.selection.anchorID = "101"
        }
        await store.send(\.binding.keyword, "Gamma") {
            $0.keyword = "Gamma"
            $0.selection.selectedIDs = ["103"]
            $0.selection.anchorID = nil
        }
    }

    @MainActor
    @Test
    func marqueeSelectionRespectsReplaceToggleAndRangeModifiers() async {
        let downloads = [
            sampleDownload(gid: "201", title: "One", status: .completed),
            sampleDownload(gid: "202", title: "Two", status: .completed),
            sampleDownload(gid: "203", title: "Three", status: .completed)
        ]
        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = downloads
        initialState.selection.selectedIDs = ["201"]

        let store = TestStore(initialState: initialState, reducer: DownloadsReducer.init) {
            $0.analyticsClient = .noop
        }

        // Plain marquee replaces prior selection.
        await store.send(.updateMarqueeSelection(
            intersectingGIDs: ["202", "203"],
            baseSelection: ["201"],
            modifier: .none
        )) {
            $0.selection.selectedIDs = ["202", "203"]
        }

        // Command-marquee (toggle) computes symmetric difference against baseSelection.
        await store.send(.updateMarqueeSelection(
            intersectingGIDs: ["201", "202"],
            baseSelection: ["202", "203"],
            modifier: .toggle
        )) {
            $0.selection.selectedIDs = ["201", "203"]
        }

        // Shift-marquee (range) unions against baseSelection.
        await store.send(.updateMarqueeSelection(
            intersectingGIDs: ["202"],
            baseSelection: ["201", "203"],
            modifier: .range
        )) {
            $0.selection.selectedIDs = ["201", "202", "203"]
        }
    }

    @MainActor
    @Test
    func batchMovePauseUpdateFavoritesAndDeleteActOnFullSelection() async {
        let activeDownload = sampleDownload(gid: "301", title: "Active", status: .downloading, folderName: "A")
        let pausedDownload = sampleDownload(gid: "302", title: "Paused", status: .paused, folderName: "A")
        let updateDownload = sampleDownload(gid: "303", title: "Update", status: .updateAvailable, folderName: "A")

        let moved = LockedBox<[(String, String)]>([])
        let paused = LockedBox<[String]>([])
        let resumed = LockedBox<[String]>([])
        let retried = LockedBox<[String]>([])
        let deleted = LockedBox<[String]>([])
        let addedFavs = LockedBox<[(String, Int)]>([])

        var initialState = DownloadsReducer.State()
        initialState.loadingState = .idle
        initialState.downloads = [activeDownload, pausedDownload, updateDownload]
        initialState.folders = ["A", "B"]
        initialState.selection.selectedIDs = ["301", "302", "303"]

        let store = TestStore(
            initialState: initialState,
            reducer: DownloadsReducer.init,
            withDependencies: {
                $0.analyticsClient = .noop
                $0.hapticsClient = .noop
                $0.downloadClient = DownloadClient()
                $0.downloadClient.fetchFolders = { ["A", "B"] }
                $0.downloadClient.moveDownload = { gid, folder in
                    moved.value.append((gid, folder))
                }
                $0.downloadClient.pause = { gid in
                    paused.value.append(gid)
                }
                $0.downloadClient.resume = { gid in
                    resumed.value.append(gid)
                }
                $0.downloadClient.retry = { gid, _ in
                    retried.value.append(gid)
                }
                $0.downloadClient.delete = { gid in
                    deleted.value.append(gid)
                }
                $0.favoritesClient = FavoritesClient(
                    addFavorite: { _, gid, _, slot in
                        addedFavs.value.append((gid, slot))
                    },
                    moveFavorites: { _, _, _ in },
                    removeFavorites: { _, _ in }
                )
            }
        )
        store.exhaustivity = .off

        // Batch move skips active (301) and moves 302 and 303 to B.
        await store.send(.moveDownloads(gids: ["301", "302", "303"], folderName: "B"))
        await store.finish()
        #expect(moved.value.map(\.0) == ["302", "303"])
        #expect(moved.value.allSatisfy({ $0.1 == "B" }))

        // Batch pause takes the active download and batch resume the paused one; neither inverts the other.
        await store.send(.pauseDownloads(gids: ["301", "302"]))
        await store.finish()
        #expect(paused.value == ["301"])
        await store.send(.resumeDownloads(gids: ["301", "302"]))
        await store.finish()
        #expect(resumed.value == ["302"])

        // Batch update retries updateAvailable items.
        await store.send(.updateDownloads(gids: ["301", "303"]))
        await store.finish()
        #expect(retried.value == ["303"])

        // Batch favorites add dispatches for every selected gallery.
        await store.send(.addFavorites(galleries: [activeDownload.gallery, pausedDownload.gallery], slot: 4))
        await store.finish()
        #expect(Set(addedFavs.value.map(\.0)) == ["301", "302"])
        #expect(addedFavs.value.allSatisfy({ $0.1 == 4 }))

        // Batch delete asks first, then deletes all selected, the active one last, and clears the selection.
        await store.send(.deleteDownloadsButtonTapped(gids: ["301", "302", "303"]))
        #expect(store.state.confirmationDialog != nil)
        await store.send(.confirmationDialog(.presented(.confirmBatchDelete(["301", "302", "303"]))))
        await store.skipReceivedActions()
        await store.finish()
        #expect(deleted.value == ["302", "303", "301"])
        #expect(store.state.selection.selectedIDs.isEmpty)
    }

    #if os(macOS)
    @Test
    func macSelectionModifierReadsCommandAndShiftFlags() {
        #expect(MacDownloadsModifierHelper.selectionModifier(for: []) == .none)
        #expect(MacDownloadsModifierHelper.selectionModifier(for: .command) == .toggle)
        #expect(MacDownloadsModifierHelper.selectionModifier(for: .shift) == .range)
        #expect(MacDownloadsModifierHelper.selectionModifier(for: [.command, .shift]) == .toggle)
    }

    @MainActor
    @Test
    func marqueeBackdropNSViewValidatesAndDispatchesSelectAllAndCancel() {
        let view = MarqueeBackdropNSView()
        #expect(view.isFlipped)
        #expect(view.acceptsFirstResponder)
        #expect(view.acceptsFirstMouse(for: nil))

        var selectedAllCount = 0
        var emptyClickCount = 0
        var copyCount = 0
        view.onSelectAll = { selectedAllCount += 1 }
        view.onEmptyClick = { emptyClickCount += 1 }
        view.onCopySelection = { copyCount += 1 }

        let selectAllItem = NSMenuItem(
            title: "Select All",
            action: #selector(NSResponder.selectAll(_:)),
            keyEquivalent: "a"
        )
        let copyItem = NSMenuItem(
            title: "Copy",
            action: #selector(MarqueeBackdropNSView.copy(_:)),
            keyEquivalent: "c"
        )
        view.canSelectAll = false
        view.canCopySelection = false
        #expect(!view.validateUserInterfaceItem(selectAllItem))
        #expect(!view.validateUserInterfaceItem(copyItem))
        view.selectAll(nil)
        view.copy(nil)
        #expect(selectedAllCount == 0)
        #expect(copyCount == 0)

        view.canSelectAll = true
        view.canCopySelection = true
        #expect(view.validateUserInterfaceItem(selectAllItem))
        #expect(view.validateUserInterfaceItem(copyItem))
        view.selectAll(nil)
        view.copy(nil)
        #expect(selectedAllCount == 1)
        #expect(copyCount == 1)

        view.cancelOperation(nil)
        #expect(emptyClickCount == 1)
    }
    #endif
}
