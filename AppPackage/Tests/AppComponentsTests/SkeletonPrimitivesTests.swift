import AppComponents
import Foundation
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct SkeletonPrimitivesTests {
    @Test
    func shimmerAnimationRequiresMotionAndEnabledSnapshots() {
        #expect(SkeletonSurfacePolicy.shouldAnimateShimmer(isReduceMotionEnabled: false, animationDisabled: false))
        #expect(!SkeletonSurfacePolicy.shouldAnimateShimmer(isReduceMotionEnabled: true, animationDisabled: false))
        #expect(!SkeletonSurfacePolicy.shouldAnimateShimmer(isReduceMotionEnabled: false, animationDisabled: true))
        #expect(!SkeletonSurfacePolicy.shouldAnimateShimmer(isReduceMotionEnabled: true, animationDisabled: true))
    }

    @Test
    func standardPlatformSurfaceStepsUpForContrastAndReduceTransparency() {
        for isDark in [false, true] {
            let standard = SkeletonSurfacePolicy.appearance(
                isVisionOS: false,
                isDark: isDark,
                increasedContrast: false,
                reduceTransparency: false
            )
            #expect(standard.baseFill == .tertiaryFill)
            #expect(!standard.hasHairlineBorder)

            let contrast = SkeletonSurfacePolicy.appearance(
                isVisionOS: false,
                isDark: isDark,
                increasedContrast: true,
                reduceTransparency: false
            )
            #expect(contrast.baseFill == .secondaryFill)
            #expect(!contrast.hasHairlineBorder)
            #expect(contrast.highlightOpacity <= standard.highlightOpacity)

            let transparency = SkeletonSurfacePolicy.appearance(
                isVisionOS: false,
                isDark: isDark,
                increasedContrast: false,
                reduceTransparency: true
            )
            #expect(transparency.baseFill == .secondaryFill)
            #expect(!transparency.hasHairlineBorder)
        }
    }

    @Test
    func visionOSSurfaceUsesGlassFillByDefaultAndOpaqueBorderedSurfaceUnderContrastFlags() {
        let defaultGlass = SkeletonSurfacePolicy.appearance(
            isVisionOS: true,
            isDark: true,
            increasedContrast: false,
            reduceTransparency: false
        )
        #expect(defaultGlass.baseFill == .secondaryFill)
        #expect(!defaultGlass.hasHairlineBorder)

        for (increasedContrast, reduceTransparency) in [(true, false), (false, true), (true, true)] {
            let elevated = SkeletonSurfacePolicy.appearance(
                isVisionOS: true,
                isDark: true,
                increasedContrast: increasedContrast,
                reduceTransparency: reduceTransparency
            )
            #expect(elevated.baseFill == .elevatedSurface)
            #expect(elevated.hasHairlineBorder)
            #expect(elevated.highlightOpacity < defaultGlass.highlightOpacity)
        }
    }

    @Test
    func shimmerPhaseWrapsMonotonicallyAndMirrorsInRTL() {
        let cycle = SkeletonSurfacePolicy.defaultCycleDuration
        let samples: [Double] = [0, 0.25, 0.7, 1.05, 1.39]
        var previousLTR: Double = -1

        for elapsed in samples {
            let ltr = SkeletonSurfacePolicy.phase(forElapsedSeconds: elapsed, cycleDuration: cycle, isRTL: false)
            let rtl = SkeletonSurfacePolicy.phase(forElapsedSeconds: elapsed, cycleDuration: cycle, isRTL: true)
            #expect(ltr >= 0 && ltr < 1)
            #expect(ltr > previousLTR)
            #expect(abs(rtl - (1.0 - ltr)) < 1e-12)
            previousLTR = ltr

            let wrapped = SkeletonSurfacePolicy.phase(
                forElapsedSeconds: elapsed + cycle,
                cycleDuration: cycle,
                isRTL: false
            )
            #expect(abs(wrapped - ltr) < 1e-12)
        }

        let boundary = SkeletonSurfacePolicy.phase(forElapsedSeconds: cycle, cycleDuration: cycle, isRTL: false)
        #expect(abs(boundary) < 1e-12)
    }

    @Test
    func textStylesArePositiveAndOrderedFromTitle2ToCaption2() {
        let expectedOrder: [SkeletonTextStyle] = [
            .title2,
            .title3,
            .headline,
            .callout,
            .subheadline,
            .footnote,
            .caption,
            .caption2
        ]
        #expect(SkeletonTextStyle.allCases == expectedOrder)

        for index in expectedOrder.indices {
            let style = expectedOrder[index]
            #expect(style.baseBarHeight > 0)
            #expect(style.lineBoxHeight > style.baseBarHeight)
            #expect(style.cornerRadius > 0)

            if index > 0 {
                let larger = expectedOrder[index - 1]
                #expect(larger.baseBarHeight > style.baseBarHeight)
                #expect(larger.lineBoxHeight > style.lineBoxHeight)
                #expect(larger.cornerRadius >= style.cornerRadius)
            }
        }
    }
}
