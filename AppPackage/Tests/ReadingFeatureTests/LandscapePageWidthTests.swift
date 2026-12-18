import AppModels
import CoreGraphics
@testable import ReadingFeature
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct LandscapePageWidthTests {
    @MainActor
    @Test
    func effectiveStripWidthFractionAppliesOnlyToVerticalLandscape() {
        let vertical40 = Setting(readingDirection: .vertical, landscapePageWidth: 40)
        let vertical60 = Setting(readingDirection: .vertical, landscapePageWidth: 60)
        let vertical100 = Setting(readingDirection: .vertical, landscapePageWidth: 100)
        let ltr60 = Setting(readingDirection: .leftToRight, landscapePageWidth: 60)
        let rtl60 = Setting(readingDirection: .rightToLeft, landscapePageWidth: 60)

        #expect(ReadingView.effectiveStripWidthFraction(readingSetting: vertical60, isLandscape: false) == 1)
        #expect(ReadingView.effectiveStripWidthFraction(readingSetting: vertical40, isLandscape: true) == 0.4)
        #expect(ReadingView.effectiveStripWidthFraction(readingSetting: vertical60, isLandscape: true) == 0.6)
        #expect(ReadingView.effectiveStripWidthFraction(readingSetting: vertical100, isLandscape: true) == 1)
        #expect(ReadingView.effectiveStripWidthFraction(readingSetting: ltr60, isLandscape: true) == 1)
        #expect(ReadingView.effectiveStripWidthFraction(readingSetting: rtl60, isLandscape: true) == 1)

        // Forced-vertical webtoon: user setting is RTL, readingSetting overrides direction to vertical.
        var webtoonReadingSetting = Setting(
            readingDirection: .rightToLeft, alwaysReadsWebtoonsVertically: true, landscapePageWidth: 60
        )
        webtoonReadingSetting.readingDirection = .vertical
        #expect(
            ReadingView.effectiveStripWidthFraction(readingSetting: webtoonReadingSetting, isLandscape: true) == 0.6
        )
    }

    @Test
    func stripPageLayoutScalesProportionallyAtNarrowedLandscapeWidth() throws {
        let pageSize = try #require(PagePixelSize(width: 1_280, height: 1_920))
        let displayScale: CGFloat = 3
        let narrowedWidth: CGFloat = 912 * 0.6
        let height = StripPageLayout.height(width: narrowedWidth, pageSize: pageSize, displayScale: displayScale)
        let exact = narrowedWidth * 1_920 / 1_280
        #expect(abs(height - exact) <= 0.5 / displayScale)
        #expect(abs(height * displayScale - (height * displayScale).rounded()) < 0.001)
    }

    @MainActor
    @Test
    func relativeWidthLayoutProposesHalfOfNarrowedPageWidth() {
        let layout = RelativeWidthLayout(fraction: 0.5)
        let offeredWidth: CGFloat = 912 * 0.4
        let proposed = layout.proposedWidth(for: offeredWidth)
        #expect(proposed != nil)
        if let proposed {
            #expect(abs(proposed - 182.4) < 0.001)
            #expect(proposed <= offeredWidth)
        }
        #expect(layout.proposedWidth(for: nil) == nil)
    }
}
