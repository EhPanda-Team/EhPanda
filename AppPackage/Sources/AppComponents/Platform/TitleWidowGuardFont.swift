import SwiftUI
#if canImport(UIKit)
import UIKit

/// The width of `text` on one line in the preferred font of `textStyle` at `dynamicTypeSize`, bold when `bold` is
/// set: the UIKit twin of `Font.<style>.bold()`, for measuring a title in the font it is drawn in.
func titleWidowGuardWidth(
    of text: String, textStyle: Font.TextStyle, bold: Bool, dynamicTypeSize: DynamicTypeSize
) -> CGFloat {
    let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
    let preferred = UIFont.preferredFont(forTextStyle: textStyle.uiTextStyle, compatibleWith: traits)
    var font = preferred
    if bold, let descriptor = preferred.fontDescriptor.withSymbolicTraits(.traitBold) {
        font = UIFont(descriptor: descriptor, size: 0)
    }
    return (text as NSString).size(withAttributes: [.font: font]).width
}
#elseif canImport(AppKit)
import AppKit

/// The width of `text` on one line in the preferred font of `textStyle`, bold when `bold` is set. A macOS text style
/// has no Dynamic Type size to follow, so `dynamicTypeSize` does not change the measure; Phase 26 designs how macOS
/// text scales (D-13, D-22).
func titleWidowGuardWidth(
    of text: String, textStyle: Font.TextStyle, bold: Bool, dynamicTypeSize: DynamicTypeSize
) -> CGFloat {
    let preferred = NSFont.preferredFont(forTextStyle: textStyle.appKitTextStyle, options: [:])
    let font = bold ? NSFontManager.shared.convert(preferred, toHaveTrait: .boldFontMask) : preferred
    return (text as NSString).size(withAttributes: [.font: font]).width
}
#endif
