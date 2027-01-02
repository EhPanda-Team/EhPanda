import AppComponents
import Foundation
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct AppComponentsRTLAndLayoutTests {
    // MARK: - U5: SkeletonBlock RTL Shimmer Tilt

    @Test
    func skeletonShimmerGradientSlopeMirrorsAcrossLTRAndRTL() {
        let ltr = SkeletonBlock<Rectangle>.shimmerGradientPoints(phase: 0.5, layoutDirection: .leftToRight)
        let rtl = SkeletonBlock<Rectangle>.shimmerGradientPoints(phase: 0.5, layoutDirection: .rightToLeft)

        #expect(ltr.startPoint.y < ltr.endPoint.y)
        #expect(ltr.startPoint.y < 0.5)
        #expect(ltr.endPoint.y > 0.5)

        #expect(rtl.startPoint.y > rtl.endPoint.y)
        #expect(rtl.startPoint.y > 0.5)
        #expect(rtl.endPoint.y < 0.5)
    }

    @Test(arguments: [0.0, 0.25, 0.5, 0.75, 1.0])
    func skeletonShimmerGradientPointsMirrorSymmetricallyAcrossPhases(phase: Double) {
        let ltr = SkeletonBlock<Rectangle>.shimmerGradientPoints(phase: phase, layoutDirection: .leftToRight)
        let rtl = SkeletonBlock<Rectangle>.shimmerGradientPoints(phase: phase, layoutDirection: .rightToLeft)

        #expect(abs(ltr.startPoint.x - rtl.startPoint.x) < 1e-12)
        #expect(abs(ltr.endPoint.x - rtl.endPoint.x) < 1e-12)
        #expect(abs((ltr.startPoint.y - 0.5) + (rtl.startPoint.y - 0.5)) < 1e-12)
        #expect(abs((ltr.endPoint.y - 0.5) + (rtl.endPoint.y - 0.5)) < 1e-12)
    }

    // MARK: - TitleWidowGuard

    @Test(arguments: ["th", "ja", "zh"])
    func titleWidowGuardSkipsNonSpaceDelimitedLanguages(languageCode: String) {
        let title = "First Second Third"
        let result = TitleWidowGuard.guarded(title, languageCode: languageCode) { _ in
            true
        }
        #expect(result == title)
    }

    @Test(arguments: ["de", "ru", "el", "en"])
    func titleWidowGuardJoinsFinalTwoWordsForSpaceDelimitedLanguages(languageCode: String) {
        let title = "Alpha Beta Gamma"
        let guarded = TitleWidowGuard.guarded(title, languageCode: languageCode) { _ in
            true
        }
        #expect(guarded == "Alpha Beta\(TitleWidowGuard.noBreakSpace)Gamma")

        let unguarded = TitleWidowGuard.guarded(title, languageCode: languageCode) { _ in
            false
        }
        #expect(unguarded == title)
    }

    // MARK: - U3 & Category Contracts

    @Test
    func categoryViewRequiresExactlyTenFilterBindings() {
        let tooFew = Array(repeating: Binding.constant(false), count: 9)
        let exact = Array(repeating: Binding.constant(false), count: 10)
        let tooMany = Array(repeating: Binding.constant(false), count: 11)

        #expect(CategoryView(bindings: []) == nil)
        #expect(CategoryView(bindings: tooFew) == nil)
        #expect(CategoryView(bindings: exact) != nil)
        #expect(CategoryView(bindings: tooMany) == nil)
    }

    @Test
    func directionalSymbolsAndCategoryAdaptiveWrappingAreMaintainedInSource() throws {
        let componentsDir = try appComponentsSourceDirectory()

        let modifiers = try String(
            contentsOf: componentsDir.appending(path: "ViewModifiers.swift"),
            encoding: .utf8
        )
        #expect(modifiers.contains(".chevronForward"))
        #expect(modifiers.contains(".arrowUpForward"))
        #expect(!modifiers.contains(".chevronRight"))
        #expect(!modifiers.contains(".arrowUpRight"))

        let categoryView = try String(
            contentsOf: componentsDir.appending(path: "CategoryView.swift"),
            encoding: .utf8
        )
        #expect(categoryView.contains("EdgeInsets = .init(top: 2, leading: 4, bottom: 2, trailing: 4)"))
        #expect(categoryView.contains(".fixedSize(horizontal: false, vertical: true)"))
        #expect(categoryView.contains("dynamicTypeSize <= .large ? 2 : nil"))
    }

    private func appComponentsSourceDirectory(filePath: String = #filePath) throws -> URL {
        let packageRoot = URL(filePath: filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return packageRoot.appending(path: "Sources/AppComponents")
    }
}
