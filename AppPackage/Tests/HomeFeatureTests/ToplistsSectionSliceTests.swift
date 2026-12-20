import AppModels
import Foundation
@testable import HomeFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct ToplistsSectionSliceTests {
    private static func galleries(_ count: Int) -> [Gallery] {
        (0..<count).map({ SiteFilterFixture.gallery("Gallery \($0)") })
    }

    @MainActor
    @Test(arguments: [(5, 3), (3, 3), (2, 2), (1, 1), (0, 0)])
    func theCompactSliceKeepsUpToThreeVisibleGalleries(count: Int, expected: Int) {
        let visible = Self.galleries(count)
        let slice = ToplistsSection.compactSlice(visible)
        #expect(slice == Array(visible.prefix(expected)))
    }

    @MainActor
    @Test
    func aPeriodThatNeverLoadedShowsPlaceholders() throws {
        let column = try #require(ToplistsSection.columnGalleries(index: 15, in: [:]))
        #expect(column.count == 6)
        #expect(column.allSatisfy({ $0.title == "......" }))
    }

    @MainActor
    @Test
    func aLoadedPeriodWithNoVisibleGalleryHidesItsColumn() {
        let visible = Self.galleries(2)
        let galleries: [Int: [Gallery]] = [15: [], 13: visible]
        #expect(ToplistsSection.columnGalleries(index: 15, in: galleries) == nil)
        #expect(ToplistsSection.columnGalleries(index: 13, in: galleries) == visible)
        #expect(ToplistsSection.columnGalleries(index: 12, in: galleries)?.first?.title == "......")
    }
}
