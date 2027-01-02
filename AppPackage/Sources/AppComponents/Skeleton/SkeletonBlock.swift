import AppTools
public import SwiftUI

/// Base skeleton placeholder shape that follows platform contrast, visionOS glass, and synchronized shimmer.
public struct SkeletonBlock<S: Shape>: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.skeletonShimmerPhase) private var shimmerPhase

    private let shape: S
    private let usesSecondaryFill: Bool

    public init(_ shape: S, usesSecondaryFill: Bool = false) {
        self.shape = shape
        self.usesSecondaryFill = usesSecondaryFill
    }

    private var appearance: SkeletonSurfaceAppearance {
        SkeletonSurfacePolicy.appearance(
            isVisionOS: SkeletonSurfacePolicy.isCurrentPlatformVisionOS,
            isDark: colorScheme == .dark,
            increasedContrast: colorSchemeContrast == .increased,
            reduceTransparency: reduceTransparency
        )
    }

    private var fillColor: Color {
        if usesSecondaryFill, appearance.baseFill == .tertiaryFill {
            return appearance.baseFill.color.opacity(0.65)
        }
        return appearance.baseFill.color
    }

    private var highlightColor: Color {
        if SkeletonSurfacePolicy.isCurrentPlatformVisionOS || colorScheme == .dark {
            return .white.opacity(appearance.highlightOpacity)
        }
        return .black.opacity(appearance.highlightOpacity)
    }

    public var body: some View {
        shape
            .fill(fillColor)
            .overlay {
                if let shimmerPhase {
                    shimmerOverlay(phase: shimmerPhase)
                }
            }
            .overlay {
                if appearance.hasHairlineBorder {
                    shape.stroke(Color(system: .separator), lineWidth: 1)
                }
            }
            .clipShape(shape)
            .accessibilityHidden(true)
    }

    /// Computes the diagonal shimmer gradient endpoints, mirroring the tilt slope in RTL layout direction.
    public static func shimmerGradientPoints(
        phase: Double,
        layoutDirection: LayoutDirection
    ) -> (startPoint: UnitPoint, endPoint: UnitPoint) {
        // Sweep across [-0.4, 1.4] in UnitPoint coordinates at a 20 deg diagonal tilt.
        let bandHalfWidth = 0.28
        let tiltOffset = 0.364 * bandHalfWidth
        let signedTilt = layoutDirection == .rightToLeft ? -tiltOffset : tiltOffset
        let center = -0.4 + phase * 1.8
        let startPoint = UnitPoint(x: center - bandHalfWidth, y: 0.5 - signedTilt)
        let endPoint = UnitPoint(x: center + bandHalfWidth, y: 0.5 + signedTilt)
        return (startPoint: startPoint, endPoint: endPoint)
    }

    private func shimmerOverlay(phase: Double) -> some View {
        let points = Self.shimmerGradientPoints(phase: phase, layoutDirection: layoutDirection)
        return LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: highlightColor, location: 0.5),
                .init(color: .clear, location: 1)
            ],
            startPoint: points.startPoint,
            endPoint: points.endPoint
        )
    }
}

/// Dynamic Type-scaled text placeholder bar centered vertically in its scaled line box.
public struct SkeletonTextLine: View {
    @ScaledMetric private var barHeight: CGFloat
    @ScaledMetric private var lineBoxHeight: CGFloat
    @ScaledMetric private var cornerRadius: CGFloat

    private let width: CGFloat?
    private let maxWidth: CGFloat?
    private let widthFraction: CGFloat?
    private let alignment: Alignment
    private let usesSecondaryFill: Bool

    public init(
        _ style: SkeletonTextStyle = .headline,
        width: CGFloat? = nil,
        maxWidth: CGFloat? = nil,
        widthFraction: CGFloat? = nil,
        alignment: Alignment = .leading,
        usesSecondaryFill: Bool = false
    ) {
        self.width = width
        self.maxWidth = maxWidth
        self.widthFraction = widthFraction
        self.alignment = alignment
        self.usesSecondaryFill = usesSecondaryFill
        _barHeight = ScaledMetric(wrappedValue: style.baseBarHeight, relativeTo: style.fontTextStyle)
        _lineBoxHeight = ScaledMetric(wrappedValue: style.lineBoxHeight, relativeTo: style.fontTextStyle)
        _cornerRadius = ScaledMetric(wrappedValue: style.cornerRadius, relativeTo: style.fontTextStyle)
    }

    public var body: some View {
        Group {
            if let width {
                bar
                    .frame(width: width, height: barHeight)
            } else if let widthFraction {
                SkeletonFractionLayout(fraction: widthFraction, alignment: alignment) {
                    bar
                        .frame(maxWidth: maxWidth ?? .infinity, minHeight: barHeight, maxHeight: barHeight)
                }
            } else {
                bar
                    .frame(maxWidth: maxWidth ?? .infinity, minHeight: barHeight, maxHeight: barHeight)
            }
        }
        .frame(height: lineBoxHeight, alignment: .center)
        .accessibilityHidden(true)
    }

    private var bar: some View {
        SkeletonBlock(
            .rect(cornerRadius: cornerRadius, style: .continuous),
            usesSecondaryFill: usesSecondaryFill
        )
    }
}

/// Cover artwork placeholder matching `GalleryCover` fixed metrics or flexible grid aspect ratios.
public struct SkeletonCover: View {
    private enum Sizing {
        case fixed(style: GalleryCoverStyle, maximumHeight: CGFloat?, cornerRadius: CGFloat)
        case aspect(ratio: CGFloat, cornerRadius: CGFloat)
    }

    private let sizing: Sizing

    public init(
        style: GalleryCoverStyle,
        maximumHeight: CGFloat? = nil,
        cornerRadius: CGFloat = GalleryCover.cornerRadius
    ) {
        self.sizing = .fixed(style: style, maximumHeight: maximumHeight, cornerRadius: cornerRadius)
    }

    public init(
        aspectRatio: CGFloat? = nil,
        cornerRadius: CGFloat = 15
    ) {
        self.sizing = .aspect(ratio: aspectRatio ?? Defaults.ImageSize.coverAspect, cornerRadius: cornerRadius)
    }

    public var body: some View {
        switch sizing {
        case let .fixed(style, maximumHeight, cornerRadius):
            FixedSkeletonCover(style: style, maximumHeight: maximumHeight, cornerRadius: cornerRadius)
        case let .aspect(ratio, cornerRadius):
            SkeletonBlock(.rect(cornerRadius: cornerRadius, style: .continuous))
                .aspectRatio(ratio, contentMode: .fit)
                .accessibilityHidden(true)
        }
    }
}

private struct FixedSkeletonCover: View {
    @GalleryCoverMetrics private var size: CGSize
    private let cornerRadius: CGFloat

    init(style: GalleryCoverStyle, maximumHeight: CGFloat?, cornerRadius: CGFloat) {
        _size = GalleryCoverMetrics(style, maximumHeight: maximumHeight)
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        SkeletonBlock(.rect(cornerRadius: cornerRadius, style: .continuous))
            .frame(width: size.width, height: size.height)
            .accessibilityHidden(true)
    }
}

/// Pill or rounded-badge placeholder for tag chips, category labels, and count capsules.
public struct SkeletonPill: View {
    @ScaledMetric private var scaledHeight: CGFloat
    @ScaledMetric private var scaledCornerRadius: CGFloat

    private let width: CGFloat?
    private let hasFixedCornerRadius: Bool
    private let usesSecondaryFill: Bool

    public init(
        width: CGFloat? = nil,
        height: CGFloat = 22,
        cornerRadius: CGFloat? = nil,
        relativeTo textStyle: Font.TextStyle? = nil,
        usesSecondaryFill: Bool = false
    ) {
        self.width = width
        self.hasFixedCornerRadius = cornerRadius != nil
        self.usesSecondaryFill = usesSecondaryFill
        let metricStyle = textStyle ?? .body
        _scaledHeight = ScaledMetric(wrappedValue: height, relativeTo: metricStyle)
        _scaledCornerRadius = ScaledMetric(wrappedValue: cornerRadius ?? 0, relativeTo: metricStyle)
        // Store whether textStyle was nil by keeping unscaled values when nil via helper below.
        self.unscaledHeight = textStyle == nil ? height : nil
        self.unscaledCornerRadius = textStyle == nil ? cornerRadius : nil
    }

    private let unscaledHeight: CGFloat?
    private let unscaledCornerRadius: CGFloat?

    public var body: some View {
        let resolvedHeight = unscaledHeight ?? scaledHeight
        Group {
            if hasFixedCornerRadius {
                let resolvedRadius = unscaledCornerRadius ?? scaledCornerRadius
                SkeletonBlock(
                    .rect(cornerRadius: resolvedRadius, style: .continuous),
                    usesSecondaryFill: usesSecondaryFill
                )
            } else {
                SkeletonBlock(.capsule, usesSecondaryFill: usesSecondaryFill)
            }
        }
        .frame(width: width, height: resolvedHeight)
        .accessibilityHidden(true)
    }
}

/// Circular placeholder for action buttons, status dots, and trailing icons.
public struct SkeletonCircle: View {
    private let size: CGFloat
    private let usesSecondaryFill: Bool

    public init(size: CGFloat, usesSecondaryFill: Bool = false) {
        self.size = size
        self.usesSecondaryFill = usesSecondaryFill
    }

    public var body: some View {
        SkeletonBlock(.circle, usesSecondaryFill: usesSecondaryFill)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

private struct SkeletonFractionLayout: Layout {
    let fraction: CGFloat
    let alignment: Alignment

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let clamped = min(max(fraction, 0), 1)
        guard let proposedWidth = proposal.width, proposedWidth.isFinite else {
            return child.sizeThatFits(proposal)
        }
        let childSize = child.sizeThatFits(
            ProposedViewSize(width: proposedWidth * clamped, height: proposal.height)
        )
        return CGSize(width: proposedWidth, height: childSize.height)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        guard let child = subviews.first else { return }
        let clamped = min(max(fraction, 0), 1)
        let targetWidth = bounds.width * clamped
        let childProposal = ProposedViewSize(width: targetWidth, height: bounds.height)
        let childSize = child.sizeThatFits(childProposal)
        let xOffset: CGFloat = switch alignment.horizontal {
        case .center: (bounds.width - childSize.width) / 2
        case .trailing: bounds.width - childSize.width
        default: 0
        }
        let yOffset = (bounds.height - childSize.height) / 2
        child.place(
            at: CGPoint(x: bounds.minX + xOffset, y: bounds.minY + yOffset),
            anchor: .topLeading,
            proposal: childProposal
        )
    }
}
