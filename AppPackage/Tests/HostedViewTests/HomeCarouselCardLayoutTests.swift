import AppModels
import ComposableArchitecture
import Foundation
@testable import HomeFeature
import Sharing
import SwiftUI
import Testing
import UIKit

/// The Home carousel card's layout, read from each label's accessibility frame. The card's stats are one VoiceOver
/// element in the app, so the layout cases host it with `groupsSlideshowInformation` off; one case hosts it as the app
/// does and reads that element.
@MainActor
@Suite(.accessibilityRuntime)
struct HomeCarouselCardLayoutTests {
    private static let phoneCardWidth: CGFloat = 322
    private static let padCardWidth: CGFloat = 751
    private static let tolerance: CGFloat = 1
    private static let longTitle = "An Exceptionally Long Gallery Title That Keeps Going Across Several Lines "
        + "So That Every Size Has To Cut It Somewhere Near The End [English]"

    private static let gallery: Gallery = {
        let content = GalleryTag.Content(
            rawNamespace: "language", text: "english", isVotedUp: false, isVotedDown: false
        )
        return Gallery(
            gid: "1", token: "a", title: longTitle, rating: 4.5,
            tags: [GalleryTag(rawNamespace: "language", contents: [content])],
            category: .doujinshi, uploader: "Fixture", pageCount: 57,
            postedDate: Date(timeIntervalSince1970: 1_700_000_000), coverURL: nil, galleryURL: nil
        )
    }()

    private struct Laid {
        let frames: [(label: String, frame: CGRect)]
        let card: CGRect
        let titleLine: CGFloat

        func frame(labelled label: String) -> CGRect? {
            frames.first(where: { $0.label == label })?.frame
        }
    }

    private static func card(compact: Bool) -> GalleryCardCell {
        withDependencies {
            $0.context = .preview
            $0.defaultInMemoryStorage = InMemoryStorage()
        } operation: {
            GalleryCardCell(
                gallery: gallery, currentID: "", colors: [], showsRichInformation: true,
                usesCompactInformation: compact, webImageSuccessAction: { _ in }
            )
        }
    }

    private static func read(compact: Bool, size: DynamicTypeSize) throws -> Laid {
        let width = compact ? phoneCardWidth : padCardWidth
        let card = Self.card(compact: compact)
        let content = VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "Top")
            card.frame(width: width)
            Text(verbatim: "Bottom")
            Text(verbatim: "Title line").font(compact ? .subheadline.bold() : .title2.bold())
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.dynamicTypeSize, size)
        .environment(\.locale, Locale(identifier: "en_US"))
        .environment(\.groupsSlideshowInformation, false)
        let window = CGSize(width: width + 40, height: 3000)
        return try AccessibilityElements.read(of: content, size: window) { elements in
            let frames = elements.compactMap { element -> (label: String, frame: CGRect)? in
                guard let label = element.accessibilityLabel, !label.isEmpty else { return nil }
                return (label, element.accessibilityFrame)
            }
            let top = try #require(frames.first(where: { $0.label == "Top" })?.frame)
            let bottom = try #require(frames.first(where: { $0.label == "Bottom" })?.frame)
            let line = try #require(frames.first(where: { $0.label == "Title line" })?.frame)
            let card = CGRect(x: top.minX, y: top.maxY, width: width, height: bottom.minY - top.maxY)
            return Laid(frames: frames, card: card, titleLine: line.height)
        }
    }

    @Test(arguments: [true, false], [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5])
    func theStatsAreOneElementThatReadsEachValueAfterItsLabel(compact: Bool, size: DynamicTypeSize) throws {
        let width = compact ? Self.phoneCardWidth : Self.padCardWidth
        let content = Self.card(compact: compact)
            .frame(width: width)
            .fixedSize(horizontal: false, vertical: true)
            .environment(\.dynamicTypeSize, size)
            .environment(\.locale, Locale(identifier: "en_US"))
        try AccessibilityElements.read(of: content, size: CGSize(width: width + 40, height: 3000)) { elements in
            let labels = elements.compactMap({ $0.accessibilityLabel })
            let information = try #require(
                elements
                    .filter({ AccessibilityElements.identifier(of: $0) == "home_slideshow_information" })
                    .compactMap({ $0.accessibilityLabel })
                    .first(where: { !$0.isEmpty }),
                "The card has no information element; \(labels)."
            )
            for stat in ["Rating, 4.5", "Pages, 57", "Category, Doujinshi"] {
                #expect(information.contains(stat), "\"\(information)\" does not read \"\(stat)\".")
            }
            for label in ["Rating", "Pages", "Category"] {
                #expect(!labels.contains(label), "\(label) is an element of its own; \(labels).")
            }
        }
    }

    @Test(arguments: [true, false], [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5])
    func theTitleKeepsAtMostTwoLines(compact: Bool, size: DynamicTypeSize) throws {
        let laid = try Self.read(compact: compact, size: size)
        let title = try #require(laid.frame(labelled: Self.longTitle))
        #expect(title.height < laid.titleLine * 2.5, "\(title.height) pt against one line of \(laid.titleLine)")
        #expect(title.height > laid.titleLine * 1.5, "the title should use its second line")
    }

    @Test(arguments: [true, false], [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5])
    func noPartOfTheCardLiesOutsideIt(compact: Bool, size: DynamicTypeSize) throws {
        let laid = try Self.read(compact: compact, size: size)
        // The spinner of a cover still loading is no part of the card's layout. The cover lays its placeholder out
        // larger than itself and clips it, and the spinner's element takes that unclipped size. In most test processes
        // the element never enters the tree, in some it is there for every size, so nothing here waits for it.
        let inside = laid.frames.filter({ !(["Top", "Bottom", "Title line", "In progress"].contains($0.label)) })
        #expect(!inside.isEmpty)
        for (label, frame) in inside {
            #expect(
                laid.card.insetBy(dx: -Self.tolerance, dy: -Self.tolerance).contains(frame),
                "\(label) at \(frame) lies outside the card \(laid.card)"
            )
        }
    }

    @Test(arguments: [DynamicTypeSize.accessibility3, .accessibility5])
    func thePhoneStatsGoUnderTheCoverWhenTheyDoNotFitBesideIt(size: DynamicTypeSize) throws {
        let laid = try Self.read(compact: true, size: size)
        let title = try #require(laid.frame(labelled: Self.longTitle))
        let pages = try #require(laid.frame(labelled: "Pages"))
        let category = try #require(laid.frame(labelled: "Category"))
        if pages.minX < title.minX - Self.tolerance {
            #expect(category.minY >= pages.maxY - Self.tolerance, "the stats should take one line each")
        }
        #expect(category.maxX <= laid.card.maxX + Self.tolerance)
    }

    @Test
    func thePadCardGrowsPastItsMinimumHeight() throws {
        let laid = try Self.read(compact: false, size: .accessibility3)
        let minimum = HomeSlideshowSizing.regularMinimumContentHeight + 2 * HomeSlideshowSizing.regularPadding
        #expect(laid.card.height > minimum + Self.tolerance, "the card is \(laid.card.height) pt tall")
    }

    @Test(arguments: [DynamicTypeSize.accessibility4, .accessibility5])
    func thePadStatsTakeALineEach(size: DynamicTypeSize) throws {
        let laid = try Self.read(compact: false, size: size)
        let pages = try #require(laid.frame(labelled: "Pages"))
        let category = try #require(laid.frame(labelled: "Category"))
        #expect(category.minY >= pages.maxY - Self.tolerance, "Category should sit under Pages")
    }

    @Test
    func thePadStarGrowsWithItsNumber() throws {
        let large = try #require(try Self.read(compact: false, size: .large).frame(labelled: "Rating"))
        let accessibility = try #require(try Self.read(compact: false, size: .accessibility3).frame(labelled: "Rating"))
        #expect(accessibility.height > large.height * 1.5)
    }
}
