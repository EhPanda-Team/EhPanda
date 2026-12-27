import AppComponents
import AppModels
import Foundation
import GalleryListComponents
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct FilteredEmptyStateTests {
    private static let hostSize = CGSize(width: 402, height: 700)
    private static let footerSize = CGSize(width: 402, height: 240)
    private static let englishLocale = Locale(identifier: "en_US")
    private static let title = "No Visible Galleries"
    private static let moreAvailable = "Your active filters hid all galleries on the pages checked so far. "
        + "Load more to check additional pages."
    private static let endOfList = "Your active filters hid all galleries across every available page in this list."
    private static let footnote = "Recent pages had no visible galleries after filtering."

    private final class Taps {
        var fetch = 0
        var loadMore = 0
        var retry = 0
    }

    private static func list(
        loadingState: LoadingState = .idle,
        filteredEmptyState: FilteredEmptyKind?,
        taps: Taps
    ) -> some View {
        GalleryList(
            displayMode: .row,
            galleries: [],
            pageNumber: nil,
            loadingState: loadingState,
            footerLoadingState: .idle,
            fetchAction: { taps.fetch += 1 },
            filteredEmptyState: filteredEmptyState,
            loadMoreAction: { taps.loadMore += 1 }
        )
        .environment(\.dynamicTypeSize, .large)
        .environment(\.locale, englishLocale)
    }

    private static func footer(loadingState: LoadingState, taps: Taps) -> some View {
        FetchMoreFooter(
            loadingState: loadingState,
            isSkipCapped: true,
            retryAction: { taps.retry += 1 },
            loadMoreAction: { taps.loadMore += 1 }
        )
        .environment(\.dynamicTypeSize, .large)
        .environment(\.locale, englishLocale)
    }

    private static func buttons(named label: String, in elements: [NSObject]) -> [NSObject] {
        elements.filter({ $0.accessibilityLabel == label && $0.accessibilityTraits.contains(.button) })
    }

    @Test
    func anEndOfListListShowsTheFilteredEmptyViewWithReloadInsteadOfNotFound() throws {
        let taps = Taps()
        let view = Self.list(filteredEmptyState: .endOfList, taps: taps)
        try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
            let heading = try #require(elements.first(where: { $0.accessibilityLabel == Self.title }))
            #expect(heading.accessibilityTraits.contains(.header))
            #expect(elements.contains(where: { $0.accessibilityLabel == Self.endOfList }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == Self.moreAvailable }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Load More" }))
            #expect(!elements.contains(where: { $0.accessibilityLabel?.contains("Not Found") == true }))
            let buttons = Self.buttons(named: "Reload", in: elements)
            #expect(buttons.count == 1)
            let reload = try #require(buttons.first)
            #expect(reload.accessibilityTraits.contains(.button))
            #expect(reload.accessibilityActivate())
        }
        #expect(taps.fetch == 1)
        #expect(taps.loadMore == 0)
    }

    @Test
    func aMoreAvailableListShowsLoadMoreThatContinuesLoading() throws {
        let taps = Taps()
        let view = Self.list(filteredEmptyState: .moreAvailable, taps: taps)
        try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
            #expect(elements.contains(where: { $0.accessibilityLabel == Self.title }))
            #expect(elements.contains(where: { $0.accessibilityLabel == Self.moreAvailable }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == Self.endOfList }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Reload" }))
            let loadMore = try #require(Self.buttons(named: "Load More", in: elements).first)
            #expect(loadMore.accessibilityActivate())
        }
        #expect(taps.loadMore == 1)
        #expect(taps.fetch == 0)
    }

    @Test
    func aListTheSiteReturnedEmptyKeepsNotFound() throws {
        let view = Self.list(loadingState: .failed(.notFound), filteredEmptyState: nil, taps: Taps())
        try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
            #expect(elements.contains(where: { $0.accessibilityLabel?.contains("Not Found") == true }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == Self.title }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Load More" }))
        }
    }

    /// A list the site has no page for is not an empty list, and has no gallery address to check (#493).
    @Test
    func aListTheSiteDoesNotHaveSaysToTryAgainLater() throws {
        let taps = Taps()
        let view = Self.list(loadingState: .failed(.listNotFound), filteredEmptyState: nil, taps: taps)
        try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
            let labels = elements.compactMap(\.accessibilityLabel)
            #expect(labels.contains(where: { $0.contains("Not Found") }))
            #expect(labels.contains("This list isn’t available right now. Try again later."))
            #expect(!labels.contains("There seems to be nothing here."))
            let retry = try #require(Self.buttons(named: "Retry", in: elements).first)
            #expect(retry.accessibilityActivate())
        }
        #expect(taps.fetch == 1)
    }

    @Test(arguments: [FilteredEmptyKind.moreAvailable, .endOfList])
    func voiceOverReadsTheHeadingThenTheDescriptionThenTheButton(kind: FilteredEmptyKind) throws {
        let view = Self.list(filteredEmptyState: kind, taps: Taps())
        let description = kind == .moreAvailable ? Self.moreAvailable : Self.endOfList
        let button = kind == .moreAvailable ? "Load More" : "Reload"
        try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
            let labels = elements.compactMap(\.accessibilityLabel)
            let headingIndex = try #require(labels.firstIndex(of: Self.title))
            let descriptionIndex = try #require(labels.firstIndex(of: description))
            let buttonIndex = try #require(labels.firstIndex(of: button))
            #expect(headingIndex < descriptionIndex)
            #expect(descriptionIndex < buttonIndex)
        }
    }

    @Test
    func aSkipCappedFooterIsOneLoadMoreButtonWithItsNoteAsTheHint() throws {
        let taps = Taps()
        let view = Self.footer(loadingState: .idle, taps: taps)
        try AccessibilityElements.read(of: view, size: Self.footerSize) { elements in
            let buttons = Self.buttons(named: "Load More", in: elements)
            #expect(buttons.count == 1)
            let loadMore = try #require(buttons.first)
            #expect(loadMore.accessibilityTraits.contains(.button))
            #expect(loadMore.accessibilityHint == Self.footnote)
            #expect(!elements.contains(where: { $0.accessibilityLabel == Self.footnote }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Retry" }))
            #expect(loadMore.accessibilityActivate())
        }
        #expect(taps.loadMore == 1)
        #expect(taps.retry == 0)
    }

    @Test
    func aSkipCappedFooterThatIsLoadingShowsTheLoadingStateInsteadOfLoadMore() throws {
        let view = Self.footer(loadingState: .loading, taps: Taps())
        try AccessibilityElements.read(of: view, size: Self.footerSize) { elements in
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Load More" }))
            #expect(!elements.contains(where: { $0.accessibilityHint == Self.footnote }))
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Retry" }))
        }
    }

    @Test
    func aSkipCappedFooterThatFailedKeepsTheRetrySymbol() throws {
        let taps = Taps()
        let view = Self.footer(loadingState: .failed(.networkingFailed), taps: taps)
        try AccessibilityElements.read(of: view, size: Self.footerSize) { elements in
            #expect(!elements.contains(where: { $0.accessibilityLabel == "Load More" }))
            let retry = try #require(Self.buttons(named: "Retry", in: elements).first)
            #expect(retry.accessibilityActivate())
        }
        #expect(taps.retry == 1)
        #expect(taps.loadMore == 0)
    }
}
