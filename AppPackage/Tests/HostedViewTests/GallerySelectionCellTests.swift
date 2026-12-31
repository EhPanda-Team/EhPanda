import AppComponents
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import GalleryListComponents
import Resources
import Sharing
import SwiftUI
import Testing
import UIKit

/// Select mode on the gallery cells: the badge and ring move nothing, each cell stays one accessibility element that
/// carries the selected state, a tap chooses, and the search field of the compact Library goes and comes back.
@MainActor
@Suite(.accessibilityRuntime)
struct GallerySelectionCellTests {
    private static let listSize = CGSize(width: 420, height: 3200)

    nonisolated private static let typeSizes: [DynamicTypeSize] = [.large, .accessibility3, .accessibility5]

    private static func makeGallery(gid: String) -> Gallery {
        Gallery(
            gid: gid,
            token: "tok-\(gid)",
            title: "Sample Gallery \(gid)",
            rating: 4.5,
            tags: [],
            category: .nonH,
            pageCount: 26,
            postedDate: Date(timeIntervalSince1970: 0),
            coverURL: nil,
            galleryURL: nil
        )
    }

    private func withIsolatedStorage<Result>(_ body: () throws -> Result) throws -> Result {
        try withIsolatedAppStorage(named: "GallerySelectionCellTests") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
            } operation: {
                try body()
            }
        }
    }

    private func fittingSize(of view: some View, width: CGFloat, typeSize: DynamicTypeSize) -> CGSize {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, typeSize))
            .sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    }

    @Test(arguments: typeSizes)
    func listCellKeepsItsSizeAndTextPlacesWithSelectionMarks(typeSize: DynamicTypeSize) throws {
        try withIsolatedStorage {
            let gallery = Self.makeGallery(gid: "5001")
            let plain = GalleryDetailCell(gallery: gallery)
            let plainSize = fittingSize(of: plain, width: 388, typeSize: typeSize)
            let plainElements = try LaidOutElements(of: plain, width: 388, size: typeSize)

            for mark in [GallerySelectionMark.unselected, .selected] {
                let marked = GalleryDetailCell(gallery: gallery, selectionMark: mark)
                #expect(fittingSize(of: marked, width: 388, typeSize: typeSize) == plainSize)

                let elements = try LaidOutElements(of: marked, width: 388, size: typeSize)
                for text in ["Sample Gallery", "26", "Non-H"] {
                    let frame = try #require(plainElements.frame(labelContaining: text), "Missing \(text)")
                    #expect(elements.frame(labelContaining: text) == frame)
                }
            }
        }
    }

    @Test(arguments: typeSizes)
    func gridCellKeepsItsSizeAndTextPlacesWithSelectionMarks(typeSize: DynamicTypeSize) throws {
        try withIsolatedStorage {
            let gallery = Self.makeGallery(gid: "5002")
            // The full-width column of accessibility sizes, else one of the two columns.
            let width: CGFloat = typeSize.isAccessibilitySize ? 388 : 188
            let plain = GalleryThumbnailCell(gallery: gallery, showsRating: false)
            let plainSize = fittingSize(of: plain, width: width, typeSize: typeSize)
            let plainElements = try LaidOutElements(of: plain, width: width, size: typeSize)

            for mark in [GallerySelectionMark.unselected, .selected] {
                let marked = GalleryThumbnailCell(gallery: gallery, showsRating: false, selectionMark: mark)
                #expect(fittingSize(of: marked, width: width, typeSize: typeSize) == plainSize)

                let elements = try LaidOutElements(of: marked, width: width, size: typeSize)
                for text in ["Sample Gallery", "26", "Non-H"] {
                    let frame = try #require(plainElements.frame(labelContaining: text), "Missing \(text)")
                    #expect(elements.frame(labelContaining: text) == frame)
                }
            }
        }
    }

    @Test(arguments: [GalleryListDisplayMode.row, .grid], [DynamicTypeSize.large, .accessibility5])
    func selectingGivesOneElementPerCellWithItsStateAndATapThatChooses(
        displayMode: GalleryListDisplayMode,
        typeSize: DynamicTypeSize
    ) throws {
        var toggled = [String]()
        var opened = [String]()
        let galleries = ["5003", "5004"].map({ Self.makeGallery(gid: $0) })
        let actions = GalleryListFavoriteActions(
            isSignedIn: true,
            user: User(),
            onAdd: { _, _ in },
            onChangeCategory: { _, _ in },
            onRemove: { _ in },
            onOpenCategoryPicker: { _ in }
        )

        try withIsolatedStorage {
            let view = GalleryList(
                displayMode: displayMode,
                galleries: galleries,
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                navigateAction: { opened.append($0.gid) },
                readAction: { _ in },
                favoriteActions: actions,
                selection: GalleryListSelection(
                    isActive: true,
                    selectedIDs: ["5003"],
                    toggle: { toggled.append($0) },
                    start: { _ in }
                )
            )
            .environment(\.dynamicTypeSize, typeSize)
            .environment(\.locale, Locale(identifier: "en_US"))

            try AccessibilityElements.read(of: view, size: Self.listSize) { elements in
                for gallery in galleries {
                    let identifier = AccessibilityIdentifiers.galleryListItem(id: gallery.id)
                    let items = elements.filter({ AccessibilityElements.identifier(of: $0) == identifier })
                    #expect(items.count == 1)
                    let item = try #require(items.first)
                    #expect(item.accessibilityTraits.contains(.button))
                    #expect(item.accessibilityTraits.contains(.selected) == (gallery.gid == "5003"))
                    #expect((item.accessibilityCustomActions ?? []).isEmpty)
                    #expect(item.accessibilityActivate())
                }
            }
        }

        #expect(toggled == ["5003", "5004"])
        #expect(opened.isEmpty)
    }

    @Observable
    final class SearchModel {
        var isSelecting = false
        var text = "query"
    }

    /// The page behind the field. It is no scroll view, so the drawer field shows at rest, as it does over Favorites'
    /// loading, empty and error states; over a loaded list it starts collapsed until the reader pulls down.
    private struct PageContent: UIViewRepresentable {
        let onMake: (UIView) -> Void

        func makeUIView(context: UIViewRepresentableContext<Self>) -> UIView {
            let view = UIView()
            onMake(view)
            return view
        }

        func updateUIView(_ uiView: UIView, context: UIViewRepresentableContext<Self>) {}
    }

    private struct SearchHost<Content: View>: View {
        @Bindable var model: SearchModel
        var onSubmit: () -> Void = {}
        var suggestion: String?
        @ViewBuilder let content: Content
        @State private var returnsSearchExpanded = false

        var body: some View {
            NavigationStack {
                content
                    .selectionListTop(isSearchHidden: model.isSelecting, returnsSearchExpanded: $returnsSearchExpanded)
                    .selectionSearchable(
                        text: $model.text,
                        isSelecting: model.isSelecting,
                        isHidden: model.isSelecting,
                        isExpanded: returnsSearchExpanded
                    )
                    // After the search field, as Favorites has them.
                    .searchSuggestions {
                        if let suggestion {
                            Button(suggestion) {}
                        }
                    }
                    .onSubmit(of: .search, onSubmit)
                    // The compact Library's bar: the source menu, and the selection's title while selecting.
                    .modifier(LibraryNavigationTitle(
                        title: "Title",
                        menu: LibraryTitleMenu(
                            selection: .constant(.favorites(-1)), favoritesIndex: -1, downloadFilter: .all
                        ),
                        selectionTitle: model.isSelecting ? LocalizedStringResource.RLocalizable.favorites : nil
                    ))
            }
        }
    }

    /// The text of every search field a user can see under `view`: on screen with a size, and neither it nor anything
    /// around it hidden or faded out. A field that only stays behind in the bar does not count.
    private static func visibleSearchTexts(under view: UIView) -> [String?] {
        if view.isHidden || view.alpha < 0.01 {
            return []
        }
        guard let field = view as? UISearchTextField else {
            return view.subviews.flatMap({ visibleSearchTexts(under: $0) })
        }
        guard let window = field.window else { return [] }
        // What is left of the field after every clipping ancestor: a collapsed drawer leaves nothing.
        var shown = field.convert(field.bounds, to: window).intersection(window.bounds)
        var ancestor = field.superview
        while let current = ancestor {
            if current.clipsToBounds {
                shown = shown.intersection(current.convert(current.bounds, to: window))
            }
            ancestor = current.superview
        }
        return shown.width > 1 && shown.height > 1 ? [field.text] : []
    }

    private static func scrollView(under view: UIView) -> UIScrollView? {
        (view as? UIScrollView) ?? view.subviews.lazy.compactMap({ scrollView(under: $0) }).first
    }

    /// The search field the page has in its navigation bar, on screen or collapsed under the bar.
    private static func searchController(under controller: UIViewController) -> UISearchController? {
        controller.navigationItem.searchController
            ?? controller.children.lazy.compactMap({ searchController(under: $0) }).first
    }

    @Test
    func hidingTheSearchFieldKeepsTheQueryAndThePage() throws {
        let model = SearchModel()
        var contentMadeCount = 0
        let host = SearchHost(model: model) {
            PageContent(onMake: { _ in contentMadeCount += 1 })
        }

        try withIsolatedStorage {
            try HostedView.withRoot(of: host, size: CGSize(width: 402, height: 700)) { root in
                let window = try #require(root.window)
                #expect(window.traitCollection.horizontalSizeClass == .compact)
                // The field is on screen first, or its absence later would prove nothing.
                try #require(Self.visibleSearchTexts(under: window) == ["query"])

                model.isSelecting = true
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
                #expect(Self.visibleSearchTexts(under: window).isEmpty)
                #expect(model.text == "query")
                #expect(contentMadeCount == 1)

                model.isSelecting = false
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
                #expect(Self.visibleSearchTexts(under: window) == ["query"])
                #expect(model.text == "query")
                #expect(contentMadeCount == 1)
            }
        }
    }

    private static func navigationBar(under view: UIView) -> UINavigationBar? {
        (view as? UINavigationBar) ?? view.subviews.lazy.compactMap({ navigationBar(under: $0) }).first
    }

    /// Where the reader sees the top of the row, whatever the list calls its offset.
    private static func windowTop(of row: IndexPath, in list: UICollectionView) throws -> CGFloat {
        let cell = try #require(list.cellForItem(at: row))
        return cell.convert(cell.bounds, to: nil).minY
    }

    @Test
    func hidingTheSearchFieldKeepsTheScrolledList() throws {
        let model = SearchModel()
        let host = SearchHost(model: model) {
            List(0..<60, id: \.self) { row in
                Text(verbatim: "Row \(row)")
            }
        }

        try withIsolatedStorage {
            try HostedView.withRoot(of: host, size: CGSize(width: 402, height: 700)) { root in
                let controller = try #require(root.window?.rootViewController)
                let list = try #require(Self.scrollView(under: root) as? UICollectionView)
                list.setContentOffset(CGPoint(x: 0, y: 400), animated: false)
                // The bar settles over the scrolled list after this, and moves the offset as it does.
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
                #expect(list.contentOffset.y > 300)
                #expect(Self.searchController(under: controller) != nil)
                // A row from the middle of the screen, clear of the bar.
                let visibleRows = list.indexPathsForVisibleItems.sorted()
                let row = try #require(visibleRows.dropFirst(visibleRows.count / 2).first)
                let top = try Self.windowTop(of: row, in: list)

                for isSelecting in [true, false] {
                    model.isSelecting = isSelecting
                    RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
                    #expect((Self.searchController(under: controller) == nil) == isSelecting)
                    #expect(Self.scrollView(under: root) === list)
                    let newTop = try Self.windowTop(of: row, in: list)
                    #expect(abs(newTop - top) <= 1)
                    #expect(model.text == "query")
                }
            }
        }
    }

    /// A page resting at its top gets its search field back open, so it looks as it did before select mode. Left
    /// alone, the returning field arrives collapsed and the first row rests under the bar.
    @Test(arguments: [false, true])
    func aPageAtItsTopGetsItsOpenSearchFieldBack(isGrid: Bool) async throws {
        let model = SearchModel()
        var tile: UIView?
        let host = SearchHost(model: model) {
            if isGrid {
                ScrollView {
                    PageContent(onMake: { tile = $0 })
                        .frame(height: 1200)
                }
            } else {
                List(0..<60, id: \.self) { row in
                    Text(verbatim: "Row \(row)")
                }
            }
        }

        try await withIsolatedAppStorage(named: "GallerySelectionCellTests") { _ in
            try await HostedView.withRoot(of: host, size: CGSize(width: 402, height: 700)) { root in
                let window = try #require(root.window)
                let list = try #require(Self.scrollView(under: root))
                @MainActor func firstTop() throws -> CGFloat {
                    if let collection = list as? UICollectionView {
                        return try Self.windowTop(of: IndexPath(item: 0, section: 0), in: collection)
                    }
                    let first = try #require(tile)
                    return first.convert(first.bounds, to: nil).minY
                }
                // Pulled past its top and back, as a reader's pull leaves it: the field is open.
                list.setContentOffset(CGPoint(x: 0, y: -list.adjustedContentInset.top - 400), animated: false)
                window.layoutIfNeeded()
                list.setContentOffset(CGPoint(x: 0, y: -list.adjustedContentInset.top), animated: false)
                try await Task.sleep(for: .seconds(1))
                try #require(Self.visibleSearchTexts(under: window) == ["query"])
                let top = try firstTop()

                model.isSelecting = true
                try await Task.sleep(for: .seconds(1))
                #expect(Self.visibleSearchTexts(under: window).isEmpty)

                model.isSelecting = false
                try await Task.sleep(for: .seconds(1))
                #expect(Self.visibleSearchTexts(under: window) == ["query"])
                // The system's field differs by a few points of height between its states.
                let newTop = try firstTop()
                #expect(abs(newTop - top) <= 4)

                // And it collapses under a scroll again.
                list.setContentOffset(CGPoint(x: 0, y: 300), animated: false)
                try await Task.sleep(for: .seconds(1))
                #expect(Self.visibleSearchTexts(under: window).isEmpty)
            }
        }
    }

    /// The system shows suggestions where the searchable view is, so a field's view behind the page would hide them.
    @Test
    func searchSuggestionsShowOverThePage() async throws {
        let host = SearchHost(model: SearchModel(), suggestion: "Suggested tag") {
            List(0..<60, id: \.self) { row in
                Text(verbatim: "Row \(row)")
            }
        }

        try await withIsolatedAppStorage(named: "GallerySelectionCellTests") { _ in
            try await HostedView.withRoot(of: host, size: CGSize(width: 402, height: 700)) { root in
                let window = try #require(root.window)
                let controller = try #require(window.rootViewController)
                let list = try #require(Self.scrollView(under: root))
                let field = try #require(Self.searchController(under: controller)).searchBar.searchTextField
                // As a tap on the field does.
                #expect(field.becomeFirstResponder())
                defer { field.resignFirstResponder() }
                try await Task.sleep(for: .seconds(1.5))

                let element = try #require(
                    AccessibilityElements.elements(under: window)
                        .first(where: { $0.accessibilityLabel == "Suggested tag" })
                )
                let frame = window.convert(element.accessibilityFrame, from: window.screen.coordinateSpace)
                let touched = try #require(window.hitTest(CGPoint(x: frame.midX, y: frame.midY), with: nil))
                #expect(!touched.isDescendant(of: list))
            }
        }
    }

    /// The board starts the first card, and the grid's first tile, 10 pt below the bar of select mode.
    @Test(arguments: [false, true])
    func withoutTheSearchFieldThePageStartsTenPointsUnderTheBar(isGrid: Bool) throws {
        let model = SearchModel()
        var tile: UIView?
        let host = SearchHost(model: model) {
            if isGrid {
                // As the grid is built: a scroll view with nothing above its first tile.
                ScrollView {
                    PageContent(onMake: { tile = $0 })
                        .frame(height: 1200)
                }
            } else {
                List(0..<60, id: \.self) { row in
                    Text(verbatim: "Row \(row)")
                }
            }
        }

        try withIsolatedStorage {
            try HostedView.withRoot(of: host, size: CGSize(width: 402, height: 700)) { root in
                model.isSelecting = true
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))

                let window = try #require(root.window)
                let bar = try #require(Self.navigationBar(under: window))
                let first: UIView
                if isGrid {
                    first = try #require(tile)
                } else {
                    let list = try #require(Self.scrollView(under: root) as? UICollectionView)
                    first = try #require(list.cellForItem(at: IndexPath(item: 0, section: 0)))
                }
                let gap = first.convert(first.bounds, to: nil).minY - bar.convert(bar.bounds, to: nil).maxY
                #expect(abs(gap - 10) <= 1)
            }
        }
    }

    @Test
    func submittingTheSearchReachesThePage() throws {
        var submitCount = 0
        let host = SearchHost(model: SearchModel(), onSubmit: { submitCount += 1 }) {
            PageContent(onMake: { _ in })
        }

        try withIsolatedStorage {
            try HostedView.withRoot(of: host, size: CGSize(width: 402, height: 700)) { root in
                let controller = try #require(root.window?.rootViewController)
                let searchBar = try #require(Self.searchController(under: controller)).searchBar
                // What the keyboard's Search key sends; SwiftUI submits on it.
                searchBar.searchTextField.sendActions(for: .primaryActionTriggered)
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
                #expect(submitCount == 1)
            }
        }
    }
}
