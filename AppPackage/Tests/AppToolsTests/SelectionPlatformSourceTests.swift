import CustomDump
import Foundation
import Testing

/// D-01: macOS gets no control that enters, shows or leaves select mode.
///
/// The tests run on iOS, so the macOS code of the pages is read from source: ``PointerHoverScanner`` blanks comments,
/// strings and every `#if` branch macOS does not compile, and what is left must name no select control. The same files
/// read for iOS must name them all, so a reading that lost the code cannot pass.
@Suite
struct SelectionPlatformSourceTests {
    private static let listModule = "AppPackage/Sources/GalleryListComponents"
    private static let favoritesView = "AppPackage/Sources/FavoritesFeature/FavoritesView.swift"
    private static let downloadsModule = "AppPackage/Sources/DownloadsFeature"
    private static let downloadsView = "\(downloadsModule)/DownloadsView.swift"
    private static let downloadItem = "\(downloadsModule)/DownloadGalleryItem.swift"
    private static let pageFiles = [
        favoritesView,
        downloadsView,
        downloadItem,
        "\(downloadsModule)/DownloadsView+Subviews.swift",
        "\(listModule)/GalleryList.swift",
        "\(listModule)/GalleryGridTile.swift",
        "\(listModule)/Cells/GalleryDetailCell.swift",
        "\(listModule)/Cells/GalleryThumbnailCell.swift"
    ]
    private static let selectionNames = [
        "selectTapped", "role: .confirm", "SelectionBarContent", "SelectionToolbar", "SelectionBadge"
    ]

    private static func files() throws -> [String] {
        let directory = try RepositoryWalk.repositoryRoot().appending(path: "\(listModule)/Selection")
        let selectionFiles = try FileManager.default
            .contentsOfDirectory(atPath: directory.path(percentEncoded: false))
            .filter({ $0.hasSuffix(".swift") })
            .map({ "\(listModule)/Selection/\($0)" })
        try #require(selectionFiles.isEmpty == false)
        return pageFiles + selectionFiles.sorted()
    }

    private static func source(_ path: String, platform: PointerHoverScanner.Platform) throws -> String {
        let url = try RepositoryWalk.repositoryRoot().appending(path: path)
        return PointerHoverScanner.preprocessed(try String(contentsOf: url, encoding: .utf8), platform: platform)
    }

    @Test
    func theMacSourceNamesNoSelectControl() throws {
        for file in try Self.files() {
            let source = try Self.source(file, platform: .macOS)
            let found = Self.selectionNames.filter({ source.contains($0) })
            expectNoDifference(found, [], "\(file) holds a select control in code macOS compiles.")
        }
    }

    @Test
    func theSameFilesNameEveryOneForIOS() throws {
        let source = try Self.files().map({ try Self.source($0, platform: .iOS) }).joined()

        expectNoDifference(Self.selectionNames.filter({ source.contains($0) }), Self.selectionNames)
    }

    /// D-04: the action row's type stops at Extra Large, so its controls offer the Large Content Viewer. A hosted
    /// window showed no sign of it, so the source is read here and the long press is checked live.
    @Test
    func theRowsControlOffersTheLargeContentViewer() throws {
        let source = try Self.source("\(Self.listModule)/Selection/SelectionToolbar.swift", platform: .iOS)
        let parts = source.components(separatedBy: "struct SelectionToolbarButton")
        try #require(parts.count == 2)

        #expect(parts[1].contains(".accessibilityShowsLargeContentViewer {"))
    }

    /// The category menu, the sort menu, Seek to Date and Quick Search, and nothing else.
    @Test
    func theMacToolbarOfFavoritesHoldsItsFourControls() throws {
        let source = try Self.source(Self.favoritesView, platform: .macOS)

        let items = source.components(separatedBy: "ToolbarItem(").dropFirst()
        let controls = ["setFavoritesIndex", "sortOrderPicker(", "DateSeekButton(", "QuickSearchButton {"]
        try #require(items.count == controls.count)
        for (item, control) in zip(items, controls) {
            #expect(item.contains(control), "A macOS bar item no longer holds \(control).")
        }
        for other in ["ToolbarItemGroup", "PlatformToolbarOverflowMenu", "SelectGalleriesMenuSection"] {
            #expect(source.contains(other) == false, "The macOS toolbar of Favorites holds \(other).")
        }
    }

    /// The Filters menu, and nothing else.
    @Test
    func theMacToolbarOfDownloadsHoldsOnlyTheFiltersMenu() throws {
        let source = try Self.source(Self.downloadsView, platform: .macOS)

        let groups = source.components(separatedBy: "ToolbarItemGroup(").dropFirst()
        try #require(groups.count == 1)
        #expect(groups.joined().contains("$store.folderFilter"))
        for other in [
            "ToolbarItem(", "GalleryLayoutPicker", "PlatformToolbarOverflowMenu", "SelectGalleriesMenuSection"
        ] {
            #expect(source.contains(other) == false, "The macOS toolbar of Downloads holds \(other).")
        }
    }

    /// G-20 adds `Select` to a download's menu and VoiceOver actions on iPhone and iPad only.
    @Test
    func theMacMenuOfADownloadOffersNoSelect() throws {
        let macSource = try Self.source(Self.downloadItem, platform: .macOS)
        let iosSource = try Self.source(Self.downloadItem, platform: .iOS)

        #expect(macSource.contains("selectGalleryTapped") == false)
        #expect(iosSource.contains("selectGalleryTapped"))
    }
}
