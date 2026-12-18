import ComposableArchitecture
import CoreGraphics
import Foundation
import HapticsClient
@testable import ReadingFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SwipeClosePopTests {
    private static let containerWidth: CGFloat = 393
    private static let centerOrigin = CGPoint(x: 200, y: 300)

    @Test
    func deterministicTableCountsMatchSpecification() {
        #expect(SwipeClosePopTables.frontHoles.count == 44)
        #expect(SwipeClosePopTables.backHoles.count == 32)
        #expect(SwipeClosePopTables.arcWisps.count == 10)
        #expect(SwipeClosePopTables.droplets.count == 60)
    }

    @Test
    func scaleAndXmarkAndRecoilCurvesMatchTimeline() {
        #expect(abs(SwipeClosePopMath.scale(at: 0) - 1.00) < 0.005)
        #expect(abs(SwipeClosePopMath.scale(at: 30) - 1.065) < 0.01)
        #expect(abs(SwipeClosePopMath.scale(at: 60) - 1.13) < 0.005)
        #expect(abs(SwipeClosePopMath.scale(at: 75) - 1.108) < 0.01)
        #expect(abs(SwipeClosePopMath.scale(at: 105) - 1.03) < 0.005)
        #expect(abs(SwipeClosePopMath.scale(at: 150) - 1.025) < 0.01)
        #expect(abs(SwipeClosePopMath.scale(at: 195) - 1.02) < 0.005)
        #expect(abs(SwipeClosePopMath.scale(at: 340) - 1.02) < 0.005)

        #expect(abs(SwipeClosePopMath.xmarkScale(at: 0) - 1.0) < 0.0001)
        #expect(SwipeClosePopMath.xmarkScale(at: 30) > 0 && SwipeClosePopMath.xmarkScale(at: 30) < 1)
        #expect(SwipeClosePopMath.xmarkScale(at: 45) == 0)

        #expect(SwipeClosePopMath.horizontalTailFactor(at: 0) == 1)
        #expect(SwipeClosePopMath.horizontalTailFactor(at: 56) == 0)
        #expect(SwipeClosePopMath.verticalNeckFactor(at: 0) == 1)
        #expect(SwipeClosePopMath.verticalNeckFactor(at: 50) == 0)
    }

    @Test
    func frontHolesOpenBeforeBackHolesAndFilmFadesOutBy314Ms() {
        let openFrontAt75 = SwipeClosePopTables.frontHoles.filter({
            SwipeClosePopMath.holeScale(for: $0, at: 75) > 0
        })
        let openFrontAt105 = SwipeClosePopTables.frontHoles.filter({
            SwipeClosePopMath.holeScale(for: $0, at: 105) > 0
        })
        let openBackAt105 = SwipeClosePopTables.backHoles.filter({
            SwipeClosePopMath.holeScale(for: $0, at: 105) > 0
        })
        let openBackAt150 = SwipeClosePopTables.backHoles.filter({
            SwipeClosePopMath.holeScale(for: $0, at: 150) > 0
        })

        #expect(openFrontAt75.isEmpty)
        #expect(openFrontAt105.count == 8)
        #expect(openBackAt105.isEmpty)
        #expect(!openBackAt150.isEmpty)

        #expect(SwipeClosePopMath.filmAlpha(at: 276) == 1)
        #expect(SwipeClosePopMath.filmAlpha(at: 295) > 0 && SwipeClosePopMath.filmAlpha(at: 295) < 1)
        #expect(SwipeClosePopMath.filmAlpha(at: 314) == 0)

        let activeDropletsAt340 = SwipeClosePopTables.droplets.filter({
            SwipeClosePopMath.particleEnvelope(startMs: $0.start, endMs: $0.end, at: 340) != nil
        })
        let activeDropletsAt360 = SwipeClosePopTables.droplets.filter({
            SwipeClosePopMath.particleEnvelope(startMs: $0.start, endMs: $0.end, at: 360) != nil
        })
        #expect(!activeDropletsAt340.isEmpty)
        #expect(activeDropletsAt360.isEmpty)
    }

    @Test
    func verticalRecoilStubMatches42To155MsWindow() {
        #expect(SwipeClosePopMath.verticalRecoilStub(
            edge: .left, containerWidth: Self.containerWidth, centerY: 400, elapsedMs: 41
        ) == nil)
        let peak = SwipeClosePopMath.verticalRecoilStub(
            edge: .left, containerWidth: Self.containerWidth, centerY: 400, elapsedMs: 42
        )
        #expect(peak != nil)
        #expect(abs((peak?.alpha ?? 0) - 1.0) < 0.001)
        #expect(SwipeClosePopMath.verticalRecoilStub(
            edge: .right, containerWidth: Self.containerWidth, centerY: 400, elapsedMs: 155
        ) == nil)
    }

    private struct RecordedHaptic: Equatable, Sendable {
        let impact: HapticImpact
        let intensity: Double
    }

    private static func makeHapticsClient(
        recorded: LockIsolated<[RecordedHaptic]>
    ) -> HapticsClient {
        HapticsClient(
            generateFeedback: { _ in },
            generateNotificationFeedback: { _ in },
            generateImpactWithIntensity: { impact, intensity in
                recorded.withValue({ $0.append(RecordedHaptic(impact: impact, intensity: intensity)) })
            }
        )
    }

    @MainActor
    @Test
    func normalPopSavesAt0MsFiresHeavyHapticAt75MsAndDismissesAt360Ms() async {
        let clock = TestClock()
        let recorded = LockIsolated<[RecordedHaptic]>([])
        var saveCount = 0
        var dismissals = [Bool]()

        let controller = CloseSwipeController(clock: clock)
        controller.prefersReducedMotion = false
        controller.configure(
            hapticsClient: Self.makeHapticsClient(recorded: recorded),
            onSaveProgress: { saveCount += 1 },
            onDismiss: { dismissals.append($0) }
        )

        #expect(controller.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        ))
        _ = controller.update(translation: CGSize(width: 0, height: 100))
        recorded.withValue({ $0.removeAll() })

        // Release at 0 ms: progress saved immediately, pop haptic deferred, dismissal pending.
        controller.end()
        #expect(controller.isPopping)
        #expect(controller.popStartDate != nil)
        #expect(saveCount == 1)
        #expect(recorded.value.isEmpty)
        #expect(dismissals.isEmpty)

        // Further touches and cancellations are ignored during pop.
        #expect(!controller.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        ))
        controller.cancel()
        #expect(controller.isPopping)

        // Before 75 ms: still no pop haptic.
        await clock.advance(by: .milliseconds(74))
        #expect(recorded.value.isEmpty)
        #expect(dismissals.isEmpty)

        // At 75 ms: heavy haptic (1.0) fires.
        await clock.advance(by: .milliseconds(1))
        #expect(recorded.value == [RecordedHaptic(impact: .heavy, intensity: 1.0)])
        #expect(dismissals.isEmpty)

        // Just before 360 ms: still popping.
        await clock.advance(by: .milliseconds(284))
        #expect(controller.isPopping)
        #expect(dismissals.isEmpty)

        // At 360 ms: dismisses with animation.
        await clock.advance(by: .milliseconds(1))
        #expect(!controller.isPopping)
        #expect(controller.popStartDate == nil)
        #expect(dismissals == [true])
    }

    @MainActor
    @Test
    func reduceMotionPopFiresHapticAtReleaseAndDismissesAt150Ms() async {
        let clock = TestClock()
        let recorded = LockIsolated<[RecordedHaptic]>([])
        var saveCount = 0
        var dismissals = [Bool]()

        let controller = CloseSwipeController(clock: clock)
        controller.prefersReducedMotion = true
        controller.configure(
            hapticsClient: Self.makeHapticsClient(recorded: recorded),
            onSaveProgress: { saveCount += 1 },
            onDismiss: { dismissals.append($0) }
        )

        #expect(controller.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        ))
        _ = controller.update(translation: CGSize(width: 0, height: 100))
        recorded.withValue({ $0.removeAll() })

        controller.end()
        #expect(saveCount == 1)
        #expect(recorded.value == [RecordedHaptic(impact: .heavy, intensity: 1.0)])
        #expect(dismissals.isEmpty)

        await clock.advance(by: .milliseconds(149))
        #expect(dismissals.isEmpty)

        await clock.advance(by: .milliseconds(1))
        #expect(!controller.isPopping)
        #expect(dismissals == [true])
    }

    @MainActor
    @Test
    func inactiveSceneCancelsPopAndDismissesImmediatelyWithoutAnimation() async {
        let clock = TestClock()
        let recorded = LockIsolated<[RecordedHaptic]>([])
        var dismissals = [Bool]()

        let controller = CloseSwipeController(clock: clock)
        controller.prefersReducedMotion = false
        controller.configure(
            hapticsClient: Self.makeHapticsClient(recorded: recorded),
            onSaveProgress: {},
            onDismiss: { dismissals.append($0) }
        )

        #expect(controller.begin(
            at: Self.centerOrigin,
            containerWidth: Self.containerWidth,
            mode: .horizontalSwipeDown,
            guards: .eligible
        ))
        _ = controller.update(translation: CGSize(width: 0, height: 100))
        recorded.withValue({ $0.removeAll() })

        controller.end()
        await clock.advance(by: .milliseconds(40))
        controller.cancelPopForInactiveScene()

        #expect(!controller.isPopping)
        #expect(dismissals == [false])

        // Advancing past 75 ms and 360 ms emits neither the cancelled haptic nor a second dismiss.
        await clock.advance(by: .milliseconds(400))
        #expect(recorded.value.isEmpty)
        #expect(dismissals == [false])
    }
}
