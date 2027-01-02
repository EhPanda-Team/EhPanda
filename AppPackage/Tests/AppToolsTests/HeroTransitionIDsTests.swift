import AppTools
import Testing

struct HeroTransitionIDsTests {
    @Test
    func galleryHeroIDsAreScopedAcrossSimultaneousSurfaces() {
        let gid = "123456"
        let scopedIDs: [GalleryHeroID] = [
            GalleryHeroID(scope: .homeCarousel(slot: 0), gid: gid),
            GalleryHeroID(scope: .homeCarousel(slot: 1), gid: gid),
            GalleryHeroID(scope: .homeFrontPage, gid: gid),
            GalleryHeroID(scope: .homeToplist(0), gid: gid),
            GalleryHeroID(scope: .homeToplist(1), gid: gid),
            GalleryHeroID(scope: .galleryList("frontPage"), gid: gid),
            GalleryHeroID(scope: .galleryList("watched"), gid: gid),
            GalleryHeroID(scope: .searchResults, gid: gid),
            GalleryHeroID(scope: .detailSearch, gid: gid),
            GalleryHeroID(scope: .favorites, gid: gid),
            GalleryHeroID(scope: .downloads, gid: gid),
            GalleryHeroID(scope: .history, gid: gid),
            GalleryHeroID(scope: .recentGallery, gid: gid)
        ]

        #expect(Set(scopedIDs).count == scopedIDs.count)
        #expect(
            GalleryHeroID(scope: .homeCarousel(slot: 0), gid: gid)
                == GalleryHeroID(scope: .homeCarousel(slot: 0), gid: gid)
        )
        #expect(
            GalleryHeroID(scope: .homeCarousel(slot: 0), gid: gid)
                != GalleryHeroID(scope: .homeCarousel(slot: 0), gid: "654321")
        )
    }

    @Test
    func readerHeroIDsDistinguishOriginsAndPages() {
        let gid = "123456"
        let readerIDs: [ReaderHeroID] = [
            .headerCover(gid: gid),
            .listCover(scope: .homeFrontPage, gid: gid),
            .listCover(scope: .favorites, gid: gid),
            .previewPage(gid: gid, page: 1),
            .previewPage(gid: gid, page: 2)
        ]

        #expect(Set(readerIDs).count == readerIDs.count)
        #expect(ReaderHeroID.previewPage(gid: gid, page: 2) != ReaderHeroID.previewPage(gid: "654321", page: 2))
    }

    @MainActor
    @Test
    func mountedRegistryTracksAndResolvesGallerySources() {
        let registry = HeroMountedSourceRegistry()
        let heroID = GalleryHeroID(scope: .favorites, gid: "100")

        #expect(registry.isMounted(heroID) == false)
        #expect(registry.resolvedGallerySourceID(heroID) == nil)
        #expect(registry.resolvedGallerySourceID(nil) == nil)

        registry.setMounted(heroID, isMounted: true)
        #expect(registry.isMounted(heroID) == true)
        #expect(registry.resolvedGallerySourceID(heroID) == heroID)

        registry.setMounted(heroID, isMounted: false)
        #expect(registry.isMounted(heroID) == false)
        #expect(registry.resolvedGallerySourceID(heroID) == nil)
    }

    @MainActor
    @Test
    func mountedRegistryTargetsUpdatedPreviewPageWhenMounted() {
        let registry = HeroMountedSourceRegistry()
        let origin = ReaderHeroID.previewPage(gid: "1", page: 2)
        let updated = ReaderHeroID.previewPage(gid: "1", page: 5)

        registry.setMounted(origin, isMounted: true)
        registry.setMounted(updated, isMounted: true)

        #expect(registry.resolvedReaderSourceID(origin: origin, currentPage: 5) == updated)
    }

    @MainActor
    @Test
    func mountedRegistryFallsBackToOriginPreviewPageWhenUpdatedPageUnmounted() {
        let registry = HeroMountedSourceRegistry()
        let origin = ReaderHeroID.previewPage(gid: "1", page: 2)

        registry.setMounted(origin, isMounted: true)

        #expect(registry.resolvedReaderSourceID(origin: origin, currentPage: 5) == origin)
        #expect(registry.resolvedReaderSourceID(origin: origin, currentPage: nil) == origin)
    }

    @MainActor
    @Test
    func mountedRegistryReturnsNilWhenNeitherUpdatedNorOriginPreviewPageIsMounted() {
        let registry = HeroMountedSourceRegistry()
        let origin = ReaderHeroID.previewPage(gid: "1", page: 2)

        #expect(registry.resolvedReaderSourceID(origin: origin, currentPage: 5) == nil)
        #expect(registry.resolvedReaderSourceID(origin: nil, currentPage: 5) == nil)
    }

    @MainActor
    @Test
    func mountedRegistryResolvesHeaderAndListCoverSourcesOnlyWhileMounted() {
        let registry = HeroMountedSourceRegistry()
        let headerOrigin = ReaderHeroID.headerCover(gid: "42")
        let listOrigin = ReaderHeroID.listCover(scope: .history, gid: "42")

        #expect(registry.resolvedReaderSourceID(origin: headerOrigin, currentPage: 3) == nil)
        #expect(registry.resolvedReaderSourceID(origin: listOrigin, currentPage: 3) == nil)

        registry.setMounted(headerOrigin, isMounted: true)
        registry.setMounted(listOrigin, isMounted: true)

        #expect(registry.resolvedReaderSourceID(origin: headerOrigin, currentPage: 3) == headerOrigin)
        #expect(registry.resolvedReaderSourceID(origin: listOrigin, currentPage: 3) == listOrigin)

        registry.setMounted(headerOrigin, isMounted: false)
        #expect(registry.resolvedReaderSourceID(origin: headerOrigin, currentPage: 3) == nil)
    }
}
