import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import DownloadClient
@testable import DownloadsFeature
import Foundation
import GalleryListComponents
import Sharing
import SwiftUI
import Testing
import UIKit

/// The Downloads page while selecting, as VoiceOver and a long press find it: what is on it, in which order, and what
/// is off.
@MainActor
@Suite(.accessibilityRuntime, .sceneKeyboard)
struct DownloadsSelectionViewTests {
    private static let size = CGSize(width: 402, height: 874)
    private static let completed = "9001"
    private static let paused = "9002"
    private static let active = "9003"
    private static let gids = [completed, paused, active]

    private static let barControls = [
        AccessibilityIdentifiers.gallerySelectionSelectAll,
        AccessibilityIdentifiers.gallerySelectionLayoutSwitch,
        AccessibilityIdentifiers.gallerySelectionConfirm
    ]
    private static let rowControls = [
        AccessibilityIdentifiers.gallerySelectionPause,
        AccessibilityIdentifiers.gallerySelectionResume,
        AccessibilityIdentifiers.gallerySelectionDelete
    ]

    private static func makeDownload(gid: String, status: DownloadDisplayStatus) -> DownloadedGallery {
        let manifest = DownloadManifest(
            gid: gid,
            host: .ehentai,
            token: "tok-\(gid)",
            title: "Sample Download \(gid)",
            jpnTitle: nil,
            category: .doujinshi,
            language: .english,
            remoteCoverURL: nil,
            uploader: "Uploader",
            tags: [],
            postedDate: Date(timeIntervalSince1970: 0),
            rating: 4.5,
            pages: [1: "sha256:page1", 2: status == .completed ? "sha256:page2" : ""]
        )
        return DownloadedGallery(
            manifest: manifest,
            folderURL: URL(filePath: "/tmp/downloads/\(gid)"),
            folderName: "Folder A",
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: Date(timeIntervalSince1970: 0),
            displayStatus: status,
            queuePlace: nil
        )
    }

    /// Hosts the page, in select mode unless `isSelecting` is `false`, and hands `body` the accessibility elements in
    /// its window.
    private func withPage(
        displayMode: GalleryListDisplayMode = .row,
        isSelecting: Bool = true,
        selectedIDs: Set<String> = [DownloadsSelectionViewTests.completed],
        running: DownloadsReducer.SelectionBatch? = nil,
        _ body: ([NSObject], UIView) throws -> Void
    ) throws {
        try withIsolatedAppStorage(named: "DownloadsSelectionViewTests") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .previewLoggedIn
                $0.downloadClient = DownloadClient()
            } operation: {
                @Shared(.setting) var setting
                $setting.withLock({ $0.galleryListPresentation[.downloads] = displayMode })
                var state = DownloadsReducer.State()
                state.loadingState = .idle
                state.downloads = [
                    Self.makeDownload(gid: Self.completed, status: .completed),
                    Self.makeDownload(gid: Self.paused, status: .inactive),
                    Self.makeDownload(gid: Self.active, status: .active)
                ]
                if isSelecting {
                    state.selection = GallerySelection(isActive: true, selectedIDs: selectedIDs)
                }
                state.runningBatch = running
                // Two columns on iPad too, where one would put the third gallery off the page at this width.
                let view = DownloadsView(store: Store(initialState: state, reducer: DownloadsReducer.init))
                    .environment(\.locale, Locale(identifier: "en_US"))
                    .environment(\.galleryGridKeepsTwoColumns, true)
                try HostedView.withRoot(of: view, size: Self.size) { root in
                    let window = try #require(root.window)
                    try body(AccessibilityElements.elements(under: window), root)
                }
            }
        }
    }

    private func element(_ identifier: String, in elements: [NSObject]) throws -> NSObject {
        try #require(
            elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier }),
            "No element is identified \(identifier)."
        )
    }

    private func gallery(_ gid: String, in elements: [NSObject]) throws -> NSObject {
        try element(AccessibilityIdentifiers.downloadGallery(gid: gid), in: elements)
    }

    /// The context menu a long press at the centre of `element` opens.
    private func menuTitles(of element: NSObject, in root: UIView) -> [String] {
        let frame = element.accessibilityFrame
        let point = root.convert(CGPoint(x: frame.midX, y: frame.midY), from: nil)
        return ContextMenuItems.titles(in: root, at: point) ?? []
    }

    /// VoiceOver goes through a page from the top, and along a line from its leading end.
    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func theBarTheGalleriesAndTheRowFollowOneAnother(displayMode: GalleryListDisplayMode) throws {
        try withPage(displayMode: displayMode) { elements, root in
            let window = try #require(root.window)
            @MainActor func frame(_ identifier: String) throws -> CGRect {
                window.convert(
                    try element(identifier, in: elements).accessibilityFrame, from: window.screen.coordinateSpace
                )
            }
            let bar = try Self.barControls.map(frame)
            let galleries = try Self.gids.map({ try frame(AccessibilityIdentifiers.downloadGallery(gid: $0)) })
            let row = try Self.rowControls.map(frame)

            for line in [bar, row] {
                #expect(line.map(\.minX) == line.map(\.minX).sorted(), "The controls are at \(line).")
            }
            let barBottom = try #require(bar.map(\.maxY).max())
            let rowTop = try #require(row.map(\.minY).min())
            // A gallery may run on under the floating row, so its top edge is what places it.
            #expect(galleries.allSatisfy({ $0.minY >= barBottom && $0.minY < rowTop }), "\(bar) \(galleries) \(row)")
        }
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func aSelectingGalleryCarriesItsStateAndOffersNothingElse(displayMode: GalleryListDisplayMode) throws {
        try withPage(displayMode: displayMode) { elements, root in
            for gid in Self.gids {
                let identifier = AccessibilityIdentifiers.downloadGallery(gid: gid)
                #expect(elements.filter({ AccessibilityElements.identifier(of: $0) == identifier }).count == 1)
                let item = try gallery(gid, in: elements)
                #expect(item.accessibilityTraits.contains(.selected) == (gid == Self.completed))
                // Read, the swipe actions and the menu actions would all be listed here.
                #expect((item.accessibilityCustomActions ?? []).map(\.name) == [])
                #expect(menuTitles(of: item, in: root) == [], "\(gid) still has a context menu.")
            }
        }
    }

    /// G-20: outside select mode a gallery's menu and its VoiceOver actions offer Select.
    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func aBrowsingGalleryOffersSelect(displayMode: GalleryListDisplayMode) throws {
        try withPage(displayMode: displayMode, isSelecting: false) { elements, root in
            let item = try gallery(Self.completed, in: elements)
            #expect(!item.accessibilityTraits.contains(.selected))
            #expect((item.accessibilityCustomActions ?? []).map(\.name).contains("Select"))
            #expect(menuTitles(of: item, in: root).contains("Select"))
        }
    }

    /// D-12: each control applies only to its own statuses.
    @Test(arguments: [
        ControlsCase(selected: [], enabled: []),
        ControlsCase(selected: ["9001"], enabled: [AccessibilityIdentifiers.gallerySelectionDelete]),
        ControlsCase(selected: ["9002"], enabled: [
            AccessibilityIdentifiers.gallerySelectionResume, AccessibilityIdentifiers.gallerySelectionDelete
        ]),
        ControlsCase(selected: ["9003"], enabled: [
            AccessibilityIdentifiers.gallerySelectionPause, AccessibilityIdentifiers.gallerySelectionDelete
        ])
    ])
    func theControlsFollowTheSelection(testCase: ControlsCase) throws {
        try withPage(selectedIDs: testCase.selected) { elements, _ in
            for identifier in Self.rowControls {
                let control = try element(identifier, in: elements)
                #expect(
                    control.accessibilityTraits.contains(.notEnabled) != testCase.enabled.contains(identifier),
                    "\(identifier)"
                )
            }
            // The bar stays usable either way.
            for identifier in Self.barControls {
                #expect(!(try element(identifier, in: elements)).accessibilityTraits.contains(.notEnabled))
            }
        }
    }

    /// G-03: while a request runs the pressed control keeps its spoken name, and everything else is off.
    @Test(arguments: [
        RunningCase(batch: .pause, identifier: AccessibilityIdentifiers.gallerySelectionPause, label: "Pause"),
        RunningCase(batch: .resume, identifier: AccessibilityIdentifiers.gallerySelectionResume, label: "Resume"),
        RunningCase(batch: .delete, identifier: AccessibilityIdentifiers.gallerySelectionDelete, label: "Delete")
    ])
    func everythingIsOffWhileARequestRuns(testCase: RunningCase) throws {
        try withPage(selectedIDs: Set(Self.gids), running: testCase.batch) { elements, _ in
            let pressed = try element(testCase.identifier, in: elements)
            #expect(pressed.accessibilityLabel == testCase.label)
            let cell = AccessibilityIdentifiers.downloadGallery(gid: Self.completed)
            for identifier in Self.barControls + Self.rowControls + [cell] {
                let control = try element(identifier, in: elements)
                #expect(control.accessibilityTraits.contains(.notEnabled), "\(identifier) is on.")
            }
        }
    }
}

struct ControlsCase: Sendable {
    let selected: Set<String>
    let enabled: Set<String>
}

struct RunningCase: Sendable {
    let batch: DownloadsReducer.SelectionBatch
    let identifier: String
    let label: String
}
