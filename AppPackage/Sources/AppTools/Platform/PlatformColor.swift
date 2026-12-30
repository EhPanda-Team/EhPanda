public import SwiftUI
#if canImport(UIKit)
import UIKit

/// The platform's color: `UIColor` on iOS and visionOS, `NSColor` on macOS.
package typealias PlatformColor = UIColor

extension Color {
    package init(platformColor: PlatformColor) {
        self.init(uiColor: platformColor)
    }

    /// A system color: on iOS and visionOS exactly the UIKit constant each call site named before.
    public init(system: SystemColor) {
        self.init(uiColor: system.platformColor)
    }

    /// A color that is `light` in the light interface style and `dark` in the dark one.
    public init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { traits in
            UIColor(traits.userInterfaceStyle == .dark ? dark : light).resolvedColor(with: traits)
        })
    }

    /// The color's sRGB components in the current environment, nil when UIKit cannot read them.
    var colorComponents: RGBA? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard UIColor(self).getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }
        return RGBA(red: red, green: green, blue: blue, alpha: alpha)
    }

    /// Neutral unemphasized selection background for suggestion menus and rows.
    public static var platformNeutralSelection: Color {
        Color(system: .secondaryFill)
    }
}

extension SystemColor {
    var platformColor: PlatformColor {
        switch self {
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
}
#elseif canImport(AppKit)
import AppKit

package typealias PlatformColor = NSColor

extension Color {
    package init(platformColor: PlatformColor) {
        self.init(nsColor: platformColor)
    }

    /// A system color: the AppKit constant where AppKit has one, else the iOS values of ``SystemColor/table`` (D-23).
    public init(system: SystemColor) {
        self.init(nsColor: system.platformColor)
    }

    /// A color that is `light` in the light appearance and `dark` in the dark one.
    public init(light: Color, dark: Color) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(isDark ? dark : light)
        })
    }

    /// The color's sRGB components in the current environment, nil when AppKit cannot convert them.
    var colorComponents: RGBA? {
        guard let converted = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        converted.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return RGBA(red: red, green: green, blue: blue, alpha: alpha)
    }

    /// Neutral unemphasized selection background for suggestion menus and rows.
    public static var platformNeutralSelection: Color {
        Color(nsColor: .unemphasizedSelectedContentBackgroundColor)
    }
}

extension SystemColor {
    var platformColor: PlatformColor {
        switch self {
        case .separator: .separatorColor
        case .darkGray: .darkGray
        case .lightGray: .lightGray
        case .teal: .systemTeal
        case .indigo: .systemIndigo
        case .purple: .systemPurple
        case .gray, .gray2, .gray3, .gray4, .gray5, .gray6, .secondaryBackground, .groupedBackground,
             .secondaryGroupedBackground, .secondaryFill, .tertiaryFill:
            fixedColor
        }
    }

    /// The dynamic color of ``table``: its light values in the light appearance, its dark values in the dark one.
    private var fixedColor: PlatformColor {
        guard let values = Self.table[self] else { return .gray }
        return NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let value = isDark ? values.dark : values.light
            return NSColor(srgbRed: value.red, green: value.green, blue: value.blue, alpha: value.alpha)
        }
    }
}
#endif
