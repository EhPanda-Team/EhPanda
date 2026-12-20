import CoreGraphics
@testable import HomeFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct HomeSlideshowSizingTests {
    private static let padWidths: [CGFloat] = [834, 1210, 694, 507, 375]
    private static let minimumHeights: [CGFloat] = [274, 320, 400, 520, 700, 1000]
    private static let standardHeight = HomeSlideshowSizing.regularMinimumContentHeight
        + 2 * HomeSlideshowSizing.regularPadding

    @MainActor
    @Test(arguments: padWidths, minimumHeights)
    func thePadCardLeavesRoomForBothNeighbours(width: CGFloat, minimumHeight: CGFloat) {
        let card = HomeSlideshowSizing.cardWidth(
            availableWidth: width, minimumHeight: minimumHeight, showsRichInformation: true
        )
        let margins = 2 * (HomeSlideshowSizing.cardSpacing + HomeSlideshowSizing.minimumNeighborExposure)
        #expect(card <= width - margins)
        #expect(card >= 0)
    }

    @MainActor
    @Test(arguments: [CGFloat(834), 1210])
    func thePadCardKeepsItsWidthAtTheStandardSize(width: CGFloat) {
        let card = HomeSlideshowSizing.cardWidth(
            availableWidth: width, minimumHeight: Self.standardHeight, showsRichInformation: true
        )
        let previous = min(width * 0.9, Self.standardHeight * HomeSlideshowSizing.maximumAspectRatio).rounded()
        #expect(card == previous)
    }

    @MainActor
    @Test(arguments: [CGFloat(402), 420, 375])
    func thePhoneCardKeepsItsWidth(width: CGFloat) {
        let minimumHeight: CGFloat = 240
        let card = HomeSlideshowSizing.cardWidth(
            availableWidth: width, minimumHeight: minimumHeight, showsRichInformation: false
        )
        #expect(card == min(width * 0.8, minimumHeight * HomeSlideshowSizing.maximumAspectRatio).rounded())
    }

    @MainActor
    @Test(arguments: padWidths, minimumHeights)
    func theViewportOverhangIsNeverNegative(width: CGFloat, minimumHeight: CGFloat) {
        for rich in [true, false] {
            let card = HomeSlideshowSizing.cardWidth(
                availableWidth: width, minimumHeight: minimumHeight, showsRichInformation: rich
            )
            #expect(HomeSlideshowSizing.viewportOverhang(availableWidth: width, cardWidth: card) >= 0)
        }
    }

    @MainActor
    @Test(arguments: padWidths, minimumHeights)
    func thePadCarouselNeedsNoOverhang(width: CGFloat, minimumHeight: CGFloat) {
        let card = HomeSlideshowSizing.cardWidth(
            availableWidth: width, minimumHeight: minimumHeight, showsRichInformation: true
        )
        #expect(HomeSlideshowSizing.viewportOverhang(availableWidth: width, cardWidth: card) == 0)
    }
}
