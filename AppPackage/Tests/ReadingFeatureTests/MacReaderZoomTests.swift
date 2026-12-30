@testable import ReadingFeature
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct MacReaderZoomTests {
    @MainActor
    @Test
    func trackpadMagnifyLatchesBaseScaleWhenFirstTickDiffersFromOne() {
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: 1_200, height: 800)

        handler.onMagnifyGestureChanged(value: 1.05, anchor: .center, scaleMaximum: 3.0)
        #expect(abs(handler.scale - 1.05) < 0.0001)

        handler.onMagnifyGestureChanged(value: 1.5, anchor: .center, scaleMaximum: 3.0)
        #expect(abs(handler.scale - 1.5) < 0.0001)

        // Passing back through 1.0 mid-gesture must not re-latch baseScale to 1.5.
        handler.onMagnifyGestureChanged(value: 1.0, anchor: .center, scaleMaximum: 3.0)
        #expect(abs(handler.scale - 1.0) < 0.0001)

        handler.onMagnifyGestureChanged(value: 1.25, anchor: .center, scaleMaximum: 3.0)
        #expect(abs(handler.scale - 1.25) < 0.0001)

        handler.onMagnifyGestureEnded(value: 1.25, anchor: .center, scaleMaximum: 3.0)

        // A second pinch starting from 1.25x with first tick 1.2x multiplies from 1.25x.
        handler.onMagnifyGestureChanged(value: 1.2, anchor: .center, scaleMaximum: 3.0)
        #expect(abs(handler.scale - 1.5) < 0.0001)
    }

    @MainActor
    @Test
    func magnifyClampsCleanlyAtMinimumAndMaximumBounds() {
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: 1_200, height: 800)

        handler.onMagnifyGestureChanged(value: 5.0, anchor: .center, scaleMaximum: 3.0)
        #expect(handler.scale == 3.0)

        handler.onMagnifyGestureEnded(value: 5.0, anchor: .center, scaleMaximum: 3.0)
        #expect(handler.scale == 3.0)

        handler.onMagnifyGestureChanged(value: 0.2, anchor: .center, scaleMaximum: 3.0)
        #expect(handler.scale == 1.0)

        handler.onMagnifyGestureEnded(value: 0.2, anchor: .center, scaleMaximum: 3.0)
        #expect(handler.scale == 1.0)
    }

    @MainActor
    @Test
    func doubleClickTogglesZoomAnchoredOnPointerAndResetClearsState() {
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: 1_000, height: 800)

        let clickPoint = CGPoint(x: 250, y: 600)
        handler.onDoubleTapGestureEnded(location: clickPoint, scaleMaximum: 3.0, doubleTapScale: 2.0)
        #expect(handler.scale == 2.0)
        #expect(abs(handler.scaleAnchor.x - 0.25) < 0.0001)
        #expect(abs(handler.scaleAnchor.y - 0.75) < 0.0001)

        handler.offset = CGSize(width: 80, height: -40)
        handler.resetZoom()

        #expect(handler.scale == 1.0)
        #expect(handler.offset == .zero)
        #expect(handler.scaleAnchor == .center)

        // Ensure a pinch after resetZoom starts cleanly from 1.0x.
        handler.onMagnifyGestureChanged(value: 1.4, anchor: .center, scaleMaximum: 3.0)
        #expect(abs(handler.scale - 1.4) < 0.0001)
    }

    @MainActor
    @Test
    func trackpadPanTranslatesAndClampsOnlyWhileZoomed() {
        let handler = GestureHandler()
        handler.containerSize = CGSize(width: 1_000, height: 800)

        // Ignored at 1.0x zoom.
        handler.onTrackpadPan(delta: CGSize(width: 60, height: -40))
        #expect(handler.offset == .zero)

        // Zoom to 2.0x centered -> valid range is [-500, 500] x [-400, 400].
        handler.onDoubleTapGestureEnded(
            location: CGPoint(x: 500, y: 400),
            scaleMaximum: 3.0,
            doubleTapScale: 2.0
        )
        #expect(handler.scale == 2.0)

        handler.onTrackpadPan(delta: CGSize(width: 120, height: -80))
        #expect(abs(handler.offset.width - 120) < 0.0001)
        #expect(abs(handler.offset.height + 80) < 0.0001)

        // Accumulates and clamps cleanly at zoomed bounds.
        handler.onTrackpadPan(delta: CGSize(width: 900, height: -900))
        #expect(abs(handler.offset.width - 500) < 0.0001)
        #expect(abs(handler.offset.height + 400) < 0.0001)

        // Precise trackpad deltas pass 1:1 while stepped mouse wheel deltas scale.
        #expect(
            GestureHandler.trackpadPanDelta(deltaX: 15, deltaY: -8, hasPreciseDeltas: true)
                == CGSize(width: 15, height: -8)
        )
        #expect(
            GestureHandler.trackpadPanDelta(deltaX: 2, deltaY: -1, hasPreciseDeltas: false)
                == CGSize(width: 24, height: -12)
        )
    }
}
