public import SwiftUI

/// Distinguishes simultaneously mounted surfaces that can present the same gallery so matched transition source
/// identifiers never collide inside a shared `@Namespace`.
public enum GalleryHeroScope: Hashable, Sendable {
    case homeCarousel(slot: Int)
    case homeFrontPage
    case homeToplist(Int)
    case galleryList(String)
    case searchResults
    case detailSearch
    case favorites
    case downloads
    case history
    case recentGallery
}

/// Scoped value-type hero transition identifier for gallery card, row, and tile origins.
public struct GalleryHeroID: Hashable, Sendable {
    public let scope: GalleryHeroScope
    public let gid: String

    public init(scope: GalleryHeroScope, gid: String) {
        self.scope = scope
        self.gid = gid
    }
}

/// Scoped value-type hero transition identifier for reader presentation origins.
public enum ReaderHeroID: Hashable, Sendable {
    case headerCover(gid: String)
    case listCover(scope: GalleryHeroScope, gid: String)
    case previewPage(gid: String, page: Int)
}

extension EnvironmentValues {
    /// Shared namespace linking gallery browsing cards/rows/tiles to presented Gallery Detail destinations.
    @Entry public var galleryHeroNamespace: Namespace.ID?
    /// Shared namespace linking Gallery Detail covers, list covers, and preview thumbnails to the Reader.
    @Entry public var readerHeroNamespace: Namespace.ID?
    /// Main-actor registry tracking currently mounted hero transition sources for off-screen and updated-page fallback.
    @Entry public var heroMountedRegistry: HeroMountedSourceRegistry?
}
