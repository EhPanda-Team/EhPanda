#if canImport(UIKit)
import SwiftUI
import Testing
import UIKit

@testable import AppTools

/// D-23: the iOS branch of `Color(system:)` is the UIKit constant each call site named before, and the fixed values
/// the macOS branch copies for the colors AppKit lacks equal what UIKit resolves today.
struct PlatformColorTests {
    private struct Components: Equatable {
        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double

        func isClose(to other: Components, within tolerance: Double = 1.0 / 255) -> Bool {
            abs(red - other.red) <= tolerance && abs(green - other.green) <= tolerance
                && abs(blue - other.blue) <= tolerance && abs(alpha - other.alpha) <= tolerance
        }
    }

    private static let styles: [UIUserInterfaceStyle] = [.light, .dark]

    /// The UIKit constant of each case, written out here so the test does not read the code it checks.
    private static func constant(_ color: SystemColor) -> UIColor {
        switch color {
        case .gray: .systemGray
        case .gray2: .systemGray2
        case .gray3: .systemGray3
        case .gray4: .systemGray4
        case .gray5: .systemGray5
        case .gray6: .systemGray6
        case .secondaryBackground: .secondarySystemBackground
        case .groupedBackground: .systemGroupedBackground
        case .secondaryGroupedBackground: .secondarySystemGroupedBackground
        case .secondaryFill: .secondarySystemFill
        case .tertiaryFill: .tertiarySystemFill
        case .separator: .separator
        case .darkGray: .darkGray
        case .lightGray: .lightGray
        case .teal: .systemTeal
        case .indigo: .systemIndigo
        case .purple: .systemPurple
        }
    }

    private static func components(of color: UIColor, in style: UIUserInterfaceStyle) -> Components {
        let resolved = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Components(red: red, green: green, blue: blue, alpha: alpha)
    }

    private static func components(of value: SystemColorValue) -> Components {
        Components(red: value.red, green: value.green, blue: value.blue, alpha: value.alpha)
    }

    @Test
    func theVocabularyHasEveryColorTheSourcesName() {
        #expect(SystemColor.allCases.count == 17)
    }

    @Test(arguments: SystemColor.allCases)
    func aSystemColorResolvesToItsUIKitConstantInLightAndDark(_ color: SystemColor) {
        for style in Self.styles {
            let expected = Self.components(of: Self.constant(color), in: style)
            let actual = Self.components(of: UIColor(Color(system: color)), in: style)
            #expect(actual.isClose(to: expected), "\(color) in \(style.rawValue)")
        }
    }

    @Test(arguments: SystemColor.allCases)
    func theColorOfAPlatformColorIsThatColor(_ color: SystemColor) {
        for style in Self.styles {
            let expected = Self.components(of: Self.constant(color), in: style)
            let actual = Self.components(of: UIColor(Color(platformColor: Self.constant(color))), in: style)
            #expect(actual.isClose(to: expected), "\(color) in \(style.rawValue)")
        }
    }

    @Test
    func theFixedValuesTheMacBranchCopiesEqualWhatUIKitResolves() {
        #expect(!SystemColor.table.isEmpty)
        for (color, values) in SystemColor.table {
            let light = Self.components(of: Self.constant(color), in: .light)
            let dark = Self.components(of: Self.constant(color), in: .dark)
            #expect(Self.components(of: values.light).isClose(to: light), "\(color) light")
            #expect(Self.components(of: values.dark).isClose(to: dark), "\(color) dark")
        }
    }

    @Test
    func everyColorAppKitLacksHasFixedValues() {
        let lacking: [SystemColor] = [
            .gray, .gray2, .gray3, .gray4, .gray5, .gray6, .secondaryBackground, .groupedBackground,
            .secondaryGroupedBackground, .secondaryFill, .tertiaryFill
        ]
        #expect(Set(SystemColor.table.keys) == Set(lacking))
    }

    @Test
    func aLightAndDarkColorFollowsTheInterfaceStyle() {
        let color = Color(light: Color(system: .gray6), dark: Color(system: .gray3))
        for (style, base) in [(UIUserInterfaceStyle.light, SystemColor.gray6), (.dark, .gray3)] {
            let expected = Self.components(of: Self.constant(base), in: style)
            #expect(Self.components(of: UIColor(color), in: style).isClose(to: expected), "\(style.rawValue)")
        }
    }

    @Test
    func aCodedColorKeepsItsComponents() throws {
        let data = try JSONEncoder().encode(Color(red: 0.25, green: 0.5, blue: 0.75))
        let decoded = try JSONDecoder().decode(Color.self, from: data)
        let components = Self.components(of: UIColor(decoded), in: .light)
        #expect(Components(red: 0.25, green: 0.5, blue: 0.75, alpha: 1).isClose(to: components))
    }
}
#elseif canImport(AppKit)
import AppKit
import SwiftUI
import Testing

@testable import AppTools

/// macOS counterpart of `PlatformColorTests`: verifies `Color(system:)` and `Color(light:dark:)` resolve cleanly
/// under Aqua and Dark Aqua, and that the `SystemColor.table` colors resolve to their fixed sRGB values.
struct PlatformColorTests {
    private struct Components: Equatable {
        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double

        func isClose(to other: Components, within tolerance: Double = 1.0 / 255) -> Bool {
            abs(red - other.red) <= tolerance && abs(green - other.green) <= tolerance
                && abs(blue - other.blue) <= tolerance && abs(alpha - other.alpha) <= tolerance
        }
    }

    private static let appearances: [NSAppearance.Name] = [.aqua, .darkAqua]

    private static func components(of color: NSColor, in appearanceName: NSAppearance.Name) -> Components? {
        var resolved: NSColor?
        if let appearance = NSAppearance(named: appearanceName) {
            appearance.performAsCurrentDrawingAppearance {
                resolved = color.usingColorSpace(.sRGB)
            }
        }
        guard let resolved else { return nil }
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Components(red: red, green: green, blue: blue, alpha: alpha)
    }

    private static func components(of value: SystemColorValue) -> Components {
        Components(red: value.red, green: value.green, blue: value.blue, alpha: value.alpha)
    }

    @Test
    func theVocabularyHasEveryColorTheSourcesName() {
        #expect(SystemColor.allCases.count == 17)
    }

    @Test(arguments: SystemColor.allCases)
    func aSystemColorResolvesToSRGBInLightAndDark(_ color: SystemColor) throws {
        for appearance in Self.appearances {
            let resolved = try #require(
                Self.components(of: NSColor(Color(system: color)), in: appearance),
                "\(color) in \(appearance.rawValue)"
            )
            #expect((0...1).contains(resolved.alpha))
        }
    }

    @Test
    func colorsAppKitLacksResolveToTableValuesInLightAndDark() throws {
        for (color, values) in SystemColor.table {
            let light = try #require(Self.components(of: NSColor(Color(system: color)), in: .aqua))
            let dark = try #require(Self.components(of: NSColor(Color(system: color)), in: .darkAqua))
            #expect(light.isClose(to: Self.components(of: values.light)), "\(color) light")
            #expect(dark.isClose(to: Self.components(of: values.dark)), "\(color) dark")
        }
    }

    @Test
    func aLightAndDarkColorFollowsTheAppearance() throws {
        let color = Color(light: Color(system: .gray6), dark: Color(system: .gray3))
        for (appearance, base) in [(NSAppearance.Name.aqua, SystemColor.gray6), (.darkAqua, .gray3)] {
            let expected = try #require(Self.components(of: NSColor(Color(system: base)), in: appearance))
            let actual = try #require(Self.components(of: NSColor(color), in: appearance))
            #expect(actual.isClose(to: expected), "\(appearance.rawValue)")
        }
    }

    @Test
    func neutralSelectionBackgroundIsAchromaticInLightAndDark() throws {
        for appearance in Self.appearances {
            let resolved = try #require(
                Self.components(of: NSColor(Color.platformNeutralSelection), in: appearance),
                "\(appearance.rawValue)"
            )
            #expect(abs(resolved.red - resolved.green) <= 0.02)
            #expect(abs(resolved.green - resolved.blue) <= 0.02)
        }
    }

    @Test
    func aCodedColorKeepsItsComponents() throws {
        let data = try JSONEncoder().encode(Color(red: 0.25, green: 0.5, blue: 0.75))
        let decoded = try JSONDecoder().decode(Color.self, from: data)
        let components = try #require(Self.components(of: NSColor(decoded), in: .aqua))
        #expect(Components(red: 0.25, green: 0.5, blue: 0.75, alpha: 1).isClose(to: components))
    }
}
#endif
