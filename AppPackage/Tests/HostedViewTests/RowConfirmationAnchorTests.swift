import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import DownloadClient
@testable import DownloadsFeature
import Foundation
@testable import GalleryFeature
@testable import QuickSearchFeature
import SwiftUI
import Testing
import UIKit

/// A delete confirmation comes from the row it deletes.
///
/// On the iPad a confirmation dialog is a popover anchored to the view its modifier is attached to. Folder Manager and
/// Quick Search attached theirs to the whole list, so the popover's arrow pointed at the list's top and not at the row
/// whose Delete was tapped (the owner's C7 item, 19-13; AGENTS.md "Confirmation dialog / alert placement"). At compact
/// width the dialog is an action sheet with no anchor, so the test only requires that one is presented.
///
/// The tests ask for the dialog of the second row and read the presented alert controller's popover source: its centre
/// must lie inside the second row's frame and outside the first's.
@MainActor
struct RowConfirmationAnchorTests {
    @Test
    func theFolderDeleteConfirmationIsAnchoredOnItsRow() throws {
        let store = withDependencies {
            $0.context = .preview
        } operation: {
            var state = FolderManagerReducer.State()
            state.folders = ["Alpha", "Beta"]
            return Store(initialState: state, reducer: FolderManagerReducer.init)
        }
        try HostedView.withRoot(of: FolderManagerView(store: store), size: HostedView.sceneSize()) { root in
            store.send(.deleteButtonTapped("Beta"))
            try Self.expectConfirmationOnLastRow(in: root)
        }
    }

    @Test
    func theSavedSearchDeleteConfirmationIsAnchoredOnItsRow() throws {
        let searches = [
            SavedSearch(name: "Reading list", content: "language:english"),
            SavedSearch(name: "Favourites", content: "rating:5")
        ]
        try withIsolatedAppStorage(named: "RowConfirmationAnchorTests") { defaults in
            let store = withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
            } operation: {
                let state = QuickSearchReducer.State()
                state.$savedSearches.withLock({ $0 = searches })
                return Store(initialState: state, reducer: QuickSearchReducer.init)
            }
            let view = QuickSearchView(store: store, searchAction: { _ in })
            try HostedView.withRoot(of: view, size: HostedView.sceneSize()) { root in
                store.send(.deleteSavedSearchButtonTapped(searches[1]))
                try Self.expectConfirmationOnLastRow(in: root)
            }
        }
    }

    /// The question about several downloads comes from the action row's Delete, and stays while a running download's
    /// progress changes the list underneath.
    @Test(.accessibilityRuntime)
    func theBatchDeleteConfirmationIsAnchoredOnTheActionRowsDelete() throws {
        try withIsolatedAppStorage(named: "RowConfirmationAnchorTests") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .previewLoggedIn
                $0.downloadClient = DownloadClient()
            } operation: {
                var state = DownloadsReducer.State()
                state.loadingState = .idle
                state.downloads = [Self.runningDownload(completedPages: 1)]
                state.selection = GallerySelection(isActive: true, selectedIDs: ["9101"])
                let store = Store(initialState: state, reducer: DownloadsReducer.init)
                try HostedView.withRoot(of: DownloadsView(store: store), size: HostedView.sceneSize()) { root in
                    store.send(.deleteSelectionTapped)
                    let alert = try Self.presentedAlert(from: root)
                    try Self.expectConfirmation(alert, onActionRowDeleteIn: root)

                    store.send(.observeDownloadsDone([Self.runningDownload(completedPages: 2)]))
                    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
                    #expect(Self.alert(presentedOver: root) === alert, "A progress update replaced the dialog.")
                    try Self.expectConfirmation(alert, onActionRowDeleteIn: root)
                }
            }
        }
    }

    private static func runningDownload(completedPages: Int) -> DownloadedGallery {
        let manifest = DownloadManifest(
            gid: "9101", host: .ehentai, token: "tok-9101", title: "Running Download", jpnTitle: nil,
            category: .doujinshi, language: .english, remoteCoverURL: nil, uploader: "Uploader", tags: [],
            postedDate: Date(timeIntervalSince1970: 0), rating: 4,
            pages: Dictionary(uniqueKeysWithValues: (1...4).map({ ($0, $0 <= completedPages ? "sha256:\($0)" : "") }))
        )
        return DownloadedGallery(
            manifest: manifest, folderURL: URL(filePath: "/tmp/downloads/9101"), folderName: "Folder A",
            localCoverURL: nil, localPageURLs: [:], modificationDate: Date(timeIntervalSince1970: 0),
            displayStatus: .active
        )
    }

    /// Where the dialog is a popover, its source is inside the action row's Delete.
    private static func expectConfirmation(_ alert: UIAlertController, onActionRowDeleteIn root: UIView) throws {
        guard root.traitCollection.horizontalSizeClass == .regular else { return }
        let window = try #require(root.window)
        let popover = try #require(alert.popoverPresentationController, "The dialog is not a popover at regular width.")
        let source = try #require(popover.sourceView, "The popover has no source view.")
        let sourceRect = popover.sourceRect.isEmpty ? source.bounds : popover.sourceRect
        let anchor = source.convert(sourceRect, to: nil)
        let delete = try #require(
            AccessibilityElements.elements(under: window).first(where: {
                AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.gallerySelectionDelete
            }),
            "The action row has no Delete."
        )
        let frame = window.convert(delete.accessibilityFrame, from: window.screen.coordinateSpace)
        let point = CGPoint(x: anchor.midX, y: anchor.midY)
        #expect(frame.contains(point), "The popover points at \(point), outside Delete, \(frame).")
    }

    // MARK: Reading the popover

    /// The dialog is presented, and, where it is a popover, its source is inside the page's last row and outside the
    /// row before it.
    private static func expectConfirmationOnLastRow(in root: UIView) throws {
        let alert = try presentedAlert(from: root)
        guard root.traitCollection.horizontalSizeClass == .regular else { return }
        let popover = try #require(alert.popoverPresentationController, "The dialog is not a popover at regular width.")
        let source = try #require(popover.sourceView, "The popover has no source view.")
        let sourceRect = popover.sourceRect.isEmpty ? source.bounds : popover.sourceRect
        let anchor = source.convert(sourceRect, to: nil)
        let point = CGPoint(x: anchor.midX, y: anchor.midY)
        let rows = cells(in: root)
            .map({ $0.convert($0.bounds, to: nil) })
            .sorted(by: { $0.minY < $1.minY })
        let target = try #require(rows.last, "The page has no rows.")
        let other = try #require(rows.dropLast().last, "The page has fewer than two rows.")
        #expect(
            target.contains(point),
            "The popover points at \(point), outside the row it belongs to, \(target)."
        )
        #expect(
            !other.contains(point),
            "The popover points at \(point), inside the row before it, \(other)."
        )
    }

    /// The alert controller the page presents, waiting up to five seconds for SwiftUI to present it.
    private static func presentedAlert(from root: UIView) throws -> UIAlertController {
        let deadline = Date(timeIntervalSinceNow: 5)
        while alert(presentedOver: root) == nil, Date() < deadline {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05))
        }
        return try #require(alert(presentedOver: root), "No alert controller was presented within 5 seconds.")
    }

    private static func alert(presentedOver root: UIView) -> UIAlertController? {
        var controller = root.window?.rootViewController
        while let presented = controller?.presentedViewController {
            if let alert = presented as? UIAlertController { return alert }
            controller = presented
        }
        return nil
    }

    private static func cells(in view: UIView) -> [UICollectionViewCell] {
        ((view as? UICollectionViewCell).map({ [$0] }) ?? []) + view.subviews.flatMap(cells(in:))
    }
}
