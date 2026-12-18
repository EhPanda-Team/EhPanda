import AppModels
import ComposableArchitecture
import Foundation
import ReadingSettingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct ReadingSettingLandscapeWidthTests {
    private struct Element {
        let label: String
        let traits: UIAccessibilityTraits
        let value: String?
        let frame: CGRect
    }

    struct VisibilityCase: CustomTestStringConvertible, Sendable {
        let name: String
        let direction: ReadingDirection
        let matchOrientation: Bool
        let webtoonPref: Bool
        let galleryIsWebtoon: Bool
        let expectedVisible: Bool

        var testDescription: String { name }
    }

    private static let englishLocale = Locale(identifier: "en_US")
    private static let rowTitle = "Landscape Page Width"
    private static let matchOrientationTitle = "Match Screen Orientation"
    private static let footerText =
        "Landscape Page Width applies only when reading vertically in landscape, "
        + "either with Match Screen Orientation off or while viewing a webtoon. "
        + "At 100%, pages use the full width."

    nonisolated static let visibilityCases = [
        VisibilityCase(
            name: "vertical with orientation off",
            direction: .vertical,
            matchOrientation: false,
            webtoonPref: false,
            galleryIsWebtoon: false,
            expectedVisible: true
        ),
        VisibilityCase(
            name: "vertical with orientation on",
            direction: .vertical,
            matchOrientation: true,
            webtoonPref: false,
            galleryIsWebtoon: false,
            expectedVisible: true
        ),
        VisibilityCase(
            name: "rightToLeft with webtoon pref on outside webtoon",
            direction: .rightToLeft,
            matchOrientation: false,
            webtoonPref: true,
            galleryIsWebtoon: false,
            expectedVisible: false
        ),
        VisibilityCase(
            name: "leftToRight",
            direction: .leftToRight,
            matchOrientation: false,
            webtoonPref: false,
            galleryIsWebtoon: false,
            expectedVisible: false
        ),
        VisibilityCase(
            name: "rightToLeft with forced-vertical webtoon",
            direction: .rightToLeft,
            matchOrientation: false,
            webtoonPref: true,
            galleryIsWebtoon: true,
            expectedVisible: true
        )
    ]

    private static func read(
        setting: Setting,
        galleryIsWebtoon: Bool = false,
        dynamicTypeSize: DynamicTypeSize = .large,
        size: CGSize = CGSize(width: 393, height: 2_800)
    ) throws -> [Element] {
        let suiteName = "ehpanda.test.reading-setting-landscape-width.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        return try withDependencies {
            $0.defaultAppStorage = defaults
        } operation: {
            let state = ReadingSettingReducer.State(galleryIsWebtoon: galleryIsWebtoon)
            state.$setting.withLock({ $0 = setting })
            let store = Store(initialState: state, reducer: ReadingSettingReducer.init)
            let screen = NavigationStack {
                ReadingSettingView(store: store)
            }
            .environment(\.dynamicTypeSize, dynamicTypeSize)
            .environment(\.locale, englishLocale)

            return try AccessibilityElements.read(of: screen, size: size) { elements, root in
                let space = try #require(root.window?.screen.coordinateSpace)
                return elements.compactMap { element -> Element? in
                    guard let label = element.accessibilityLabel, !label.isEmpty else { return nil }
                    return Element(
                        label: label,
                        traits: element.accessibilityTraits,
                        value: element.accessibilityValue,
                        frame: space.convert(element.accessibilityFrame, to: root)
                    )
                }
            }
        }
    }

    @Test(arguments: visibilityCases)
    func rowAndFooterVisibilityMatchesReadingDirectionAndWebtoonLock(testCase: VisibilityCase) throws {
        var orientation = ReadingOrientationPreferences()
        orientation.isEnabled = testCase.matchOrientation
        let setting = Setting(
            readingDirection: testCase.direction,
            readingOrientation: orientation,
            alwaysReadsWebtoonsVertically: testCase.webtoonPref,
            landscapePageWidth: 60
        )

        let elements = try Self.read(setting: setting, galleryIsWebtoon: testCase.galleryIsWebtoon)
        let hasSlider = elements.contains(where: {
            $0.traits.contains(.adjustable) && $0.label == Self.rowTitle
        })
        let hasFooter = elements.contains(where: { $0.label == Self.footerText })

        #expect(hasSlider == testCase.expectedVisible, "Slider visibility mismatch for \(testCase.name)")
        #expect(hasFooter == testCase.expectedVisible, "Footer visibility mismatch for \(testCase.name)")
    }

    @Test
    func sliderExposesLocalizedLabelAndSpokenPercentageWithHiddenEndLabels() throws {
        let setting = Setting(readingDirection: .vertical, landscapePageWidth: 60)
        let elements = try Self.read(setting: setting)

        let slider = try #require(elements.first(where: {
            $0.traits.contains(.adjustable) && $0.label == Self.rowTitle
        }))
        #expect(slider.value == "60 percent")
        #expect(!elements.contains(where: { $0.label == "40%" }))
        #expect(!elements.contains(where: { $0.label == "100%" }))
    }

    @Test
    func accessibility5StacksSliderRowAndKeepsRowsNonZero() throws {
        let setting = Setting(readingDirection: .vertical, landscapePageWidth: 60)
        let elements = try Self.read(
            setting: setting,
            dynamicTypeSize: .accessibility5,
            size: CGSize(width: 393, height: 4_800)
        )

        let matchOrientation = try #require(elements.first(where: {
            $0.label == Self.matchOrientationTitle
        }))
        let titleText = try #require(elements.first(where: {
            $0.label == Self.rowTitle && !$0.traits.contains(.adjustable)
        }))
        let valueText = try #require(elements.first(where: { $0.label == "60%" }))
        let slider = try #require(elements.first(where: {
            $0.traits.contains(.adjustable) && $0.label == Self.rowTitle
        }))
        let footer = try #require(elements.first(where: { $0.label == Self.footerText }))

        #expect(matchOrientation.frame.width > 0 && matchOrientation.frame.height > 0)
        #expect(titleText.frame.width > 0 && titleText.frame.height > 0)
        #expect(valueText.frame.width > 0 && valueText.frame.height > 0)
        #expect(slider.frame.width > 0 && slider.frame.height > 0)
        #expect(footer.frame.width > 0 && footer.frame.height > 0)
        #expect(
            valueText.frame.minY >= titleText.frame.maxY - 1,
            "Expected value (\(valueText.frame)) to sit below title (\(titleText.frame)) at AX5"
        )
    }
}
