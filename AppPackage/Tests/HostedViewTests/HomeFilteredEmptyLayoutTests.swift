import AppModels
import ComposableArchitecture
import Foundation
@testable import HomeFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct HomeFilteredEmptyLayoutTests {
    private static let hostSize = CGSize(width: 402, height: 874)
    private static let title = "No Visible Galleries"
    private static let description = "Your active filters hid every gallery in Popular, Front Page, and Toplists."
    private static let more = "More"
    private static let loading = "Loading…"

    private static func gallery(_ identifier: String, uploader: String) -> Gallery {
        Gallery(
            gid: identifier, token: "a", title: "Home Gallery \(identifier)", rating: 4.5, tags: [],
            category: .doujinshi, uploader: uploader, pageCount: 20,
            postedDate: Date(timeIntervalSince1970: 1_700_000_000), coverURL: nil, galleryURL: nil
        )
    }

    private static func withHome<Result>(
        hidingUploader uploader: String,
        popular: [Gallery],
        frontPage: [Gallery],
        toplists: [Gallery],
        _ body: (AnyView) throws -> Result
    ) throws -> Result {
        let suiteName = "HomeFilteredEmptyLayoutTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let rule = try #require(SiteFilterRule(kind: .uploader, value: uploader))
        return try withDependencies {
            $0.context = .preview
            $0.defaultAppStorage = defaults
            $0.defaultInMemoryStorage = InMemoryStorage()
        } operation: {
            @Shared(.siteFilterRules) var siteFilterRules
            $siteFilterRules.withLock({ $0 = SiteFilterRules(rules: [rule]) })
            var state = HomeReducer.State()
            state.popularGalleries = popular
            state.frontPageGalleries = frontPage
            for type in ToplistsType.allCases {
                state.toplistsGalleries[type.categoryIndex] = toplists
                state.toplistsLoadingState[type.categoryIndex] = .idle
            }
            let store = Store(initialState: state, reducer: HomeReducer.init)
            let view = HomePrimaryNavigationView(store: store, showsSplitHome: false)
                .environment(\.dynamicTypeSize, .large)
                .environment(\.locale, Locale(identifier: "en_US"))
            return try body(AnyView(view))
        }
    }

    private static func index(of label: String, in elements: [NSObject]) -> Int? {
        elements.firstIndex(where: { $0.accessibilityLabel == label })
    }

    @Test
    func everySectionFilteredEmptyShowsTheHomeViewAboveMore() throws {
        try Self.withHome(
            hidingUploader: "hidden",
            popular: [Self.gallery("1", uploader: "hidden")],
            frontPage: [Self.gallery("2", uploader: "hidden"), Self.gallery("3", uploader: "hidden")],
            toplists: [Self.gallery("4", uploader: "hidden")]
        ) { view in
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let heading = try #require(elements.first(where: { $0.accessibilityLabel == Self.title }))
                #expect(heading.accessibilityTraits.contains(.header))
                let titleIndex = try #require(Self.index(of: Self.title, in: elements))
                let descriptionIndex = try #require(Self.index(of: Self.description, in: elements))
                let moreIndex = try #require(Self.index(of: Self.more, in: elements))
                #expect(titleIndex < descriptionIndex)
                #expect(descriptionIndex < moreIndex)
                #expect(heading.accessibilityFrame.minY < elements[moreIndex].accessibilityFrame.minY)
                let buttons = elements.filter({ $0.accessibilityTraits.contains(.button) })
                let reloadFrames = buttons.filter({ $0.accessibilityLabel == "Reload" }).map(\.accessibilityFrame)
                let reload = try #require(reloadFrames.first)
                let center = CGPoint(x: reload.midX, y: reload.midY)
                #expect(reloadFrames.allSatisfy({ $0.contains(center) }), "\(reloadFrames)")
                #expect(!buttons.contains(where: { $0.accessibilityLabel == "Load More" }))
                #expect(!elements.contains(where: { $0.accessibilityLabel?.hasPrefix("Home Gallery") == true }))
                #expect(!elements.contains(where: { $0.accessibilityLabel == Self.loading }))
                #expect(!elements.contains(where: { $0.accessibilityLabel?.contains("Not Found") == true }))
            }
        }
    }

    @Test
    func aFilteredEmptyPopularListClearsTheLoadingViewAndKeepsTheWall() throws {
        try Self.withHome(
            hidingUploader: "hidden",
            popular: [Self.gallery("1", uploader: "hidden")],
            frontPage: [Self.gallery("2", uploader: "shown"), Self.gallery("3", uploader: "shown")],
            toplists: [Self.gallery("4", uploader: "shown")]
        ) { view in
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let labels = elements.compactMap(\.accessibilityLabel)
                #expect(!labels.contains(Self.loading))
                #expect(!labels.contains(Self.title))
                #expect(!labels.contains(where: { $0.hasPrefix("Home Gallery 1") }))
                #expect(labels.contains(where: { $0.hasPrefix("Home Gallery 2") }))
                #expect(labels.contains(where: { $0.hasPrefix("Home Gallery 3") }))
            }
        }
    }
}
