public enum SiteListPageStep: Equatable, Sendable {
    case siteEmpty
    case settled
    case fetchNext
    case capped
    case ended
}

public enum FilteredEmptyKind: Equatable, Sendable {
    case moreAvailable
    case endOfList
}

public struct SiteListSkip: Equatable, Sendable {
    public static let maximumHiddenPages = 5

    public private(set) var consecutiveHiddenPages = 0
    public private(set) var isCapped = false

    public init() {}

    public mutating func reset() {
        consecutiveHiddenPages = 0
        isCapped = false
    }

    public mutating func firstPage(rawCount: Int, visibleCount: Int, pageNumber: PageNumber) -> SiteListPageStep {
        guard rawCount > 0 else { return .siteEmpty }
        reset()
        guard visibleCount == 0 else { return .settled }
        return countHiddenPage(hasNextPage: pageNumber.hasNextPage())
    }

    public mutating func nextPage(
        addedRawCount: Int,
        addedVisibleCount: Int,
        pageNumber: PageNumber,
        previous: PageNumber
    ) -> SiteListPageStep {
        guard addedRawCount > 0 else {
            return pageNumber.advances(from: previous) ? .fetchNext : .ended
        }
        guard addedVisibleCount == 0 else {
            reset()
            return .settled
        }
        return countHiddenPage(hasNextPage: pageNumber.advances(from: previous))
    }

    public static func filteredEmptyKind(
        hasRawGalleries: Bool,
        hasVisibleGalleries: Bool,
        isIdle: Bool,
        hasNextPage: Bool
    ) -> FilteredEmptyKind? {
        guard hasRawGalleries, !hasVisibleGalleries, isIdle else { return nil }
        return hasNextPage ? .moreAvailable : .endOfList
    }

    private mutating func countHiddenPage(hasNextPage: Bool) -> SiteListPageStep {
        guard hasNextPage else {
            isCapped = false
            return .ended
        }
        guard consecutiveHiddenPages < Self.maximumHiddenPages else {
            isCapped = true
            return .capped
        }
        consecutiveHiddenPages += 1
        return .fetchNext
    }
}
