import AnalyticsClient
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import HapticsClient
@testable import ReadingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@Reducer
private struct EscapeHostReducer {
    @ObservableState
    struct State: Equatable {
        var reading: ReadingReducer.State
        var dismissed = false
    }

    enum Action {
        case reading(ReadingReducer.Action)
    }

    var body: some ReducerOf<Self> {
        Scope(\.reading, action: \.reading, ReadingReducer.init)
        Reduce { state, action in
            if case .reading(.onPerformDismiss) = action {
                state.dismissed = true
            }
            return .none
        }
    }
}

@MainActor
@Suite(.accessibilityRuntime)
struct SwipeCloseAccessibilityTests {
    private static let viewport = CGSize(width: 393, height: 852)

    private struct BubbleConfig: Sendable {
        let name: String
        let snapshot: CloseSwipeSnapshot
        let colorScheme: ColorScheme
        let increasedContrast: Bool
        let reducedMotion: Bool
        let reducedTransparency: Bool
    }

    private static let horizontalTracking = CloseSwipeSnapshot(
        isVisible: true,
        origin: CGPoint(x: 196, y: 260),
        edge: nil,
        progress: 0.55,
        diameter: 39.8,
        isArmed: false,
        pullDistance: 56.4
    )

    private static let horizontalArmed = CloseSwipeSnapshot(
        isVisible: true,
        origin: CGPoint(x: 196, y: 260),
        edge: nil,
        progress: 1,
        diameter: 56,
        isArmed: true,
        pullDistance: 96
    )

    private static let verticalLeftArmed = CloseSwipeSnapshot(
        isVisible: true,
        origin: CGPoint(x: 10, y: 420),
        edge: .left,
        progress: 1,
        diameter: 56,
        isArmed: true,
        pullDistance: 96
    )

    private static let verticalRightTracking = CloseSwipeSnapshot(
        isVisible: true,
        origin: CGPoint(x: 385, y: 420),
        edge: .right,
        progress: 0.4,
        diameter: 34.4,
        isArmed: false,
        pullDistance: 43.2
    )

    private static let bubbleConfigs: [BubbleConfig] = [
        BubbleConfig(
            name: "light horizontal tracking",
            snapshot: horizontalTracking,
            colorScheme: .light,
            increasedContrast: false,
            reducedMotion: false,
            reducedTransparency: false
        ),
        BubbleConfig(
            name: "dark horizontal armed",
            snapshot: horizontalArmed,
            colorScheme: .dark,
            increasedContrast: false,
            reducedMotion: false,
            reducedTransparency: false
        ),
        BubbleConfig(
            name: "vertical left armed reduce motion",
            snapshot: verticalLeftArmed,
            colorScheme: .dark,
            increasedContrast: false,
            reducedMotion: true,
            reducedTransparency: false
        ),
        BubbleConfig(
            name: "vertical right tracking increased contrast",
            snapshot: verticalRightTracking,
            colorScheme: .light,
            increasedContrast: true,
            reducedMotion: false,
            reducedTransparency: false
        ),
        BubbleConfig(
            name: "dark armed reduce transparency",
            snapshot: horizontalArmed,
            colorScheme: .dark,
            increasedContrast: false,
            reducedMotion: false,
            reducedTransparency: true
        )
    ]

    @Test
    func bubbleOverlayExposesZeroAccessibilityElementsAcrossStates() throws {
        for config in Self.bubbleConfigs {
            let controller = CloseSwipeController(initialSnapshot: config.snapshot)
            let view = ZStack {
                Color.clear
                SwipeCloseBubbleView(
                    controller: controller,
                    overrides: SwipeCloseAppearanceOverrides(
                        reducedMotion: config.reducedMotion,
                        reducedTransparency: config.reducedTransparency,
                        increasedContrast: config.increasedContrast
                    )
                )
            }
            .frame(width: Self.viewport.width, height: Self.viewport.height)
            .environment(\.colorScheme, config.colorScheme)

            let exposedCount = try AccessibilityElements.read(of: view, size: Self.viewport) { elements, root in
                elements.filter({ element in
                    element !== root && element.isAccessibilityElement
                }).count
            }
            #expect(exposedCount == 0, "Expected zero accessibility elements for \(config.name)")
        }
    }

    @Test
    func readingViewExposesEscapeActionAndPreservesCloseButton() throws {
        let suiteName = "ehpanda.test.swipe-close-escape.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let impacts = LockIsolated<[HapticImpact]>([])
        try withDependencies {
            $0.defaultAppStorage = defaults
            $0.analyticsClient = .noop
            $0.hapticsClient = HapticsClient(
                generateFeedback: { impact in impacts.withValue({ $0.append(impact) }) },
                generateNotificationFeedback: { _ in }
            )
        } operation: {
            var readingState = ReadingReducer.State(gallery: .preview)
            readingState.showsPanel = true
            let store = Store(
                initialState: EscapeHostReducer.State(reading: readingState),
                reducer: EscapeHostReducer.init
            )
            let view = ReadingView(store: store.scope(\.reading, action: \.reading))
                .environment(\.locale, Locale(identifier: "en_US"))

            let result = try AccessibilityElements.read(of: view, size: Self.viewport) { elements -> (
                hasClose: Bool,
                escaped: Bool
            ) in
                let hasClose = elements.contains(where: { element in
                    element.isAccessibilityElement && element.accessibilityLabel == "Close"
                })
                let escaped = elements.reversed().contains(where: { element in
                    element.accessibilityPerformEscape()
                })
                return (hasClose: hasClose, escaped: escaped)
            }

            #expect(result.hasClose, "Expected visible Close button to stay accessible")
            #expect(result.escaped, "Expected ReadingView root to handle accessibility escape action")
            #expect(store.dismissed, "Expected accessibility escape to send .onPerformDismiss")
        }
    }

    @Test
    func willDismissBySwipeCloseSuppressesTrailingLightDismissHaptic() async throws {
        let suiteName = "ehpanda.test.swipe-close-haptic.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let impacts = LockIsolated<[HapticImpact]>([])
        await withDependencies {
            $0.defaultAppStorage = defaults
            $0.analyticsClient = .noop
            $0.hapticsClient = HapticsClient(
                generateFeedback: { impact in impacts.withValue({ $0.append(impact) }) },
                generateNotificationFeedback: { _ in }
            )
        } operation: {
            let store = TestStore(
                initialState: ReadingReducer.State(gallery: .preview),
                reducer: ReadingReducer.init
            )
            await store.send(.willDismissBySwipeClose) {
                $0.suppressesNextDismissHaptic = true
            }
            await store.send(.onPerformDismiss) {
                $0.suppressesNextDismissHaptic = false
            }
            #expect(impacts.value.isEmpty)

            // Subsequent normal dismiss still emits .light haptic.
            await store.send(.onPerformDismiss)
            #expect(impacts.value == [.light])
        }
    }
}
