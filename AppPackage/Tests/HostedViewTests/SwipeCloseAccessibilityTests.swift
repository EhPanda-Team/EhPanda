import AnalyticsClient
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Foundation
import HapticsClient
import ImageLimitClient
@testable import ReadingFeature
import Sharing
import SwiftUI
import Testing
import UIKit
import VolumeButtonClient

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
        try withIsolatedAppStorage(named: "ehpanda.test.swipe-close-escape") { defaults in
            let impacts = LockIsolated<[HapticImpact]>([])
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.analyticsClient = .noop
                $0.cookieClient = .noop
                $0.imageLimitClient = .noop
                $0.volumeButtonClient = .noop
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

                let result = try AccessibilityElements.read(of: view, size: Self.viewport) { elements, root -> (
                    closeFrames: [CGRect],
                    escaped: Bool
                ) in
                    let space = try #require(root.window?.screen.coordinateSpace)
                    let closeFrames = elements
                        .filter({ element in
                            element.isAccessibilityElement && element.accessibilityLabel == "Close"
                        })
                        .map({ space.convert($0.accessibilityFrame, to: root) })
                    let escaped = elements.reversed().contains(where: { element in
                        element.accessibilityPerformEscape()
                    })
                    return (closeFrames: closeFrames, escaped: escaped)
                }

                #expect(!result.closeFrames.isEmpty, "Expected toolbar Close button to stay accessible")
                #expect(
                    result.closeFrames.allSatisfy({ $0.maxY < 160 }),
                    "Expected Close button only in the upper toolbar, not the lower panel: \(result.closeFrames)"
                )
                #expect(result.escaped, "Expected ReadingView root to handle accessibility escape action")
                #expect(store.dismissed, "Expected accessibility escape to send .onPerformDismiss")
            }
        }
    }

    @Test
    func popFramesExposeZeroAccessibilityElements() throws {
        let frames: [Double] = [0, 60, 105, 150, 195, 245, 295, 340]
        for elapsedMs in frames {
            for reducedMotion in [false, true] {
                let controller = CloseSwipeController(initialSnapshot: Self.horizontalArmed)
                let view = ZStack {
                    Color.clear
                    SwipeCloseBubbleView(
                        controller: controller,
                        overrides: SwipeCloseAppearanceOverrides(
                            reducedMotion: reducedMotion,
                            popElapsedMs: elapsedMs
                        )
                    )
                }
                .frame(width: Self.viewport.width, height: Self.viewport.height)

                let exposedCount = try AccessibilityElements.read(of: view, size: Self.viewport) { elements, root in
                    elements.filter({ element in
                        element !== root && element.isAccessibilityElement
                    }).count
                }
                #expect(exposedCount == 0, "Expected zero accessibility elements at \(elapsedMs) ms")
            }
        }
    }

    private struct PanelSnapshot: Sendable {
        let closeCount: Int
        let sliderMaxY: CGFloat
        let sliderValue: String?
    }

    @Test
    func controlPanelHasNoCloseButtonAndExpandsPreviewUpward() throws {
        let collapsed = ControlPanel(
            showsPanel: .constant(true),
            showsSliderPreview: .constant(false),
            sliderValue: .constant(5),
            isReversed: false,
            containerSize: Self.viewport,
            usesHalfWidth: false,
            range: 1...8,
            previewURLs: [:],
            fetchPreviewURLsAction: { _ in }
        )
        .frame(width: Self.viewport.width, height: Self.viewport.height)
        .environment(\.locale, Locale(identifier: "en_US"))

        let collapsedInfo = try AccessibilityElements.read(of: collapsed, size: Self.viewport) { elements, root in
            let space = try #require(root.window?.screen.coordinateSpace)
            let closeCount = elements.filter({
                $0.isAccessibilityElement && $0.accessibilityLabel == "Close"
            }).count
            let slider = try #require(elements.first(where: {
                $0.isAccessibilityElement && $0.accessibilityLabel == "Page"
            }))
            let frame = space.convert(slider.accessibilityFrame, to: root)
            return PanelSnapshot(closeCount: closeCount, sliderMaxY: frame.maxY, sliderValue: slider.accessibilityValue)
        }
        #expect(collapsedInfo.closeCount == 0)
        #expect(collapsedInfo.sliderValue == "5 of 8")

        let expanded = ControlPanel(
            showsPanel: .constant(true),
            showsSliderPreview: .constant(true),
            sliderValue: .constant(5),
            isReversed: false,
            containerSize: Self.viewport,
            usesHalfWidth: false,
            range: 1...8,
            previewURLs: [:],
            fetchPreviewURLsAction: { _ in }
        )
        .frame(width: Self.viewport.width, height: Self.viewport.height)
        .environment(\.locale, Locale(identifier: "en_US"))

        let expandedSliderMaxY = try AccessibilityElements.read(of: expanded, size: Self.viewport) { elements, root in
            let space = try #require(root.window?.screen.coordinateSpace)
            let slider = try #require(elements.first(where: {
                $0.isAccessibilityElement && $0.accessibilityLabel == "Page"
            }))
            return space.convert(slider.accessibilityFrame, to: root).maxY
        }
        #expect(abs(expandedSliderMaxY - collapsedInfo.sliderMaxY) < 1.5)
    }

    @Test
    func willDismissBySwipeCloseSuppressesTrailingLightDismissHaptic() async throws {
        try await withIsolatedAppStorage(named: "ehpanda.test.swipe-close-haptic") { defaults in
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
}
