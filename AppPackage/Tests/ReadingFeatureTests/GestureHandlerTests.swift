import AppModels
@testable import ReadingFeature
import SwiftUI
import Testing
import TestingSupport

// Wave-0 baseline lock for the reader gesture arithmetic before Plan 05-09 replaces the gesture
// sources. These cases freeze the container-relative clamp, anchor, and tap-zone calculations so
// the source swap cannot introduce coordinate drift.
// @MainActor sits on members, never on this type: `GestureHandler` is a @MainActor type (its
// `init`, `containerSize`/`scale`/`scaleAnchor` and edge/tap math are all isolated), so every
// case touching one needs it. Annotating the type would isolate its conformances too
// (see 11-22-SUMMARY.md).
@Suite(.isolatedAppStorage)
struct GestureHandlerTests {
    private enum TapOutcome: Equatable {
        case pageOffset(Int)
        case panel
    }

    private struct TapZone {
        let fraction: Double
        let leftToRight: TapOutcome
        let rightToLeft: TapOutcome
    }

    private let containerSizes = [
        CGSize(width: 390, height: 844),
        CGSize(width: 844, height: 390),
        CGSize(width: 834, height: 1_194),
        CGSize(width: 1_194, height: 834)
    ]

    @MainActor
    @Test
    func panClampUsesContainerSizeAndScaleAnchor() {
        for containerSize in containerSizes {
            for scale in [1.0, 2.0, 3.5] {
                let handler = GestureHandler()
                handler.containerSize = containerSize
                handler.scale = scale
                handler.scaleAnchor = UnitPoint(x: 0.25, y: 0.75)

                let width = Double(containerSize.width)
                let height = Double(containerSize.height)
                let anchorX = Double(handler.scaleAnchor.x)
                let anchorY = Double(handler.scaleAnchor.y)
                let widthMargin = width * (scale - 1) / 2
                let leadingMargin = anchorX / 0.5 * widthMargin
                let trailingMargin = (1 - anchorX) / 0.5 * widthMargin
                let horizontalOverflow = width * scale * 10
                #expect(handler.edgeWidth(xAxis: horizontalOverflow) == leadingMargin)
                #expect(handler.edgeWidth(xAxis: -horizontalOverflow) == -trailingMargin)
                #expect(handler.edgeWidth(xAxis: leadingMargin / 2) == leadingMargin / 2)

                let heightMargin = height * (scale - 1) / 2
                let topMargin = anchorY / 0.5 * heightMargin
                let bottomMargin = (1 - anchorY) / 0.5 * heightMargin
                let verticalOverflow = height * scale * 10
                #expect(handler.edgeHeight(yAxis: verticalOverflow) == topMargin)
                #expect(handler.edgeHeight(yAxis: -verticalOverflow) == -bottomMargin)
                #expect(handler.edgeHeight(yAxis: topMargin / 2) == topMargin / 2)
            }
        }
    }

    @MainActor
    @Test
    func scaleAnchorMatchesNormalizedMagnifyStartAnchor() {
        for containerSize in containerSizes {
            let handler = GestureHandler()
            handler.containerSize = containerSize
            let points = [
                CGPoint(x: -containerSize.width, y: -containerSize.height),
                CGPoint(x: containerSize.width * 0.25, y: containerSize.height * 0.75),
                CGPoint(x: containerSize.width * 2, y: containerSize.height * 2)
            ]

            for point in points {
                handler.correctScaleAnchor(point: point)
                let normalizedX = min(1, max(0, point.x / containerSize.width))
                let normalizedY = min(1, max(0, point.y / containerSize.height))
                let magnifyStartAnchor = UnitPoint(x: normalizedX, y: normalizedY)
                #expect(handler.scaleAnchor == magnifyStartAnchor)
            }
        }
    }

    @MainActor
    @Test
    func horizontalTapZonesRespectReadingDirection() {
        for containerSize in containerSizes {
            let handler = GestureHandler()
            handler.containerSize = containerSize
            let zones = [
                TapZone(fraction: 0.1, leftToRight: .pageOffset(-1), rightToLeft: .pageOffset(1)),
                TapZone(fraction: 0.5, leftToRight: .panel, rightToLeft: .panel),
                TapZone(fraction: 0.9, leftToRight: .pageOffset(1), rightToLeft: .pageOffset(-1))
            ]

            for zone in zones {
                let location = CGPoint(x: containerSize.width * zone.fraction, y: containerSize.height / 2)
                #expect(
                    tapOutcome(handler: handler, location: location, readingDirection: .leftToRight)
                        == zone.leftToRight
                )
                #expect(
                    tapOutcome(handler: handler, location: location, readingDirection: .rightToLeft)
                        == zone.rightToLeft
                )
            }
        }
    }

    @MainActor
    @Test
    func verticalTapTogglesPanel() {
        let handler = GestureHandler()
        handler.containerSize = containerSizes[0]
        #expect(
            tapOutcome(handler: handler, location: .zero, readingDirection: .vertical) == .panel
        )
    }

    @MainActor
    @Test(arguments: [0.4, 0.6, 0.85, 1.0])
    func narrowedColumnStaysCenteredWhenScaledWidthFitsViewport(fraction: Double) {
        let width = 912.0
        let height = 420.0
        let contentWidth = width * fraction
        let scales = [1.0, (width / contentWidth) * 0.75].filter({ $0 >= 1.0 && contentWidth * $0 <= width })
        for scale in scales {
            for anchorX in [0.25, 0.5, 0.75] {
                let handler = GestureHandler()
                handler.containerSize = CGSize(width: width, height: height)
                handler.contentWidthFraction = fraction
                handler.scale = scale
                handler.scaleAnchor = UnitPoint(x: anchorX, y: 0.5)

                let left0 = (width - contentWidth) / 2
                let right0 = (width + contentWidth) / 2
                let anchorPt = anchorX * width
                let leftScaled = anchorPt + (left0 - anchorPt) * scale
                let rightScaled = anchorPt + (right0 - anchorPt) * scale
                let expected = (width - (leftScaled + rightScaled)) / 2

                #expect(abs(handler.edgeWidth(xAxis: -500) - expected) < 0.0001)
                #expect(abs(handler.edgeWidth(xAxis: 0) - expected) < 0.0001)
                #expect(abs(handler.edgeWidth(xAxis: 500) - expected) < 0.0001)
            }
        }
    }

    @MainActor
    @Test(arguments: [0.4, 0.6, 0.85, 1.0])
    func narrowedColumnClampsPanningToColumnEdgesWhenWiderThanViewport(fraction: Double) {
        let width = 912.0
        let height = 420.0
        let contentWidth = width * fraction
        let scale = 3.0
        for anchorX in [0.3, 0.5, 0.7] {
            let handler = GestureHandler()
            handler.containerSize = CGSize(width: width, height: height)
            handler.contentWidthFraction = fraction
            handler.scale = scale
            handler.scaleAnchor = UnitPoint(x: anchorX, y: 0.5)

            let left0 = (width - contentWidth) / 2
            let right0 = (width + contentWidth) / 2
            let anchorPt = anchorX * width
            let leftScaled = anchorPt + (left0 - anchorPt) * scale
            let rightScaled = anchorPt + (right0 - anchorPt) * scale
            let minOffset = width - rightScaled
            let maxOffset = -leftScaled

            #expect(abs(handler.edgeWidth(xAxis: -10_000) - minOffset) < 0.0001)
            #expect(abs(handler.edgeWidth(xAxis: 10_000) - maxOffset) < 0.0001)
            let mid = (minOffset + maxOffset) / 2
            #expect(abs(handler.edgeWidth(xAxis: mid) - mid) < 0.0001)
        }
    }

    @MainActor
    @Test
    func narrowedColumnClampIsContinuousAtExactViewportFitBoundary() {
        let width = 1_000.0
        let fraction = 0.5
        let boundaryScale = 2.0
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: width, height: 500)
        handler.contentWidthFraction = fraction
        handler.scaleAnchor = UnitPoint(x: 0.35, y: 0.5)

        handler.scale = boundaryScale
        let atBoundary = handler.edgeWidth(xAxis: 200)
        handler.scale = boundaryScale + 1e-6
        let justAbove = handler.edgeWidth(xAxis: 200)
        handler.scale = boundaryScale - 1e-6
        let justBelow = handler.edgeWidth(xAxis: 200)

        #expect(abs(justAbove - atBoundary) < 0.01)
        #expect(abs(justBelow - atBoundary) < 0.01)
    }

    @MainActor
    @Test
    func updatingContentWidthFractionReclampsExistingOffset() {
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: 1_000, height: 500)
        handler.scale = 2.0
        handler.scaleAnchor = .center
        handler.offset = CGSize(width: 400, height: 0)

        handler.contentWidthFraction = 0.4
        #expect(abs(handler.offset.width) < 0.0001)
    }

    @MainActor
    @Test
    func scaleAnchorClampsSideBandTapsToNarrowedColumnEdges() {
        let width = 912.0
        let height = 420.0
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: width, height: height)
        handler.contentWidthFraction = 0.6

        handler.correctScaleAnchor(point: CGPoint(x: 0, y: height / 2))
        #expect(abs(handler.scaleAnchor.x - 0.2) < 0.0001)

        handler.correctScaleAnchor(point: CGPoint(x: width, y: height / 2))
        #expect(abs(handler.scaleAnchor.x - 0.8) < 0.0001)

        handler.contentWidthFraction = 1.0
        handler.correctScaleAnchor(point: CGPoint(x: 0, y: height / 2))
        #expect(handler.scaleAnchor.x == 0)
        handler.correctScaleAnchor(point: CGPoint(x: width, y: height / 2))
        #expect(handler.scaleAnchor.x == 1)
    }

    @MainActor
    @Test
    func verticalSingleTapInSideBandsTogglesPanel() {
        let width = 912.0
        let height = 420.0
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: width, height: height)
        handler.contentWidthFraction = 0.6

        #expect(
            tapOutcome(
                handler: handler,
                location: CGPoint(x: 10, y: height / 2),
                readingDirection: .vertical
            ) == .panel
        )
        #expect(
            tapOutcome(
                handler: handler,
                location: CGPoint(x: width - 10, y: height / 2),
                readingDirection: .vertical
            ) == .panel
        )
    }

    @MainActor
    private func tapOutcome(
        handler: GestureHandler,
        location: CGPoint,
        readingDirection: ReadingDirection
    ) -> TapOutcome? {
        var outcome: TapOutcome?
        handler.onSingleTapGestureEnded(
            location: location,
            readingDirection: readingDirection,
            setPageIndexOffsetAction: { outcome = .pageOffset($0) },
            toggleShowsPanelAction: { outcome = .panel }
        )
        return outcome
    }
}
