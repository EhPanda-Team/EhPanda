import Resources
public import SwiftUI

/// Drives a single container-synchronized shimmer sweep, disables hit testing, and exposes one VoiceOver `"Loading"`
/// element for all descendant skeleton placeholders.
public struct SkeletonContainer<Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.skeletonAnimationDisabled) private var animationDisabled
    @Environment(\.layoutDirection) private var layoutDirection

    private let label: LocalizedStringResource
    private let suppressesAccessibilityContainer: Bool
    private let content: Content

    public init(
        label: LocalizedStringResource? = nil,
        suppressesAccessibilityContainer: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.label = label ?? .RLocalizable.loading
        self.suppressesAccessibilityContainer = suppressesAccessibilityContainer
        self.content = content()
    }

    private var shouldAnimateShimmer: Bool {
        SkeletonSurfacePolicy.shouldAnimateShimmer(
            isReduceMotionEnabled: reduceMotion,
            animationDisabled: animationDisabled
        )
    }

    public var body: some View {
        containerBody
            .modifier(
                SkeletonAccessibilityModifier(
                    label: label,
                    suppressesContainer: suppressesAccessibilityContainer
                )
            )
            .allowsHitTesting(false)
    }

    @ViewBuilder private var containerBody: some View {
        if shouldAnimateShimmer {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                let phase = SkeletonSurfacePolicy.phase(
                    forElapsedSeconds: context.date.timeIntervalSinceReferenceDate,
                    isRTL: layoutDirection == .rightToLeft
                )
                content
                    .environment(\.skeletonShimmerPhase, phase)
            }
        } else {
            content
                .environment(\.skeletonShimmerPhase, nil)
        }
    }
}

private struct SkeletonAccessibilityModifier: ViewModifier {
    let label: LocalizedStringResource
    let suppressesContainer: Bool

    func body(content: Content) -> some View {
        if suppressesContainer {
            content.accessibilityHidden(true)
        } else {
            // Hide the skeleton subtree (including UIKit-backed List/Form views) and expose a single
            // SwiftUI overlay node so VoiceOver always sees one "Loading…" element with the exact frame.
            content
                .accessibilityHidden(true)
                .overlay {
                    Color.clear
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(label)
                }
        }
    }
}

/// Swaps between a skeleton placeholder and loaded content with a brisk `0.2 s` ease-out crossfade (or instant swap
/// under Reduce Motion), keeping motion gating centralized inside `AppComponents`.
public struct SkeletonSwapView<Content: View, Skeleton: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let isShowingSkeleton: Bool
    private let skeleton: Skeleton
    private let content: Content

    public init(
        isShowingSkeleton: Bool,
        @ViewBuilder skeleton: () -> Skeleton,
        @ViewBuilder content: () -> Content
    ) {
        self.isShowingSkeleton = isShowingSkeleton
        self.skeleton = skeleton()
        self.content = content()
    }

    public var body: some View {
        ZStack(alignment: .top) {
            if isShowingSkeleton {
                skeleton
                    .transition(.opacity)
            } else {
                content
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: isShowingSkeleton)
    }
}

private struct SkeletonOverlayModifier<Skeleton: View>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let isShowing: Bool
    let skeleton: () -> Skeleton

    func body(content: Content) -> some View {
        content
            .opacity(isShowing ? 0 : 1)
            .allowsHitTesting(!isShowing)
            .accessibilityHidden(true, isEnabled: isShowing)
            .overlay(alignment: .top) {
                if isShowing {
                    skeleton()
                        .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: isShowing)
    }
}

public extension View {
    /// Overlays a skeleton placeholder while `isShowing` is `true`, keeping the underlying view's identity intact
    /// and swapping with a brisk `0.2 s` ease-out crossfade (or instantaneously under Reduce Motion).
    func skeletonOverlay<Skeleton: View>(
        isShowing: Bool,
        @ViewBuilder skeleton: @escaping () -> Skeleton
    ) -> some View {
        modifier(SkeletonOverlayModifier(isShowing: isShowing, skeleton: skeleton))
    }
}
