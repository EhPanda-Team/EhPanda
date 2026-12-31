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

/// The gallery grid beside a split view's sidebar, where the page reaches under a leading safe area. Once a reader has
/// scrolled the grid, turning the iPad keeps every column on screen, also when the grid came from the list.
@MainActor
@Suite(
    .accessibilityRuntime,
    .enabled("Only iPad shows a sidebar beside the page") { await UIDevice.current.userInterfaceIdiom == .pad }
)
struct GalleryGridPositionTests {
    @Observable
    final class Page {
        var displayMode: GalleryListDisplayMode
        var position: String?
        /// The part of the window beside the sidebar.
        var area = CGRect.zero

        init(displayMode: GalleryListDisplayMode) {
            self.displayMode = displayMode
        }
    }

    /// The page in a split view with its sidebar shown, as the app has it on iPad.
    private struct SplitPage: View {
        @Bindable var page: Page
        let galleries: [Gallery]

        var body: some View {
            NavigationSplitView(columnVisibility: .constant(.all)) {
                Color.clear
                    .navigationSplitViewColumnWidth(GalleryGridPositionTests.sidebarWidth)
            } detail: {
                NavigationStack {
                    ZStack {
                        // It keeps to the safe area, so its frame is the part of the window beside the sidebar.
                        Color.clear
                            .onGeometryChange(for: CGRect.self) {
                                $0.frame(in: .global)
                            } action: {
                                page.area = $0
                            }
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
            }
            .navigationSplitViewStyle(.balanced)
        }
    }

    private static let sidebarWidth: CGFloat = 320
    /// The grid's padding on each side.
    private static let padding: CGFloat = 16
    private static let portrait = CGSize(width: 834, height: 800)
    private static let landscape = CGSize(width: 1_180, height: 700)
    /// Far enough down that neither width shows it without scrolling.
    private static let savedID = "6021"
    /// How far the reader drags the grid.
    private static let dragDistance: CGFloat = 2_000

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
            try await drag(root)
            let top = try #require(page.position, "The grid did not take the drag for the reader's.")

            try await resize(root, to: Self.landscape)
            try expectColumns(of: page, in: root)
            try expectOnScreen(top, in: root)

            try await resize(root, to: Self.portrait)
            try expectColumns(of: page, in: root)
            try expectOnScreen(top, in: root)
        }
    }

    @Test
    func theGridFromAScrolledListKeepsItsColumnsBesideTheSidebar() async throws {
        try await withPage(displayMode: .row) { page, root in
            page.position = Self.savedID
            page.displayMode = .grid
            try await settle()
            try expectColumns(of: page, in: root)
            try expectOnScreen(Self.savedID, in: root)

            try await drag(root)
            let top = try #require(page.position)
            try #require(top != Self.savedID, "The grid did not take the drag for the reader's.")

            try await resize(root, to: Self.landscape)
            try expectColumns(of: page, in: root)
            try expectOnScreen(top, in: root)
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
                let view = SplitPage(page: page, galleries: galleries)
                try await HostedView.withRoot(of: view, size: Self.portrait) { root in
                    try await settle()
                    try #require(page.area.minX >= Self.sidebarWidth - 20, "No sidebar beside the page: \(page.area).")
                    try await body(page, root)
                }
            }
        }
    }

    /// Scrolls the grid as a reader's finger does, telling the scroll view's delegate that a drag began and ended.
    /// A scroll that only sets the offset, or a position set in code, does not bring out the sideways restore.
    private func drag(_ root: UIView) async throws {
        let scrollView = try #require(
            Self.scrollViews(in: root).max(by: { $0.contentSize.height < $1.contentSize.height })
        )
        let start = scrollView.contentOffset
        scrollView.delegate?.scrollViewWillBeginDragging?(scrollView)
        for step in 1...5 {
            let distance = Self.dragDistance * CGFloat(step) / 5
            scrollView.setContentOffset(CGPoint(x: start.x, y: start.y + distance), animated: false)
            try await Task.sleep(for: .milliseconds(50))
        }
        scrollView.delegate?.scrollViewDidEndDragging?(scrollView, willDecelerate: false)
        try await settle()
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        ((view as? UIScrollView).map({ [$0] }) ?? []) + view.subviews.flatMap(scrollViews(in:))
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

    /// The first column starts and the last one ends a padding inside the part of the window beside the sidebar.
    private func expectColumns(
        of page: Page, in root: UIView, sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let elements = AccessibilityElements.elements(under: root)
        let frames = galleries.compactMap({ tileFrame($0.id, in: elements) })
        let leading = try #require(frames.map(\.minX).min(), "No tile is laid out.", sourceLocation: sourceLocation)
        let trailing = try #require(frames.map(\.maxX).max(), sourceLocation: sourceLocation)
        #expect(
            abs(leading - (page.area.minX + Self.padding)) < 1,
            "The first column starts at \(leading) beside \(page.area).", sourceLocation: sourceLocation
        )
        #expect(
            abs(trailing - (page.area.maxX - Self.padding)) < 1,
            "The last column ends at \(trailing) of \(page.area).", sourceLocation: sourceLocation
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
