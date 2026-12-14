/// The system colors shared code names, one case per UIKit system color the sources use. `Color(system:)` turns a
/// case into the platform's color: on iOS and visionOS the UIKit constant of the same meaning, on macOS the AppKit
/// constant where AppKit has one, else the fixed values of ``table``.
public enum SystemColor: Sendable, CaseIterable {
    case gray, gray2, gray3, gray4, gray5, gray6
    case secondaryBackground, groupedBackground, secondaryGroupedBackground
    case secondaryFill, tertiaryFill
    case separator, darkGray, lightGray
    case teal, indigo, purple
}

/// One color as sRGB components in 0...1, with alpha.
struct SystemColorValue: Equatable {
    let red: Double
    let green: Double
    let blue: Double
    var alpha: Double = 1

    init(_ red: Int, _ green: Int, _ blue: Int, alpha: Double = 1) {
        self.red = Double(red) / 255
        self.green = Double(green) / 255
        self.blue = Double(blue) / 255
        self.alpha = alpha
    }
}

extension SystemColor {
    /// The light and dark sRGB values of the colors AppKit has no constant for: the numbered grays, the backgrounds
    /// and the fills. They are the iOS values (D-23), so the macOS app draws the same gray as the iPhone app; a test
    /// on iOS resolves the UIKit constant of every entry and compares it with these numbers.
    static let table: [SystemColor: (light: SystemColorValue, dark: SystemColorValue)] = [
        .gray: (SystemColorValue(142, 142, 147), SystemColorValue(142, 142, 147)),
        .gray2: (SystemColorValue(174, 174, 178), SystemColorValue(99, 99, 102)),
        .gray3: (SystemColorValue(199, 199, 204), SystemColorValue(72, 72, 74)),
        .gray4: (SystemColorValue(209, 209, 214), SystemColorValue(58, 58, 60)),
        .gray5: (SystemColorValue(229, 229, 234), SystemColorValue(44, 44, 46)),
        .gray6: (SystemColorValue(242, 242, 247), SystemColorValue(28, 28, 30)),
        .secondaryBackground: (SystemColorValue(242, 242, 247), SystemColorValue(28, 28, 30)),
        .groupedBackground: (SystemColorValue(242, 242, 247), SystemColorValue(0, 0, 0)),
        .secondaryGroupedBackground: (SystemColorValue(255, 255, 255), SystemColorValue(28, 28, 30)),
        .secondaryFill: (SystemColorValue(120, 120, 128, alpha: 0.16), SystemColorValue(120, 120, 128, alpha: 0.32)),
        .tertiaryFill: (SystemColorValue(118, 118, 128, alpha: 0.12), SystemColorValue(118, 118, 128, alpha: 0.24))
    ]
}
