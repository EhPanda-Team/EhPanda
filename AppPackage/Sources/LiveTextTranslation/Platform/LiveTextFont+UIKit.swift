#if canImport(UIKit)
import CoreText
import UIKit

/// The semibold system font the translations are set in, as the CoreText font the attributed string needs.
func liveTextLayoutFont(size: Double) -> CTFont {
    UIFont.systemFont(ofSize: size, weight: .semibold) as CTFont
}

/// The height of one line of that font, in points.
func liveTextLayoutLineHeight(size: Double) -> Double {
    Double(UIFont.systemFont(ofSize: size, weight: .semibold).lineHeight)
}
#endif
