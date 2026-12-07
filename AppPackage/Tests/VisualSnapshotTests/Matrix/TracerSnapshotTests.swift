@testable import AppFeature
import AppModels
import ComposableArchitecture
import Foundation
@testable import GalleryFeature
@testable import HomeFeature
import Kingfisher
import SwiftUI
import UIKit
import VisualSnapshotSupport
import XCTest

// The three-scenario tracer of 19-01: one class per scenario, so simulator clones can share them. The gate never
// runs classes whose name starts with `Tracer` (19-10); the scenarios themselves are part of the inventory, and
// their states are declared in their view snapshot files (`Snapshots/HomeViewSnapshot.swift`,
// `AgeWallViewSnapshot.swift` and `CommentsViewSnapshot.swift`).

final class TracerSnapshotTests: SnapshotMatrixCase {
    @MainActor
    func testHomePopulated() async throws {
        try await capture(scenario: "home-populated")
    }
}

/// The Front Page shelf of `home-populated` shows the owner's chosen count (19-23, "## C9 decision"): the 8 public
/// fixtures, which the shelf pairs into 4 columns. The app gives the shelf up to 25 galleries; the scenario used to
/// give it 2, which drew one narrow column.
final class HomeFrontPageFixtureTests: XCTestCase {
    @MainActor
    func testTheFrontPageShelfReceivesTheEightPublicFixtures() {
        let state = TracerScenarios.homeState()
        XCTAssertEqual(state.frontPageGalleries.count, 8)
        XCTAssertEqual(
            state.frontPageGalleries.map(\.gid),
            (PublicVisualFixtures.homeGalleries + PublicVisualFixtures.homeCarouselNeighbors).map(\.gid)
        )
    }
}

final class TracerAgewallSnapshotTests: SnapshotMatrixCase {
    @MainActor
    func testAgewallUnticked() async throws {
        try await capture(scenario: "agewall-unticked")
    }
}

final class TracerCommentsSnapshotTests: SnapshotMatrixCase {
    @MainActor
    func testCommentsBlockConfirmation() async throws {
        try await capture(scenario: "comments-block-confirmation")
    }
}

@MainActor
enum TracerScenarios {
    // MARK: Home

    static func homeGalleries() -> [Gallery] {
        PublicVisualFixtures.homeGalleries.map(homeGallery)
    }

    /// The carousel's two neighbours: distinct galleries for the cards beside VH1, as the census tests give it. With
    /// VH1 alone the infinite carousel showed VH1 again on one side and an empty card on the other (candidate run
    /// 44025665174, every iPad `home-populated` picture).
    static func carouselNeighbors() -> [Gallery] {
        PublicVisualFixtures.homeCarouselNeighbors.map(homeGallery)
    }

    private static func homeGallery(_ fixture: PublicGalleryFixture) -> Gallery {
        Gallery(
            gid: fixture.gid, token: fixture.token, title: fixture.title, rating: 4.5, tags: [],
            category: .doujinshi, uploader: "Visual Fixture", pageCount: fixture.pageCount,
            postedDate: PublicVisualFixtures.fixedDate,
            coverURL: URL(string: "https://visual-fixture.invalid/\(fixture.coverPath)"), galleryURL: nil
        )
    }

    /// Fills Kingfisher's memory cache with the synthetic covers, so no cover loads while the window settles.
    static func cacheHomeArtwork() async throws {
        let fixtures = PublicVisualFixtures.homeGalleries + PublicVisualFixtures.homeCarouselNeighbors
        for (fixture, gallery) in zip(fixtures, homeGalleries() + carouselNeighbors()) {
            guard let url = gallery.coverURL else { continue }
            let image = PublicVisualFixtures.artwork(marker: gallery.gid, colorIndex: fixture.colorIndex)
            try await cacheArtwork(image, forKey: url.absoluteString)
        }
    }

    /// Stores synthetic artwork in Kingfisher's memory cache for as long as the process runs.
    ///
    /// A scenario's artwork is stored once, before its first coordinate, and Kingfisher's own default lets a memory
    /// entry expire 300 s after it is stored. A hosted runner can freeze for longer than that: in run 42727781967 the
    /// iPad `history-grid` (ja, large, portrait) took 1,668 s over its light picture, every coordinate after the
    /// freeze found its covers expired, drew each as its loading placeholder, and timed out on the placeholder's spin.
    static func cacheArtwork(_ image: UIImage, forKey key: String) async throws {
        try await ImageCache.default.store(
            image, forKey: key, options: KingfisherParsedOptionsInfo([.memoryCacheExpiration(.never)]), toDisk: false
        )
    }

    static func home() -> AnyView {
        AnyView(NavigationStack {
            HomeView(store: Store(initialState: homeState(), reducer: HomeReducer.init))
        })
    }

    /// The state of `home-populated`. The Front Page shelf pairs its galleries into columns of two rows, so its
    /// gallery count decides how many columns the picture shows.
    static func homeState() -> HomeReducer.State {
        let galleries = homeGalleries()
        var state = HomeReducer.State()
        state.popularGalleries = Array(galleries.prefix(1)) + carouselNeighbors()
        state.cardPageIndex = 0
        state.currentCardID = galleries.first?.gid ?? ""
        state.frontPageGalleries = galleries + carouselNeighbors()
        state.toplistsGalleries = Dictionary(
            uniqueKeysWithValues: ToplistsType.allCases.map({ ($0.categoryIndex, []) })
        )
        if let toplist = ToplistsType.allCases.first {
            state.toplistsGalleries[toplist.categoryIndex] = Array(galleries.dropFirst(3))
        }
        return state
    }

    // MARK: First launch

    static func ageWall() -> AnyView {
        let state = FirstLaunchReducer.State()
        state.$setting.withLock {
            $0.ageDeclarationVersion = nil
            $0.analyticsLevel = nil
        }
        return AnyView(FirstLaunchGateView(store: Store(initialState: state, reducer: FirstLaunchReducer.init)))
    }

    // MARK: Comments

    static let commentsGalleryURL = URL(string: "https://e-hentai.org/g/1/visual-token/")

    /// Synthetic comments by synthetic members, matched by member ID (owner decision).
    static func commentFixtures() -> [GalleryComment] {
        (0..<6).map { index in
            GalleryComment(
                votedUp: false, votedDown: false, votable: true, editable: false, score: "+\(12 - index)",
                author: "Visual Member \(index + 1)", authorMemberID: "\(900_001 + index)",
                contents: [.init(
                    id: UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, UInt8(index))),
                    type: .plainText, text: AttributedString(PublicVisualFixtures.commentText(index: index))
                )],
                commentID: PublicVisualFixtures.commentIDs[index],
                commentDate: PublicVisualFixtures.fixedDate.addingTimeInterval(-3600 * Double(index + 1))
            )
        }
    }

    static func comments() throws -> AnyView {
        guard let url = commentsGalleryURL else { throw ScenarioCatalogError.missingFixture("comments") }
        let comments = commentFixtures()
        let state = CommentsReducer.State(gid: "1", token: "visual-token", galleryURL: url, comments: comments)
        state.moderation.$blockedUsers.withLock({ $0 = [] })
        let store = Store(initialState: state, reducer: CommentsReducer.init)
        return AnyView(NavigationStack {
            CommentsView(
                store: store, gid: "1", token: "visual-token", apiKey: "", galleryURL: url, comments: comments
            )
        })
    }

    /// Chooses Block on the first comment, on screen at every text size, through the row's own accessibility action,
    /// as VoiceOver would; the row then presents its block confirmation.
    static func chooseBlock(_ window: UIWindow) async throws {
        let root = try XCTUnwrap(window.rootViewController?.view)
        let title = String(localized: .commentBlock("Visual Member 1"))
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(3))
        while true {
            do {
                try AccessibilityActionDriver.perform(title, in: root)
                return
            } catch AccessibilityActionDriver.Failure.notFound where clock.now < deadline {
                // The list lays its rows out over the first frames.
                try await clock.sleep(for: .milliseconds(100))
            }
        }
    }
}
