#if !os(visionOS)
import AppComponents
import AppTools
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

/// Compact translucent capsule displayed near the top edge while Vision text recognition runs on the visible page.
struct LiveTextScanCapsuleView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.skeletonAnimationDisabled) private var animationDisabled

    private var shouldAnimateShimmer: Bool {
        SkeletonSurfacePolicy.shouldAnimateShimmer(
            isReduceMotionEnabled: reduceMotion,
            animationDisabled: animationDisabled
        )
    }

    private var highlightColor: Color {
        let opacity = SkeletonSurfacePolicy.highlightOpacity(
            isVisionOS: false,
            isDark: colorScheme == .dark,
            increasedContrast: colorSchemeContrast == .increased,
            reduceTransparency: reduceTransparency
        )
        return (colorScheme == .dark ? Color.white : Color.black).opacity(opacity * 0.85)
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemSymbol: .textViewfinder)
                .font(.caption.weight(.medium))
            Text(.liveTextScanning)
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .platformGlassEffect(.regular, in: .capsule)
        .overlay {
            if shouldAnimateShimmer {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
                    let phase = SkeletonSurfacePolicy.phase(
                        forElapsedSeconds: context.date.timeIntervalSinceReferenceDate,
                        isRTL: layoutDirection == .rightToLeft
                    )
                    shimmerSweep(phase: phase)
                }
                .clipShape(.capsule)
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(.liveTextScanning)
    }

    private func shimmerSweep(phase: Double) -> some View {
        let bandHalfWidth = 0.28
        let tiltOffset = 0.364 * bandHalfWidth
        let center = -0.4 + phase * 1.8
        let startPoint = UnitPoint(x: center - bandHalfWidth, y: 0.5 - tiltOffset)
        let endPoint = UnitPoint(x: center + bandHalfWidth, y: 0.5 + tiltOffset)
        return LinearGradient(
            stops: [
                .init(color: .clear, location: 0),
                .init(color: highlightColor, location: 0.5),
                .init(color: .clear, location: 1)
            ],
            startPoint: startPoint,
            endPoint: endPoint
        )
    }
}
#endif
