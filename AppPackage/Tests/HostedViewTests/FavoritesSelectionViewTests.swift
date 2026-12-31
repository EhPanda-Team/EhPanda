@testable import AppFeature
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
@testable import FavoritesFeature
import Foundation
import GalleryFeature
import GalleryListComponents
import Sharing
import SwiftUI
import Testing
import UIKit

/// The Favorites page while selecting, as VoiceOver finds it: what is on it, in which order, and what is off.
@MainActor
@Suite(.accessibilityRuntime, .sceneKeyboard)
struct FavoritesSelectionViewTests {
    private static let size = CGSize(width: 402, height: 874)
    private static let gids = ["6001", "6002"]

    private static let barControls = [
        AccessibilityIdentifiers.gallerySelectionSelectAll,
        AccessibilityIdentifiers.gallerySelectionLayoutSwitch,
        AccessibilityIdentifiers.gallerySelectionConfirm
    ]
    private static let rowControls = [
        AccessibilityIdentifiers.gallerySelectionMove,
        AccessibilityIdentifiers.gallerySelectionRemove
    ]

    private static func makeGallery(gid: String) -> Gallery {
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
            favoriteTagIndex: 1,
            favoriteTagName: "Read Later"
        )
    }

    /// Hosts the page in select mode and hands `body` the accessibility elements in its window.
    private func withSelectingPage(
        displayMode: GalleryListDisplayMode = .row,
        selectedIDs: Set<String> = ["6001"],
        running: Bool = false,
        _ body: ([NSObject], UIWindow) throws -> Void
    ) throws {
        try withIsolatedAppStorage(named: "FavoritesSelectionViewTests") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .previewLoggedIn
            } operation: {
                @Shared(.setting) var setting
                $setting.withLock({ $0.galleryListPresentation[.favorites] = displayMode })
                var state = FavoritesReducer.State()
                state.rawGalleries[state.favoritesIndex] = Self.gids.map(Self.makeGallery(gid:))
                state.selection = GallerySelection(isActive: true, selectedIDs: selectedIDs)
                if running {
                    state.favorites.selectionRequest = .init(kind: .move, gids: Array(selectedIDs))
                }
                let view = FavoritesView(store: Store(initialState: state, reducer: FavoritesReducer.init))
                    .environment(\.locale, Locale(identifier: "en_US"))
                try HostedView.withRoot(of: view, size: Self.size) { root in
                    let window = try #require(root.window)
                    try body(AccessibilityElements.elements(under: window), window)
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

    /// VoiceOver goes through a page from the top, and along a line from its leading end.
    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func theBarTheGalleriesAndTheRowFollowOneAnother(displayMode: GalleryListDisplayMode) throws {
        try withSelectingPage(displayMode: displayMode) { elements, window in
            @MainActor func frame(_ identifier: String) throws -> CGRect {
                window.convert(
                    try element(identifier, in: elements).accessibilityFrame, from: window.screen.coordinateSpace
                )
            }
            let bar = try Self.barControls.map(frame)
            let galleries = try Self.gids.map({ try frame(AccessibilityIdentifiers.galleryListItem(id: $0)) })
            let row = try Self.rowControls.map(frame)

            for line in [bar, row] {
                #expect(line.map(\.minX) == line.map(\.minX).sorted(), "The controls are at \(line).")
            }
            let barBottom = try #require(bar.map(\.maxY).max())
            let rowTop = try #require(row.map(\.minY).min())
            // A gallery may run on under the floating row, so its top edge is what places it.
            #expect(galleries.allSatisfy({ $0.minY >= barBottom && $0.minY < rowTop }), "\(bar) \(galleries) \(row)")
            // The second gallery follows the first: below it, or beside it in a grid of two columns or more.
            let follows = galleries[1].minY >= galleries[0].maxY
                || (galleries[1].minY == galleries[0].minY && galleries[1].minX >= galleries[0].maxX)
            #expect(follows, "The galleries are at \(galleries).")
        }
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid])
    func aSelectingGalleryCarriesItsStateAndNoCustomAction(displayMode: GalleryListDisplayMode) throws {
        try withSelectingPage(displayMode: displayMode) { elements, _ in
            for gid in Self.gids {
                let identifier = AccessibilityIdentifiers.galleryListItem(id: gid)
                #expect(elements.filter({ AccessibilityElements.identifier(of: $0) == identifier }).count == 1)
                let item = try element(identifier, in: elements)
                #expect(item.accessibilityTraits.contains(.selected) == (gid == "6001"))
                #expect((item.accessibilityCustomActions ?? []).isEmpty)
            }
        }
    }

    @Test(arguments: [Set<String>(), ["6001"]])
    func moveAndRemoveAreOffWithNothingSelected(selectedIDs: Set<String>) throws {
        try withSelectingPage(selectedIDs: selectedIDs) { elements, _ in
            for identifier in Self.rowControls {
                let control = try element(identifier, in: elements)
                #expect(control.accessibilityTraits.contains(.notEnabled) == selectedIDs.isEmpty, "\(identifier)")
            }
            // The bar stays usable either way.
            for identifier in Self.barControls {
                #expect(!(try element(identifier, in: elements)).accessibilityTraits.contains(.notEnabled))
            }
        }
    }

    /// G-03: while a request runs the pressed control keeps its spoken name, and everything else is off.
    @Test
    func everythingIsOffWhileARequestRuns() throws {
        try withSelectingPage(running: true) { elements, _ in
            let move = try element(AccessibilityIdentifiers.gallerySelectionMove, in: elements)
            #expect(move.accessibilityLabel == "Move")
            let gallery = AccessibilityIdentifiers.galleryListItem(id: "6001")
            for identifier in Self.barControls + Self.rowControls + [gallery] {
                let control = try element(identifier, in: elements)
                #expect(control.accessibilityTraits.contains(.notEnabled), "\(identifier) is on.")
            }
        }
    }
}
