import CoreGraphics
import HapticsClient
@testable import ReadingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct CloseSwipeStateMachineTests {
    private static let containerWidth: CGFloat = 393
    private static let centerOrigin = CGPoint(x: 200, y: 300)

    @Test
    func horizontalSwipeDownLifecycleEmitsExpectedHapticsAndClampsDiameter() {
        var machine = CloseSwipeStateMachine()
        let accepted = machine.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        )
        #expect(accepted)
        #expect(!machine.snapshot.isVisible)

        // Inside dead zone (< 8 pt): stays hidden with no haptics or failure.
        let insideDeadZone = machine.update(translation: CGSize(width: 1, height: 7.5))
        #expect(insideDeadZone == .none)
        #expect(!machine.snapshot.isVisible)

        // Crosses dead zone (>= 8 pt): appears with .soft (0.4), minDiameter 20.
        let emerge = machine.update(translation: CGSize(width: 0, height: 8))
        #expect(emerge.haptics == [.appears])
        #expect(!emerge.shouldDismiss && !emerge.shouldFailRecognizer)
        #expect(machine.snapshot.isVisible)
        #expect(machine.snapshot.edge == nil)
        #expect(machine.snapshot.origin == Self.centerOrigin)
        #expect(abs(machine.snapshot.diameter - 20) < 0.001)
        #expect(abs(machine.snapshot.progress - 0) < 0.001)
        #expect(!machine.snapshot.isArmed)

        // Step across 14 pt reshape buckets up to threshold: intensities stay monotonic in 0.25...0.55.
        var reshapeIntensities = [Double]()
        for distance in stride(from: 9.0, through: 95.0, by: 1.0) {
            let step = machine.update(translation: CGSize(width: 0, height: distance))
            for haptic in step.haptics {
                if case .reshapes = haptic {
                    let descriptor = haptic.descriptor
                    #expect(descriptor.impact == .light)
                    #expect(descriptor.intensity >= 0.25 && descriptor.intensity <= 0.55)
                    reshapeIntensities.append(descriptor.intensity)
                }
            }
        }
        #expect(reshapeIntensities.count == 6)
        #expect(reshapeIntensities == reshapeIntensities.sorted())

        // Reaches threshold (96 pt): arms with .medium (0.85), diameter 56.
        let armed = machine.update(translation: CGSize(width: 0, height: 96))
        #expect(armed.haptics == [.reachedThreshold])
        #expect(machine.snapshot.isArmed)
        #expect(abs(machine.snapshot.diameter - 56) < 0.001)
        #expect(abs(machine.snapshot.progress - 1) < 0.001)

        // Over-drag (140 pt): diameter stays clamped at 56 and no extra haptics fire.
        let overDrag = machine.update(translation: CGSize(width: 0, height: 140))
        #expect(overDrag == .none)
        #expect(abs(machine.snapshot.diameter - 56) < 0.001)
        #expect(machine.snapshot.isArmed)

        // Release while armed: pops (.heavy, 1.0) and requests dismissal.
        let release = machine.end()
        #expect(release.haptics == [.pops])
        #expect(release.shouldDismiss)
        #expect(!machine.snapshot.isVisible)
        #expect(!machine.snapshot.isArmed)
    }

    @Test
    func hapticDescriptorsMatchExactStylesAndIntensities() {
        #expect(CloseSwipeHaptic.appears.descriptor.impact == .soft)
        #expect(abs(CloseSwipeHaptic.appears.descriptor.intensity - 0.4) < 0.0001)

        #expect(CloseSwipeHaptic.reshapes(progress: 0).descriptor.impact == .light)
        #expect(abs(CloseSwipeHaptic.reshapes(progress: 0).descriptor.intensity - 0.25) < 0.0001)
        #expect(abs(CloseSwipeHaptic.reshapes(progress: 1).descriptor.intensity - 0.55) < 0.0001)
        #expect(abs(CloseSwipeHaptic.reshapes(progress: -0.5).descriptor.intensity - 0.25) < 0.0001)
        #expect(abs(CloseSwipeHaptic.reshapes(progress: 2.0).descriptor.intensity - 0.55) < 0.0001)

        #expect(CloseSwipeHaptic.reachedThreshold.descriptor.impact == .medium)
        #expect(abs(CloseSwipeHaptic.reachedThreshold.descriptor.intensity - 0.85) < 0.0001)

        #expect(CloseSwipeHaptic.pops.descriptor.impact == .heavy)
        #expect(abs(CloseSwipeHaptic.pops.descriptor.intensity - 1.0) < 0.0001)

        #expect(CloseSwipeHaptic.disappears.descriptor.impact == .soft)
        #expect(abs(CloseSwipeHaptic.disappears.descriptor.intensity - 0.3) < 0.0001)
    }

    @Test
    func verticalPhysicalEdgesAcceptBothSidesWithin28PtAndRejectInterior() {
        // Interior start (x = 50) rejected.
        var interior = CloseSwipeStateMachine()
        let interiorAccepted = interior.begin(
            at: CGPoint(x: 50, y: 240),
            containerWidth: Self.containerWidth,
            mode: .verticalEdgeInward,
            guards: .eligible
        )
        #expect(!interiorAccepted)

        // Physical left edge (x = 28) pulls inward (+x).
        var left = CloseSwipeStateMachine()
        let leftAccepted = left.begin(
            at: CGPoint(x: 28, y: 240),
            containerWidth: Self.containerWidth,
            mode: .verticalEdgeInward,
            guards: .eligible
        )
        #expect(leftAccepted)
        let leftStep = left.update(translation: CGSize(width: 96, height: 0))
        #expect(leftStep.haptics == [.appears, .reachedThreshold])
        #expect(left.snapshot.edge == .left)
        #expect(left.snapshot.origin.y == 240)
        #expect(left.snapshot.isArmed)

        // Physical right edge (x = width - 28 = 365) pulls inward (-x).
        var right = CloseSwipeStateMachine()
        let rightAccepted = right.begin(
            at: CGPoint(x: Self.containerWidth - 28, y: 410),
            containerWidth: Self.containerWidth,
            mode: .verticalEdgeInward,
            guards: .eligible
        )
        #expect(rightAccepted)
        let rightStep = right.update(translation: CGSize(width: -96, height: 0))
        #expect(rightStep.haptics == [.appears, .reachedThreshold])
        #expect(right.snapshot.edge == .right)
        #expect(right.snapshot.origin.y == 410)
        #expect(right.snapshot.isArmed)

        // Both edges remain physical (no RTL mirroring; same coordinates on left & right both dismiss).
        let leftEnd = left.end()
        let rightEnd = right.end()
        #expect(leftEnd.shouldDismiss)
        #expect(rightEnd.shouldDismiss)
    }

    @Test
    func earlyScrollAxisMovementFailsRecognizerImmediately() {
        // Vertical mode: vertical scroll from left edge fails.
        var vertical = CloseSwipeStateMachine()
        let verticalAccepted = vertical.begin(
            at: CGPoint(x: 10, y: 200),
            containerWidth: Self.containerWidth,
            mode: .verticalEdgeInward,
            guards: .eligible
        )
        #expect(verticalAccepted)
        let verticalScroll = vertical.update(translation: CGSize(width: 2, height: 12))
        #expect(verticalScroll.shouldFailRecognizer)
        #expect(verticalScroll.haptics.isEmpty)
        #expect(!vertical.snapshot.isVisible)

        // Horizontal mode: horizontal page swipe fails.
        var horizontalSwipe = CloseSwipeStateMachine()
        let horizontalAccepted = horizontalSwipe.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        )
        #expect(horizontalAccepted)
        let pageSwipe = horizontalSwipe.update(translation: CGSize(width: 14, height: 2))
        #expect(pageSwipe.shouldFailRecognizer)
        #expect(pageSwipe.haptics.isEmpty)

        // Horizontal mode: upward drag fails.
        var upward = CloseSwipeStateMachine()
        let upwardAccepted = upward.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        )
        #expect(upwardAccepted)
        let upStep = upward.update(translation: CGSize(width: 0, height: -12))
        #expect(upStep.shouldFailRecognizer)
        #expect(upStep.haptics.isEmpty)
    }

    @Test
    func guardsRejectZoomedLiveTextAndIndirectTouch() {
        var machine = CloseSwipeStateMachine()
        let zoomed = machine.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: CloseSwipeGuards(isZoomed: true, isLiveTextActive: false, isDirectTouch: true)
        )
        let liveText = machine.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: CloseSwipeGuards(isZoomed: false, isLiveTextActive: true, isDirectTouch: true)
        )
        let indirect = machine.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: CloseSwipeGuards(isZoomed: false, isLiveTextActive: false, isDirectTouch: false)
        )
        #expect(!zoomed)
        #expect(!liveText)
        #expect(!indirect)
    }

    @Test
    func repeatWithinSingleContinuousTouchCyclesCleanly() {
        var machine = CloseSwipeStateMachine()
        let accepted = machine.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        )
        #expect(accepted)

        // Cycle 1: appear -> grow -> shrink across bucket -> shrink below 8 pt.
        let appear1 = machine.update(translation: CGSize(width: 0, height: 12))
        #expect(appear1.haptics == [.appears])
        let grow = machine.update(translation: CGSize(width: 0, height: 30))
        #expect(grow.haptics.count == 1)
        let firstGrow = grow.haptics.first
        switch firstGrow {
        case .reshapes:
            break
        default:
            Issue.record("Expected reshape haptic while growing")
        }
        let shrink = machine.update(translation: CGSize(width: 0, height: 12))
        #expect(shrink.haptics.count == 1)
        let firstShrink = shrink.haptics.first
        switch firstShrink {
        case .reshapes:
            break
        default:
            Issue.record("Expected reshape haptic while shrinking")
        }
        let disappear1 = machine.update(translation: CGSize(width: 0, height: 4))
        #expect(disappear1.haptics == [.disappears])
        #expect(!machine.snapshot.isVisible)

        // Cycle 2: re-appear -> reach threshold -> shrink back below 8 pt.
        let appear2 = machine.update(translation: CGSize(width: 0, height: 10))
        #expect(appear2.haptics == [.appears])
        let armed2 = machine.update(translation: CGSize(width: 0, height: 96))
        #expect(armed2.haptics == [.reachedThreshold])
        #expect(machine.snapshot.isArmed)
        let disappear2 = machine.update(translation: CGSize(width: 0, height: 2))
        #expect(disappear2.haptics == [.disappears])
        #expect(!machine.snapshot.isVisible)
        #expect(!machine.snapshot.isArmed)

        // Cycle 3: re-appear -> reach threshold -> release to pop & dismiss.
        let appear3 = machine.update(translation: CGSize(width: 0, height: 10))
        #expect(appear3.haptics == [.appears])
        let armed3 = machine.update(translation: CGSize(width: 0, height: 100))
        #expect(armed3.haptics == [.reachedThreshold])
        let release = machine.end()
        #expect(release.haptics == [.pops])
        #expect(release.shouldDismiss)
    }

    @Test
    func releaseUnarmedEmitsDisappearsAndCancelEmitsNoPopOrDismiss() {
        var unarmed = CloseSwipeStateMachine()
        let unarmedAccepted = unarmed.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        )
        #expect(unarmedAccepted)
        _ = unarmed.update(translation: CGSize(width: 0, height: 40))
        let release = unarmed.end()
        #expect(release.haptics == [.disappears])
        #expect(!release.shouldDismiss)

        // Cancel while armed: no pop, no dismiss, immediately hidden.
        var cancelled = CloseSwipeStateMachine()
        let cancelledAccepted = cancelled.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        )
        #expect(cancelledAccepted)
        _ = cancelled.update(translation: CGSize(width: 0, height: 100))
        #expect(cancelled.snapshot.isArmed)
        let cancelResult = cancelled.cancel()
        #expect(cancelResult.haptics.isEmpty)
        #expect(!cancelResult.shouldDismiss)
        #expect(!cancelled.snapshot.isVisible)
        #expect(!cancelled.snapshot.isArmed)
    }
}
