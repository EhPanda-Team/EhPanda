import Foundation
import Testing

struct SiteFilterExclusionSourceTests {
    private static let filterSymbols = ["siteFilterRules", "SiteListFilter"]
    private static let excludedDirectories = [
        "AppPackage/Sources/FavoritesFeature",
        "AppPackage/Sources/HomeFeature/History",
        "AppPackage/Sources/DownloadsFeature"
    ]
    private static let excludedFiles = ["AppPackage/Sources/SearchFeature/SearchRootReducer.swift"]
    private static let filteredFiles = [
        "AppPackage/Sources/SearchFeature/SearchReducer.swift",
        "AppPackage/Sources/GalleryFeature/GallerySearch/GallerySearchReducer.swift"
    ]

    private static func swiftFiles(in directory: URL) throws -> [URL] {
        let enumerator = try #require(FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
        return enumerator.compactMap({ $0 as? URL }).filter({ $0.pathExtension == "swift" })
    }

    private static func mentionsTheFilter(_ url: URL) throws -> Bool {
        let source = try String(contentsOf: url, encoding: .utf8)
        return filterSymbols.contains(where: { source.contains($0) })
    }

    @Test(arguments: excludedDirectories)
    func anExcludedFeatureNeverReadsTheFilter(directory: String) throws {
        let root = try RepositoryWalk.repositoryRoot()
        let files = try Self.swiftFiles(in: root.appending(path: directory))
        #expect(!files.isEmpty, "\(directory) holds no Swift file, so the scan would prove nothing.")
        for file in files {
            let path = RepositoryWalk.relativePath(of: file, under: root)
            #expect(try !Self.mentionsTheFilter(file), "\(path) reads the site list filter.")
        }
    }

    @Test(arguments: excludedFiles)
    func theRecentlyViewedSectionNeverReadsTheFilter(file: String) throws {
        let url = try RepositoryWalk.repositoryRoot().appending(path: file)
        #expect(try !Self.mentionsTheFilter(url), "\(file) reads the site list filter.")
    }

    @Test(arguments: filteredFiles)
    func theSearchListsReadTheFilter(file: String) throws {
        let url = try RepositoryWalk.repositoryRoot().appending(path: file)
        #expect(try Self.mentionsTheFilter(url), "\(file) no longer reads the site list filter.")
    }
}
