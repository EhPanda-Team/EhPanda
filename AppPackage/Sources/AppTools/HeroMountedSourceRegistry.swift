public import Observation

/// Tracks currently mounted hero transition source identifiers on the main actor so interactive and programmatic
/// dismissals can re-target updated reader pages or fall back to non-zooming dismissal when a source scrolls off
/// screen or is removed.
@Observable
@MainActor
public final class HeroMountedSourceRegistry {
    private var mountedGalleryIDs = Set<GalleryHeroID>()
    private var mountedReaderIDs = Set<ReaderHeroID>()

    public init() {}

    /// Records whether a gallery hero transition source is currently mounted in the viewport.
    public func setMounted(_ id: GalleryHeroID, isMounted: Bool) {
        if isMounted {
            mountedGalleryIDs.insert(id)
        } else {
            mountedGalleryIDs.remove(id)
        }
    }

    /// Records whether a reader hero transition source is currently mounted in the viewport.
    public func setMounted(_ id: ReaderHeroID, isMounted: Bool) {
        if isMounted {
            mountedReaderIDs.insert(id)
        } else {
            mountedReaderIDs.remove(id)
        }
    }

    /// Returns whether the gallery hero transition source is currently mounted.
    public func isMounted(_ id: GalleryHeroID) -> Bool {
        mountedGalleryIDs.contains(id)
    }

    /// Returns whether the reader hero transition source is currently mounted.
    public func isMounted(_ id: ReaderHeroID) -> Bool {
        mountedReaderIDs.contains(id)
    }

    /// Resolves a gallery transition source identifier only while it remains mounted.
    public func resolvedGallerySourceID(_ id: GalleryHeroID?) -> GalleryHeroID? {
        guard let id, isMounted(id) else { return nil }
        return id
    }

    /// Resolves the reader dismissal target, preferring a mounted `currentPage` thumbnail when returning from a
    /// preview-originated reader session, falling back to `origin` while mounted, or returning `nil` otherwise.
    public func resolvedReaderSourceID(origin: ReaderHeroID?, currentPage: Int?) -> ReaderHeroID? {
        guard let origin else { return nil }
        switch origin {
        case .previewPage(let gid, _):
            if let currentPage {
                let updatedID = ReaderHeroID.previewPage(gid: gid, page: currentPage)
                if isMounted(updatedID) {
                    return updatedID
                }
            }
            return isMounted(origin) ? origin : nil
        case .headerCover, .listCover:
            return isMounted(origin) ? origin : nil
        }
    }
}
