import AppComponents
import AppModels
import Dependencies
import Foundation
@testable import HomeFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct HomeAccessibilitySizeLayoutTests {
    private static let phoneWidth: CGFloat = 402
    private static let padWidth: CGFloat = 834
    private static let padLandscapeWidth: CGFloat = 1210
    private static let tolerance: CGFloat = 1
    private static let longTitle = "(C105) [Fuji no Yamai (Mifuji Yamai)] Whiteout, A Title That Wraps (Blue Archive)"

    private static func gallery(_ identifier: String, title: String = longTitle, hasLanguage: Bool = true) -> Gallery {
        let content = GalleryTag.Content(
            rawNamespace: "language", text: "japanese", isVotedUp: false, isVotedDown: false
        )
        return Gallery(
            gid: identifier, token: "a", title: title, rating: 4.5,
            tags: hasLanguage ? [GalleryTag(rawNamespace: "language", contents: [content])] : [],
            category: .nonH, uploader: "Fixture", pageCount: 35,
            postedDate: Date(timeIntervalSince1970: 1_700_000_000), coverURL: nil, galleryURL: nil
        )
    }

    private static func isolated<Result>(_ body: () throws -> Result) throws -> Result {
        let suiteName = "HomeAccessibilitySizeLayoutTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        return try withDependencies {
            $0.context = .preview
            $0.defaultAppStorage = defaults
            $0.defaultInMemoryStorage = InMemoryStorage()
        } operation: {
            try body()
        }
    }

    private static func layout(
        of view: some View, width: CGFloat, size: DynamicTypeSize, regular: Bool = false
    ) throws -> LaidOutElements {
        try isolated {
            try LaidOutElements(
                of: view.environment(\.horizontalSizeClass, regular ? .regular : .compact), width: width, size: size
            )
        }
    }

    private static func lineHeight(_ style: UIFont.TextStyle, _ size: DynamicTypeSize) -> CGFloat {
        let category = UIContentSizeCategory(size)
        let traits = UITraitCollection(preferredContentSizeCategory: category)
        return UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).lineHeight
    }

    private static func header(_ title: String) -> some View {
        SubSection(title: LocalizedStringResource(stringLiteral: title), showAllAction: {}) {
            Text(verbatim: "Content")
        }
    }

    private static func isOneLine(title: CGRect, showAll: CGRect) -> Bool {
        showAll.minY < title.maxY && showAll.minX > title.minX
    }

    // MARK: Section headers

    @Test(arguments: [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5])
    func padHeadersKeepShowAllOnTheTitlesLine(size: DynamicTypeSize) throws {
        for title in ["Front Page", "Toplists"] {
            let layout = try Self.layout(of: Self.header(title), width: Self.padWidth, size: size)
            let titleFrame = try #require(layout.frame(labelled: title))
            let showAll = try #require(layout.frame(labelled: "Show All"))
            #expect(Self.isOneLine(title: titleFrame, showAll: showAll), "\(title) at \(size)")
            #expect(showAll.maxX > Self.padWidth - 40, "\(title) at \(size): Show All is not at the trailing edge")
            #expect(!titleFrame.intersects(showAll))
        }
    }

    @Test(arguments: ["Front Page", "Toplists"], [
        DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility4, .accessibility5
    ])
    func phoneHeadersStackOnlyWhenTheyDoNotFit(title: String, size: DynamicTypeSize) throws {
        let layout = try Self.layout(of: Self.header(title), width: Self.phoneWidth, size: size)
        let titleFrame = try #require(layout.frame(labelled: title))
        let showAll = try #require(layout.frame(labelled: "Show All"))
        let fits = titleFrame.width + 8 + showAll.width <= Self.phoneWidth - 2 * titleFrame.minX
        #expect(!titleFrame.intersects(showAll))
        if size == .large {
            #expect(fits, "\(title) should fit on one line at the default size")
        }
        if fits {
            #expect(Self.isOneLine(title: titleFrame, showAll: showAll), "\(title) at \(size) stacked")
        } else {
            #expect(showAll.minY >= titleFrame.maxY - Self.tolerance, "\(title) at \(size) stayed on one line")
            #expect(
                abs(showAll.minX - titleFrame.minX) <= Self.tolerance, "\(title) at \(size): not at the leading edge"
            )
        }
    }

    @Test
    func theGapFromTheHeaderToTheContentIsTheSameAtEverySize() throws {
        var gaps = [CGFloat]()
        for size in [DynamicTypeSize.large, .accessibility1, .accessibility3, .accessibility5] {
            let layout = try Self.layout(of: Self.header("Front Page"), width: Self.phoneWidth, size: size)
            let title = try #require(layout.frame(labelled: "Front Page"))
            let showAll = try #require(layout.frame(labelled: "Show All"))
            let content = try #require(layout.frame(labelled: "Content"))
            gaps.append(content.minY - max(title.maxY, showAll.maxY))
        }
        let first = try #require(gaps.first)
        #expect(gaps.allSatisfy({ abs($0 - first) <= Self.tolerance }), "\(gaps)")
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility3, .accessibility5])
    func aHeaderWithoutShowAllKeepsItsTitleAtTheLeadingEdge(size: DynamicTypeSize) throws {
        let view = SubSection(title: "Images", showAll: false) { Text(verbatim: "Content") }
        let layout = try Self.layout(of: view, width: Self.phoneWidth, size: size)
        let title = try #require(layout.frame(labelled: "Images"))
        let content = try #require(layout.frame(labelled: "Content"))
        #expect(layout.frame(labelled: "Show All") == nil)
        #expect(content.minY > title.maxY - Self.tolerance)
    }

    // MARK: Toplists rows

    private static func rankingPair(rich: Bool) -> some View {
        VStack(alignment: .leading, spacing: 40) {
            GalleryRankingCell(gallery: gallery("1"), ranking: 1, showsRichInformation: rich)
            GalleryRankingCell(gallery: gallery("2", title: "Short"), ranking: 2, showsRichInformation: rich)
        }
    }

    @Test(arguments: [false, true], [DynamicTypeSize.large, .accessibility3, .accessibility5])
    func aRankingTitleKeepsAtMostTwoLines(rich: Bool, size: DynamicTypeSize) throws {
        let width = rich ? 480 : Self.phoneWidth * 0.7
        let layout = try Self.layout(of: Self.rankingPair(rich: rich), width: width, size: size)
        let long = try #require(layout.frame(labelled: Self.longTitle))
        let short = try #require(layout.frame(labelled: "Short"))
        #expect(long.height < short.height * 2.5, "\(long.height) vs one line \(short.height)")
        #expect(long.height > short.height + Self.tolerance, "the long title should wrap to two lines")
        #expect(long.maxX <= width + Self.tolerance)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5])
    func thePhoneRankingTitleGoesUnderTheCoverAndRank(size: DynamicTypeSize) throws {
        let layout = try Self.layout(of: Self.rankingPair(rich: false), width: Self.phoneWidth * 0.7, size: size)
        let rank = try #require(layout.frame(labelled: "1"))
        let title = try #require(layout.frame(labelled: Self.longTitle))
        #expect(title.minY >= rank.maxY - Self.tolerance)
    }

    @Test(arguments: [DynamicTypeSize.accessibility3, .accessibility5])
    func thePadRankingCellStacksOneTextColumnBesideTheCover(size: DynamicTypeSize) throws {
        let view = VStack(alignment: .leading, spacing: 40) {
            GalleryRankingCell(gallery: Self.gallery("1"), ranking: 1, showsRichInformation: true)
        }
        let layout = try Self.layout(of: view, width: 480, size: size)
        let rank = try #require(layout.frame(labelled: "1"))
        let title = try #require(layout.frame(labelled: Self.longTitle))
        let category = try #require(layout.frame(labelled: String(localized: AppModels.Category.nonH.value)))
        let pages = try #require(layout.frame(labelled: "35 pages"))
        let language = try #require(layout.frame(labelled: "Japanese"))
        let rating = try #require(layout.frame(labelled: "Rating"))
        #expect(rank.maxX <= title.minX + Self.tolerance)
        #expect(abs(rank.minY - title.minY) <= Self.lineHeight(.subheadline, size))
        #expect(category.minY >= title.maxY - Self.tolerance)
        #expect(pages.minY >= category.maxY - Self.tolerance)
        #expect(rating.minY >= max(pages.maxY, language.maxY) - Self.tolerance)
        #expect(category.minX > 40, "the text column should sit beside the cover")
        if size == .accessibility5 {
            #expect(language.minY >= pages.maxY - Self.tolerance, "the language should take its own line at AX5")
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility3, .accessibility5])
    func aPadRankingCellWithoutALanguageHasNoBlankLine(size: DynamicTypeSize) throws {
        let view = GalleryRankingCell(
            gallery: Self.gallery("1", hasLanguage: false), ranking: 1, showsRichInformation: true
        )
        let layout = try Self.layout(of: view, width: 480, size: size)
        let pages = try #require(layout.frame(labelled: "35 pages"))
        let rating = try #require(layout.frame(labelled: "Rating"))
        #expect(rating.minY - pages.maxY < Self.lineHeight(.caption1, size) / 2, "a blank line sits above the rating")
    }

    @Test
    func theRatingStarGrowsWithItsNumber() throws {
        var heights = [CGFloat]()
        for size in [DynamicTypeSize.large, .accessibility3] {
            let view = GalleryRankingCell(gallery: Self.gallery("1"), ranking: 1, showsRichInformation: true)
            let layout = try Self.layout(of: view, width: 480, size: size)
            heights.append(try #require(layout.frame(labelled: "Rating")).height)
        }
        let large = try #require(heights.first)
        let accessibility = try #require(heights.last)
        #expect(accessibility > large * 1.5)
    }

    // MARK: Toplists grid

    private static func toplists() -> some View {
        let galleries = (1...6).map({ Self.gallery("\($0)", title: "Ranked Gallery \($0)") })
        return ToplistsSection(
            galleries: [ToplistsType.yesterday.categoryIndex: galleries], isLoading: false,
            showsRichInformation: true, showsHeading: false,
            navigateAction: { _ in }, showAllAction: {}, reloadAction: {}
        )
    }

    private static func rankFrames(in layout: LaidOutElements) throws -> (first: CGRect, fourth: CGRect) {
        let first = try #require(layout.frame(labelContaining: "1, Ranked Gallery 1"))
        let fourth = try #require(layout.frame(labelContaining: "4, Ranked Gallery 4"))
        return (first, fourth)
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility3, .accessibility5])
    func aWidePadGridKeepsTwoTopAlignedColumns(size: DynamicTypeSize) throws {
        let layout = try Self.layout(of: Self.toplists(), width: Self.padLandscapeWidth, size: size, regular: true)
        let frames = try Self.rankFrames(in: layout)
        #expect(abs(frames.first.minY - frames.fourth.minY) <= Self.tolerance)
        #expect(frames.fourth.minX > frames.first.maxX - Self.tolerance)
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aNarrowPadGridDropsToOneColumn(size: DynamicTypeSize) throws {
        let layout = try Self.layout(of: Self.toplists(), width: Self.padWidth, size: size, regular: true)
        let frames = try Self.rankFrames(in: layout)
        #expect(frames.fourth.minY >= frames.first.maxY - Self.tolerance)
        #expect(abs(frames.fourth.minX - frames.first.minX) <= Self.tolerance)
    }

    // MARK: More cards

    private static func cards() -> some View {
        HStack(alignment: .top, spacing: 20) {
            ForEach(HomeMiscGridType.allCases) { HomeDestinationCard(type: $0) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private static func anchoredCard() -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "Top")
            HomeDestinationCard(type: .watched).frame(width: phoneWidth * 0.7)
        }
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5])
    func moreCardTitlesKeepOneLineUnderTheirSymbol(size: DynamicTypeSize) throws {
        let layout = try Self.layout(of: Self.anchoredCard(), width: Self.phoneWidth, size: size)
        let top = try #require(layout.frame(labelled: "Top")).maxY
        let title = try #require(layout.frame(labelled: "Watched"))
        #expect(title.height < Self.lineHeight(.title2, size) * 1.5)
        #expect(title.minY - top > 24 + Self.lineHeight(.title2, .large), "the symbol should sit above the title")
    }

    @Test
    func moreCardTitlesSitBesideTheirSymbolAtTheDefaultSize() throws {
        let layout = try Self.layout(of: Self.anchoredCard(), width: Self.phoneWidth, size: .large)
        let top = try #require(layout.frame(labelled: "Top")).maxY
        let title = try #require(layout.frame(labelled: "Watched"))
        #expect(title.minY - top < 24 + Self.tolerance + 8)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5])
    func moreCardsInARowShareTheTallestHeight(size: DynamicTypeSize) throws {
        let layout = try Self.layout(of: Self.cards(), width: Self.padLandscapeWidth, size: size)
        let footers = try ["Trending site-wide", "Your watched tags", "Recently opened"].map { footer in
            try #require(layout.frame(labelled: footer), "no \(footer)")
        }
        let bottoms = footers.map(\.maxY)
        let first = try #require(bottoms.first)
        #expect(bottoms.allSatisfy({ abs($0 - first) <= Self.tolerance }), "\(bottoms)")
    }

    @Test(arguments: [DynamicTypeSize.accessibility3, .accessibility5])
    func moreCardTitlesFitWholeOnAPortraitPad(size: DynamicTypeSize) throws {
        let textWidth = HomeDestinationCard.width(in: Self.padWidth, isAccessibilitySize: true) - 48
        let titles = VStack(alignment: .leading) {
            ForEach(HomeMiscGridType.allCases) { Text($0.title).font(.title2.bold()).fixedSize() }
        }
        let layout = try Self.layout(of: titles, width: Self.padWidth, size: size, regular: true)
        for type in HomeMiscGridType.allCases {
            let title = try #require(layout.frame(labelled: String(localized: type.title)))
            #expect(title.width <= textWidth, "\(type)")
        }
    }

    @Test
    func moreCardsKeepThreeAcrossOnlyWhereTheyFit() {
        #expect(HomeDestinationCard.width(in: 834, isAccessibilitySize: false) == CGFloat(834 - 80) / 3)
        #expect(HomeDestinationCard.width(in: 1210, isAccessibilitySize: true) == CGFloat(1210 - 80) / 3)
        #expect(HomeDestinationCard.width(in: 834, isAccessibilitySize: true) == CGFloat(834) * 0.45)
        #expect(HomeDestinationCard.width(in: 402, isAccessibilitySize: true) == CGFloat(402) * 0.7)
    }

    @Test
    func frontPageTitlesStillReserveTwoLines() throws {
        let view = VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "Above short")
            HomeFrontPageCell(
                gallery: Self.gallery("1", title: "Short"), showsRichInformation: true, coverStyle: .homeCompact,
                maximumCoverHeight: nil
            )
            .frame(width: 117)
            Text(verbatim: "Above long")
            HomeFrontPageCell(
                gallery: Self.gallery("2"), showsRichInformation: true, coverStyle: .homeCompact,
                maximumCoverHeight: nil
            )
            .frame(width: 117)
            Text(verbatim: "Below long")
        }
        let layout = try Self.layout(of: view, width: Self.phoneWidth, size: .large)
        let aboveShort = try #require(layout.frame(labelled: "Above short"))
        let aboveLong = try #require(layout.frame(labelled: "Above long"))
        let belowLong = try #require(layout.frame(labelled: "Below long"))
        let short = aboveLong.minY - aboveShort.maxY
        let long = belowLong.minY - aboveLong.maxY
        #expect(abs(short - long) <= Self.tolerance, "short \(short), long \(long)")
    }
}
