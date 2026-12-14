import SFSafeSymbols
import SwiftUI
import Testing
import TestingSupport

@testable import AppComponents

/// The numbers behind `firstLineCapTopAligned`, on every platform the package builds tests for: the padding an SF
/// Symbol leaves above what it draws is found by drawing it, and a drawing that comes back empty reads as no padding
/// at all, which lines the image frame up instead of the circle.
@MainActor
@Suite(.isolatedAppStorage)
struct FirstLineCapMetricsTests {
    /// The symbols the first-line alignment is used with (`ChoiceCard`, the age wall's checkbox card).
    private nonisolated static let symbols: [SFSymbol] = [
        .circle, .checkmarkCircleFill, .xmarkCircle, .heartFill, .starFill
    ]

    @Test(arguments: symbols, [11, 17, 28] as [CGFloat])
    func aSymbolLeavesPaddingAboveWhatItDraws(symbol: SFSymbol, pointSize: CGFloat) {
        let padding = SymbolInk.topPadding(of: [symbol], pointSize: pointSize)
        #expect(padding > 0)
        // The ink starts well inside the frame: the padding is a small part of the point size.
        #expect(padding < pointSize / 2)
    }

    @Test
    func thePaddingGrowsWithThePointSize() {
        let small = SymbolInk.topPadding(of: [.circle], pointSize: 17)
        let large = SymbolInk.topPadding(of: [.circle], pointSize: 34)
        #expect(small > 0)
        #expect(abs(large / small - 2) < 0.3)
    }

    @Test
    func aStackHasAtLeastTheLargestPaddingOfItsSymbols() {
        let alone = Self.symbols.map({ SymbolInk.topPadding(of: [$0], pointSize: 17) })
        let stacked = SymbolInk.topPadding(of: Self.symbols, pointSize: 17)
        #expect(stacked >= (alone.max() ?? .infinity))
    }

    @Test
    func theGlyphGuideSitsBelowTheCapHeightByThePadding() {
        let metrics = FirstLineCapMetrics(
            style: .body, symbols: [.circle], glyphStyle: .title2, dynamicTypeSize: .large
        )
        #expect(metrics.capHeight > 0)
        #expect(metrics.glyphTopPadding > 0)
        #expect(metrics.baselineOffsetFromTop == metrics.capHeight + metrics.glyphTopPadding)
    }
}
