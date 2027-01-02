import AppTools
public import SwiftUI

public extension EnvironmentValues {
    /// Freezes skeleton shimmer to its calm static state for deterministic visual snapshot captures.
    @Entry var skeletonAnimationDisabled = false
}

extension EnvironmentValues {
    /// Container-synchronized normalized shimmer phase in `0...1`; `nil` draws a static fill.
    @Entry var skeletonShimmerPhase: Double?
}

/// Surface fill and border policy resolved by ``SkeletonSurfacePolicy``.
public enum SkeletonBaseFill: Equatable, Sendable {
    case tertiaryFill
    case secondaryFill
    case elevatedSurface
}

/// Complete surface appearance resolved for a skeleton placeholder block.
public struct SkeletonSurfaceAppearance: Equatable, Sendable {
    public let baseFill: SkeletonBaseFill
    public let hasHairlineBorder: Bool
    public let highlightOpacity: Double

    public init(baseFill: SkeletonBaseFill, hasHairlineBorder: Bool, highlightOpacity: Double) {
        self.baseFill = baseFill
        self.hasHairlineBorder = hasHairlineBorder
        self.highlightOpacity = highlightOpacity
    }
}

/// Pure, platform-adaptive styling rules for skeleton placeholders matching `Skeleton-Spec`.
public enum SkeletonSurfacePolicy: Sendable {
    /// Linear shimmer cycle duration in seconds, synchronized across a container.
    public static let defaultCycleDuration: Double = 1.4
    /// Diagonal angle of the shimmer highlight band in degrees.
    public static let shimmerAngleDegrees: Double = 20

    /// Whether the current compilation target is visionOS.
    public static var isCurrentPlatformVisionOS: Bool {
        #if os(visionOS)
        true
        #else
        false
        #endif
    }

    /// Resolves whether a skeleton container should tick its diagonal shimmer sweep.
    public static func shouldAnimateShimmer(isReduceMotionEnabled: Bool, animationDisabled: Bool) -> Bool {
        !isReduceMotionEnabled && !animationDisabled
    }

    /// Resolves the normalized shimmer phase in `0..<1` (or `1.0 - phase` in RTL) for an elapsed timestamp.
    public static func phase(
        forElapsedSeconds elapsedSeconds: Double,
        cycleDuration: Double = defaultCycleDuration,
        isRTL: Bool = false
    ) -> Double {
        guard cycleDuration > 0, elapsedSeconds.isFinite else {
            return isRTL ? 1.0 : 0.0
        }
        let raw = elapsedSeconds.truncatingRemainder(dividingBy: cycleDuration) / cycleDuration
        let positive = raw < 0 ? raw + 1.0 : raw
        let wrapped = positive >= 1.0 ? 0.0 : positive
        return isRTL ? 1.0 - wrapped : wrapped
    }

    /// Resolves the base fill, hairline border, and highlight opacity for the active platform and accessibility state.
    public static func appearance(
        isVisionOS: Bool,
        isDark: Bool,
        increasedContrast: Bool,
        reduceTransparency: Bool
    ) -> SkeletonSurfaceAppearance {
        let highContrast = increasedContrast || reduceTransparency
        let baseFill: SkeletonBaseFill
        let hasHairlineBorder: Bool
        if isVisionOS {
            baseFill = highContrast ? .elevatedSurface : .secondaryFill
            hasHairlineBorder = highContrast
        } else {
            baseFill = highContrast ? .secondaryFill : .tertiaryFill
            hasHairlineBorder = false
        }

        let highlightOpacity = Self.highlightOpacity(
            isVisionOS: isVisionOS,
            isDark: isDark,
            increasedContrast: increasedContrast,
            reduceTransparency: reduceTransparency
        )
        return SkeletonSurfaceAppearance(
            baseFill: baseFill,
            hasHairlineBorder: hasHairlineBorder,
            highlightOpacity: highlightOpacity
        )
    }

    /// Resolves the restrained shimmer highlight opacity for Light, Dark, and visionOS glass appearances.
    public static func highlightOpacity(
        isVisionOS: Bool,
        isDark: Bool,
        increasedContrast: Bool,
        reduceTransparency: Bool
    ) -> Double {
        let restrained = increasedContrast || reduceTransparency
        if isVisionOS {
            return restrained ? 0.10 : 0.14
        }
        if isDark {
            return restrained ? 0.14 : 0.20
        }
        return restrained ? 0.06 : 0.10
    }
}

extension SkeletonBaseFill {
    var color: Color {
        switch self {
        case .tertiaryFill: Color(system: .tertiaryFill)
        case .secondaryFill: Color(system: .secondaryFill)
        case .elevatedSurface: Color(system: .secondaryBackground)
        }
    }
}

/// Text-line placeholder styles scaled against Dynamic Type to match real labels without layout shift.
public enum SkeletonTextStyle: Sendable, CaseIterable {
    case title2
    case title3
    case headline
    case callout
    case subheadline
    case footnote
    case caption
    case caption2

    /// Base placeholder bar height in points at `.large` Dynamic Type.
    public var baseBarHeight: CGFloat {
        switch self {
        case .title2: 20
        case .title3: 18
        case .headline: 16
        case .callout: 15
        case .subheadline: 14
        case .footnote: 12
        case .caption: 11
        case .caption2: 10
        }
    }

    /// Base line-box height in points at `.large` Dynamic Type, matching the typography scale.
    public var lineBoxHeight: CGFloat {
        switch self {
        case .title2: 28
        case .title3: 25
        case .headline: 22
        case .callout: 21
        case .subheadline: 20
        case .footnote: 18
        case .caption: 16
        case .caption2: 13
        }
    }

    /// Base corner radius in points at `.large` Dynamic Type.
    public var cornerRadius: CGFloat {
        switch self {
        case .title2: 6
        case .title3, .headline, .callout, .subheadline: 5
        case .footnote, .caption, .caption2: 4
        }
    }

    /// Corresponding SwiftUI text style used for `@ScaledMetric` scaling.
    public var fontTextStyle: Font.TextStyle {
        switch self {
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .callout: .callout
        case .subheadline: .subheadline
        case .footnote: .footnote
        case .caption: .caption
        case .caption2: .caption2
        }
    }
}
