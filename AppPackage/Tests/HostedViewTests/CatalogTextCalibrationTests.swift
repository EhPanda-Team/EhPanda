import CatalogTextSupport
import Foundation
import SwiftUI
import Testing
import UIKit

/// The catalog text measurement matches what SwiftUI lays out (D-32, V-8).
///
/// `CatalogText` ranks locales by CoreText widths, with no window. Its picks are only worth anything if those widths
/// are the widths a `Text` really takes, so five keys the pins render are hosted in every shipped locale at Large and
/// compared with the measurement within 1 pt. The CJK locales are the ones a font fallback could move.
///
/// A locale's five keys share one window, each text a fixed-size `Text` in a row of its own, so no width depends on
/// the others: one window a locale instead of one a key and locale. Every test of this target runs on the main actor,
/// and the time a test waits for it counts towards that test's time allowance, so a window this suite does not host
/// is time every other suite of the target gets back.
@MainActor
@Suite(.accessibilityRuntime)
struct CatalogTextCalibrationTests {
    nonisolated static let keys = [
        "Resources/Localizable/pages",
        "HomeFeature/Localizable/home_metadata_rating",
        "HomeFeature/Localizable/home_metadata_pages",
        "HomeFeature/Localizable/home_metadata_category",
        "SettingFeature/Localizable/app_activity_logs_view.run"
    ]
    private static let tolerance = 1.0
    private static let window = CGSize(width: 1000, height: 2000)

    /// One key's texts in a locale, in the style its role names.
    private struct Sample {
        let key: String
        let style: Style
        let weight: Weight?
        let texts: [String]
    }

    @Test(arguments: try CatalogStrings.load().locales)
    func theMeasuredWidthAgreesWithAHostedTextWithinOnePoint(locale: String) throws {
        let strings = try CatalogStrings.load()
        let roles = try CatalogTextRoles.load()
        let samples = try Self.keys.map { key in
            let role = try #require(roles.roles[roles.roleName(for: key)], "\(key) has no role.")
            let style = try #require(Self.styles[role.style], "\(key): \(role.style) is not a text style.")
            let texts = strings.variants(of: key, locale: locale, samples: roles.samples)
            try #require(!texts.isEmpty, "\(key) has no text in \(locale).")
            return Sample(key: key, style: style, weight: role.weight.flatMap({ Self.weights[$0] }), texts: texts)
        }

        let hosted = try Self.hostedWidths(of: samples, locale: locale)
        for (row, sample) in samples.enumerated() {
            for (index, text) in sample.texts.enumerated() {
                let measured = CatalogTextMeasure.width(
                    of: text, locale: locale, style: sample.style.uiKit, weight: sample.weight?.uiKit, size: .large
                )
                let width = try #require(
                    hosted[Self.identifier(row: row, index: index)],
                    "\(sample.key) in \(locale): no element was laid out for \(text)."
                )
                #expect(
                    abs(measured - Double(width)) <= Self.tolerance,
                    "\(sample.key) in \(locale), \"\(text)\": measured \(measured) pt, a hosted Text is \(width) pt."
                )
            }
        }
    }

    /// Each text in its own `fixedSize` `Text`, one under the other, and the width of each as an accessibility element,
    /// by its identifier.
    private static func hostedWidths(of samples: [Sample], locale: String) throws -> [String: CGFloat] {
        let content = VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(samples.enumerated()), id: \.offset) { row, sample in
                ForEach(Array(sample.texts.enumerated()), id: \.offset) { index, text in
                    Text(Self.tagged(text, locale: locale))
                        .font(.system(sample.style.swiftUI).weight(sample.weight?.swiftUI ?? .regular))
                        .fixedSize()
                        .accessibilityIdentifier(Self.identifier(row: row, index: index))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.dynamicTypeSize, .large)
        .environment(\.locale, Locale(identifier: locale))
        .environment(\.layoutDirection, LeadingEdge.direction(ofLocale: locale))
        return try AccessibilityElements.read(of: content, size: window) { elements in
            var widths = [String: CGFloat]()
            for element in elements {
                guard let identifier = AccessibilityElements.identifier(of: element),
                      identifier.hasPrefix("calibration_")
                else { continue }
                widths[identifier] = element.accessibilityFrame.width
            }
            return widths
        }
    }

    private static func identifier(row: Int, index: Int) -> String {
        "calibration_\(row)_\(index)"
    }

    /// The text tagged with its language, as a localized `Text` carries it. `Text(verbatim:)` has no language, so it
    /// takes the Han glyphs of the device language (22.67 pt for two characters at caption in the simulator, against 24
    /// for the same two characters in Simplified or Traditional Chinese); a `Text` made from a catalog key has them
    /// from its locale, which is what the measurement's language attribute models. Measured in 19-37.
    private static func tagged(_ text: String, locale: String) -> AttributedString {
        AttributedString(text, attributes: AttributeContainer().languageIdentifier(locale))
    }

    // MARK: Names

    private struct Style {
        let uiKit: UIFont.TextStyle
        let swiftUI: Font.TextStyle
    }

    private struct Weight {
        let uiKit: UIFont.Weight
        let swiftUI: Font.Weight
    }

    private static let styles: [String: Style] = [
        "largeTitle": Style(uiKit: .largeTitle, swiftUI: .largeTitle),
        "title1": Style(uiKit: .title1, swiftUI: .title),
        "title2": Style(uiKit: .title2, swiftUI: .title2),
        "title3": Style(uiKit: .title3, swiftUI: .title3),
        "headline": Style(uiKit: .headline, swiftUI: .headline),
        "subheadline": Style(uiKit: .subheadline, swiftUI: .subheadline),
        "body": Style(uiKit: .body, swiftUI: .body),
        "callout": Style(uiKit: .callout, swiftUI: .callout),
        "footnote": Style(uiKit: .footnote, swiftUI: .footnote),
        "caption1": Style(uiKit: .caption1, swiftUI: .caption),
        "caption2": Style(uiKit: .caption2, swiftUI: .caption2)
    ]

    private static let weights: [String: Weight] = [
        "ultraLight": Weight(uiKit: .ultraLight, swiftUI: .ultraLight),
        "thin": Weight(uiKit: .thin, swiftUI: .thin),
        "light": Weight(uiKit: .light, swiftUI: .light),
        "regular": Weight(uiKit: .regular, swiftUI: .regular),
        "medium": Weight(uiKit: .medium, swiftUI: .medium),
        "semibold": Weight(uiKit: .semibold, swiftUI: .semibold),
        "bold": Weight(uiKit: .bold, swiftUI: .bold),
        "heavy": Weight(uiKit: .heavy, swiftUI: .heavy),
        "black": Weight(uiKit: .black, swiftUI: .black)
    ]
}
