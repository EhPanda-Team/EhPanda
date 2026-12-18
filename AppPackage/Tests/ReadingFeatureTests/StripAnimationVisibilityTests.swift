import CoreGraphics
@testable import ReadingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct StripAnimationVisibilityTests {
    private typealias Visibility = StripAnimationVisibility
    private typealias PageSpan = StripAnimationVisibility.PageSpan

    @Test
    func shortFirstPageAtTopEdgeAnimatesAlongsideActiveSecondPage() {
        let spans = [
            PageSpan(page: 1, minY: 0, maxY: 80),
            PageSpan(page: 2, minY: 80, maxY: 1_280),
            PageSpan(page: 3, minY: 1_280, maxY: 2_480)
        ]
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 0,
            viewportMaxY: 850,
            contentHeight: 2_480,
            firstPage: 1,
            lastPage: 3,
            activePage: 2
        )
        #expect(result == [1, 2])
    }

    @Test
    func shortFirstPagePartiallyClippedAtTopEdgeStillQualifiesWithinTolerance() {
        let spans = [
            PageSpan(page: 1, minY: 0, maxY: 6),
            PageSpan(page: 2, minY: 6, maxY: 1_206)
        ]
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 4,
            viewportMaxY: 854,
            contentHeight: 2_400,
            firstPage: 1,
            lastPage: 4,
            activePage: 2
        )
        #expect(result == [1, 2])
    }

    @Test
    func shortLastPageAtBottomEdgeAnimatesAlongsideActivePreviousPage() {
        let spans = [
            PageSpan(page: 9, minY: 1_200, maxY: 2_400),
            PageSpan(page: 10, minY: 2_400, maxY: 2_480)
        ]
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 1_630,
            viewportMaxY: 2_480,
            contentHeight: 2_480,
            firstPage: 1,
            lastPage: 10,
            activePage: 9
        )
        #expect(result == [9, 10])
    }

    @Test
    func shortFirstPageStopsAnimatingOnceScrolledMostlyOffScreen() {
        let spans = [
            PageSpan(page: 1, minY: 0, maxY: 80),
            PageSpan(page: 2, minY: 80, maxY: 1_280)
        ]
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 60,
            viewportMaxY: 910,
            contentHeight: 2_480,
            firstPage: 1,
            lastPage: 4,
            activePage: 2
        )
        #expect(result == [2])
    }

    @Test
    func normalMiddlePageAnimatesOnlyActivePageWhenNeighborsBarelyPeek() {
        let spans = [
            PageSpan(page: 4, minY: 3_600, maxY: 4_800),
            PageSpan(page: 5, minY: 4_800, maxY: 6_000),
            PageSpan(page: 6, minY: 6_000, maxY: 7_200)
        ]
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 4_650,
            viewportMaxY: 5_500,
            contentHeight: 12_000,
            firstPage: 1,
            lastPage: 10,
            activePage: 5
        )
        #expect(result == [5])
    }

    @Test
    func veryTallActiveMiddlePageAlwaysAnimatesEvenBelowHalfVisible() {
        let spans = [
            PageSpan(page: 5, minY: 2_000, maxY: 4_400)
        ]
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 2_500,
            viewportMaxY: 3_350,
            contentHeight: 10_000,
            firstPage: 1,
            lastPage: 10,
            activePage: 5
        )
        #expect(result == [5])
    }

    @Test
    func concurrencyCapLimitsMidGalleryShortPagesToThreeNearestActive() {
        let spans = (3...8).map { page in
            let start = CGFloat(page - 3) * 120 + 1_000
            return PageSpan(page: page, minY: start, maxY: start + 120)
        }
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 950,
            viewportMaxY: 1_800,
            contentHeight: 3_000,
            firstPage: 1,
            lastPage: 20,
            activePage: 5
        )
        #expect(result == [4, 5, 6])
        #expect(result.count == 3)
    }

    @Test
    func concurrencyCapAtTopEdgePreservesFirstPageAndActivePage() {
        let spans = (1...4).map { page in
            let start = CGFloat(page - 1) * 100
            return PageSpan(page: page, minY: start, maxY: start + 100)
        }
        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 0,
            viewportMaxY: 850,
            contentHeight: 2_000,
            firstPage: 1,
            lastPage: 20,
            activePage: 4
        )
        #expect(result == [1, 3, 4])
    }

    @Test
    func wholeShortGalleryFitsInViewportAnimatesBothEdgePages() {
        let spans = [
            PageSpan(page: 1, minY: 0, maxY: 150),
            PageSpan(page: 2, minY: 150, maxY: 300)
        ]
        let edges = Visibility.edges(visibleMinY: 0, visibleMaxY: 850, contentHeight: 300)
        #expect(edges.isAtTop)
        #expect(edges.isAtBottom)

        let result = Visibility.animatablePages(
            pageSpans: spans,
            viewportMinY: 0,
            viewportMaxY: 850,
            contentHeight: 300,
            firstPage: 1,
            lastPage: 2,
            activePage: 1
        )
        #expect(result == [1, 2])
    }

    @Test
    func zeroHeightPageAndZeroHeightViewportGuardsReturnSafeResults() {
        let zeroPage = Visibility.visibleFraction(pageMinY: 10, pageMaxY: 10, viewportMinY: 0, viewportMaxY: 100)
        let invertedPage = Visibility.visibleFraction(pageMinY: 50, pageMaxY: 10, viewportMinY: 0, viewportMaxY: 100)
        let zeroViewport = Visibility.visibleFraction(pageMinY: 0, pageMaxY: 100, viewportMinY: 20, viewportMaxY: 20)
        let invertedViewport = Visibility.visibleFraction(
            pageMinY: 0, pageMaxY: 100, viewportMinY: 80, viewportMaxY: 20
        )
        #expect(zeroPage == 0)
        #expect(invertedPage == 0)
        #expect(zeroViewport == 0)
        #expect(invertedViewport == 0)
        #expect(!zeroPage.isNaN && !zeroPage.isInfinite)
        #expect(!invertedPage.isNaN && !invertedPage.isInfinite)
        #expect(!zeroViewport.isNaN && !zeroViewport.isInfinite)
        #expect(!invertedViewport.isNaN && !invertedViewport.isInfinite)

        let zeroFirstSpans = [
            PageSpan(page: 1, minY: 0, maxY: 0),
            PageSpan(page: 2, minY: 0, maxY: 1_200)
        ]
        let zeroFirstResult = Visibility.animatablePages(
            pageSpans: zeroFirstSpans,
            viewportMinY: 0,
            viewportMaxY: 850,
            contentHeight: 1_200,
            firstPage: 1,
            lastPage: 2,
            activePage: 2
        )
        #expect(zeroFirstResult == [2])

        #expect(Visibility.edges(visibleMinY: 0, visibleMaxY: 0, contentHeight: 500) == .none)
        #expect(Visibility.edges(visibleMinY: 0, visibleMaxY: 500, contentHeight: 0) == .none)

        let zeroViewportActive = Visibility.animatablePages(
            pageSpans: [PageSpan(page: 1, minY: 0, maxY: 100)],
            viewportMinY: 0,
            viewportMaxY: 0,
            contentHeight: 100,
            firstPage: 1,
            lastPage: 1,
            activePage: 1
        )
        #expect(zeroViewportActive == [1])

        let zeroViewportNoActive = Visibility.animatablePages(
            pageSpans: [PageSpan(page: 1, minY: 0, maxY: 100)],
            viewportMinY: 0,
            viewportMaxY: 0,
            contentHeight: 100,
            firstPage: 1,
            lastPage: 1,
            activePage: nil
        )
        #expect(zeroViewportNoActive.isEmpty)

        let zeroCap = Visibility.animatablePages(
            visiblePages: [1, 2],
            firstPage: 1,
            lastPage: 2,
            activePage: 1,
            edges: .init(isAtTop: true, isAtBottom: true),
            maxConcurrent: 0
        )
        #expect(zeroCap.isEmpty)
    }
}
