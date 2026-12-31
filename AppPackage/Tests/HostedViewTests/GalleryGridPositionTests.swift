import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import GalleryListComponents
import Observation
import Sharing
import SwiftUI
import Testing
import UIKit

/// The gallery grid beside the iPad's sidebar, where the page reaches under a leading safe area. With a saved scroll
/// position away from the top, turning the iPad and switching from the list keep every column on screen.
@MainActor
@Suite(.accessibilityRuntime)
struct GalleryGridPositionTests {
    @Observable
    final class Page {
        var displayMode: GalleryListDisplayMode
        var position: String?

        init(displayMode: GalleryListDisplayMode) {
            self.displayMode = displayMode
        }
    }

    private struct PageView: View {
        @Bindable var page: Page
        let galleries: [Gallery]

        var body: some View {
            GalleryList(
                displayMode: page.displayMode,
                galleries: galleries,
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                scrollPositionID: $page.position
            )
            .environment(\.galleryGridKeepsTwoColumns, false)
        }
    }

    /// The sidebar, as the leading safe area it gives the page beside it.
    private static let sidebarWidth: CGFloat = 320
    /// The grid's padding on each side.
    private static let padding: CGFloat = 16
    private static let portrait = CGSize(width: 834, height: 800)
    private static let landscape = CGSize(width: 1_180, height: 700)
    /// Far enough down that neither width shows it without scrolling.
    private static let savedID = "6021"

    private let galleries = (6001...6060).map { number in
        Gallery(
            gid: "\(number)",
            token: "tok-\(number)",
            title: "Sample Gallery \(number)",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            pageCount: 24,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    @Test
    func turningAScrolledGridKeepsItsColumnsBesideTheSidebar() async throws {
        try await withPage(displayMode: .grid) { page, root in
            page.position = Self.savedID
            try await settle()

            try await resize(root, to: Self.landscape)
            try expectColumnsBesideTheSidebar(in: root, width: Self.landscape.width)
            try expectOnScreen(Self.savedID, in: root)

            try await resize(root, to: Self.portrait)
            try expectColumnsBesideTheSidebar(in: root, width: Self.portrait.width)
            try expectOnScreen(Self.savedID, in: root)
        }
    }

    @Test
    func switchingAScrolledListToTheGridKeepsItsColumnsBesideTheSidebar() async throws {
        try await withPage(displayMode: .row) { page, root in
            try await resize(root, to: Self.landscape)
            page.position = Self.savedID
            page.displayMode = .grid
            try await settle()

            try expectColumnsBesideTheSidebar(in: root, width: Self.landscape.width)
            try expectOnScreen(Self.savedID, in: root)
        }
    }

    // MARK: Hosting

    private func withPage(
        displayMode: GalleryListDisplayMode, _ body: (Page, UIView) async throws -> Void
    ) async throws {
        try await withIsolatedAppStorage(named: "GalleryGridPositionTests") { defaults in
            try await withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
            } operation: {
                let page = Page(displayMode: displayMode)
                let view = PageView(page: page, galleries: galleries)
                try await HostedView.withRoot(of: view, size: Self.portrait) { root in
                    let controller = try #require(root.next as? UIViewController)
                    controller.additionalSafeAreaInsets.left = Self.sidebarWidth
                    try await settle()
                    try await body(page, root)
                }
            }
        }
    }

    private func resize(_ root: UIView, to size: CGSize) async throws {
        let window = try #require(root.window)
        window.frame = CGRect(origin: .zero, size: size)
        root.frame = window.bounds
        try await settle()
        try #require(window.bounds.size == size, "UIKit gave the window another size.")
    }

    private func settle() async throws {
        try await Task.sleep(for: .seconds(1))
    }

    // MARK: Reading

    private func tileFrame(_ id: String, in elements: [NSObject]) -> CGRect? {
        let identifier = AccessibilityIdentifiers.galleryListItem(id: id)
        return elements
            .first(where: { AccessibilityElements.identifier(of: $0) == identifier })?
            .accessibilityFrame
    }

    private func expectColumnsBesideTheSidebar(
        in root: UIView, width: CGFloat, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let elements = AccessibilityElements.elements(under: root)
        let frames = galleries.compactMap({ tileFrame($0.id, in: elements) })
        let leading = try #require(frames.map(\.minX).min(), "No tile is laid out.", sourceLocation: sourceLocation)
        let trailing = try #require(frames.map(\.maxX).max(), sourceLocation: sourceLocation)
        #expect(
            abs(leading - (Self.sidebarWidth + Self.padding)) < 1,
            "The first column starts at \(leading).", sourceLocation: sourceLocation
        )
        #expect(
            abs(trailing - (width - Self.padding)) < 1,
            "The last column ends at \(trailing) of \(width).", sourceLocation: sourceLocation
        )
    }

    private func expectOnScreen(
        _ id: String, in root: UIView, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let elements = AccessibilityElements.elements(under: root)
        let frame = try #require(tileFrame(id, in: elements), "\(id) is not laid out.", sourceLocation: sourceLocation)
        #expect(root.bounds.intersects(frame), "\(id) is off screen at \(frame).", sourceLocation: sourceLocation)
    }
}
