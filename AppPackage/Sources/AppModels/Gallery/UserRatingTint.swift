import AppTools
public import SwiftUI

/// The colour the site draws the signed-in user's own rating in, named by the star class it puts on the rating
/// (`irr`, `irg`, `irb`). A gallery the user has not rated has none and its stars are the plain average.
public enum UserRatingTint: String, Codable, Equatable, Sendable {
    case red
    case green
    case blue
}

extension UserRatingTint {
    /// The colour the stars of this rating are drawn in, in the detail page's open rating row, the one place the
    /// user's own rating shows (design decision, 2026-11-21). The system's plain colours are too light on the white
    /// light-mode row (`.green` is about 2.2:1), so light mode takes darker values; dark mode takes the system's dark
    /// ones.
    public var color: Color {
        Color(light: lightColor, dark: darkColor)
    }

    private var lightColor: Color {
        switch self {
        case .red: Color(hex: 0xD7_00_15)
        case .green: Color(hex: 0x24_8A_3D)
        case .blue: Color(hex: 0x00_40_DD)
        }
    }

    private var darkColor: Color {
        switch self {
        case .red: Color(hex: 0xFF_45_3A)
        case .green: Color(hex: 0x30_D1_58)
        case .blue: Color(hex: 0x0A_84_FF)
        }
    }
}

private extension Color {
    init(hex: Int) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}
