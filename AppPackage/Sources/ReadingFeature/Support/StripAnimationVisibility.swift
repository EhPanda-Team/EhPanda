import CoreGraphics
import SwiftUI

/// Computes which pages in the vertical reader strip are eligible to animate concurrently.
enum StripAnimationVisibility {
    static let visibilityThreshold: CGFloat = 0.5
    static let edgeProximityTolerance: CGFloat = 4
    static let maxConcurrentPages: Int = 3

    struct ScrollEdges: Equatable, Sendable {
        let isAtTop: Bool
        let isAtBottom: Bool

        static let none = Self(isAtTop: false, isAtBottom: false)
    }

    struct PageSpan: Equatable, Sendable {
        let page: Int
        let minY: CGFloat
        let maxY: CGFloat

        var height: CGFloat { maxY - minY }
    }

    static func visibleFraction(
        pageMinY: CGFloat,
        pageMaxY: CGFloat,
        viewportMinY: CGFloat,
        viewportMaxY: CGFloat
    ) -> CGFloat {
        let pageHeight = pageMaxY - pageMinY
        let viewportHeight = viewportMaxY - viewportMinY
        guard pageHeight > 0, viewportHeight > 0 else { return 0 }
        let overlap = max(0, min(pageMaxY, viewportMaxY) - max(pageMinY, viewportMinY))
        return min(1, overlap / pageHeight)
    }

    static func edges(
        visibleMinY: CGFloat,
        visibleMaxY: CGFloat,
        contentHeight: CGFloat,
        tolerance: CGFloat = edgeProximityTolerance
    ) -> ScrollEdges {
        guard contentHeight > 0, visibleMaxY > visibleMinY else { return .none }
        return ScrollEdges(
            isAtTop: visibleMinY <= tolerance,
            isAtBottom: (contentHeight - visibleMaxY) <= tolerance
        )
    }

    static func edges(from geometry: ScrollGeometry) -> ScrollEdges {
        let visible = geometry.visibleRect
        return edges(
            visibleMinY: visible.minY,
            visibleMaxY: visible.maxY,
            contentHeight: geometry.contentSize.height
        )
    }

    static func animatablePages(
        visiblePages: [Int],
        firstPage: Int?,
        lastPage: Int?,
        activePage: Int?,
        edges: ScrollEdges,
        maxConcurrent: Int = maxConcurrentPages
    ) -> Set<Int> {
        guard maxConcurrent > 0 else { return [] }
        var selected = Set<Int>()
        func appendIfRoom(_ page: Int?) {
            guard let page, selected.count < maxConcurrent else { return }
            selected.insert(page)
        }

        appendIfRoom(activePage)
        if edges.isAtTop {
            appendIfRoom(firstPage)
        }
        if edges.isAtBottom {
            appendIfRoom(lastPage)
        }

        let sortedVisible: [Int]
        if let activePage {
            sortedVisible = Set(visiblePages).sorted { lhs, rhs in
                let lhsDistance = abs(lhs - activePage)
                let rhsDistance = abs(rhs - activePage)
                if lhsDistance != rhsDistance {
                    return lhsDistance < rhsDistance
                }
                return lhs < rhs
            }
        } else {
            sortedVisible = Set(visiblePages).sorted()
        }

        for page in sortedVisible {
            guard selected.count < maxConcurrent else { break }
            selected.insert(page)
        }
        return selected
    }

    static func animatablePages(
        pageSpans: [PageSpan],
        viewportMinY: CGFloat,
        viewportMaxY: CGFloat,
        contentHeight: CGFloat,
        firstPage: Int? = nil,
        lastPage: Int? = nil,
        activePage: Int? = nil,
        visibilityThreshold: CGFloat = visibilityThreshold,
        edgeTolerance: CGFloat = edgeProximityTolerance,
        maxConcurrent: Int = maxConcurrentPages
    ) -> Set<Int> {
        let scrollEdges = edges(
            visibleMinY: viewportMinY,
            visibleMaxY: viewportMaxY,
            contentHeight: contentHeight,
            tolerance: edgeTolerance
        )
        guard viewportMaxY > viewportMinY else {
            return animatablePages(
                visiblePages: [],
                firstPage: nil,
                lastPage: nil,
                activePage: activePage,
                edges: .none,
                maxConcurrent: maxConcurrent
            )
        }

        let validSpans = pageSpans.filter({ $0.height > 0 })
        let visiblePages = validSpans.compactMap { span -> Int? in
            let fraction = visibleFraction(
                pageMinY: span.minY,
                pageMaxY: span.maxY,
                viewportMinY: viewportMinY,
                viewportMaxY: viewportMaxY
            )
            return fraction >= visibilityThreshold ? span.page : nil
        }

        func eligibleEdgePage(_ page: Int?) -> Int? {
            guard let page else { return nil }
            let intersects = validSpans.contains { span in
                span.page == page && min(span.maxY, viewportMaxY) > max(span.minY, viewportMinY)
            }
            return intersects ? page : nil
        }

        return animatablePages(
            visiblePages: visiblePages,
            firstPage: eligibleEdgePage(firstPage),
            lastPage: eligibleEdgePage(lastPage),
            activePage: activePage,
            edges: scrollEdges,
            maxConcurrent: maxConcurrent
        )
    }
}
