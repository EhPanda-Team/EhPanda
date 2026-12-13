#if canImport(AppKit) && !canImport(UIKit)
import AppKit
import CoreText

/// The semibold system font the translations are set in, as the CoreText font the attributed string needs.
func liveTextLayoutFont(size: Double) -> CTFont {
    NSFont.systemFont(ofSize: size, weight: .semibold) as CTFont
}

/// The height of one line of that font, in points: the ascent and descent plus the leading, which is what the
/// UIKit twin's line height is made of.
func liveTextLayoutLineHeight(size: Double) -> Double {
    let font = NSFont.systemFont(ofSize: size, weight: .semibold)
    return Double(font.ascender - font.descender + font.leading)
}
#endif
