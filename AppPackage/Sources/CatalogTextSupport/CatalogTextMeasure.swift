import CoreText
public import UIKit

/// Single-line text measurement with no window and no hosted view: CoreText glyph-advance widths of a string at a text
/// style and Dynamic Type size, with the locale set as the line's language so that CJK text measures in its own
/// locale's font.
public enum CatalogTextMeasure {
    /// The Dynamic Type sizes the check measures: the matrix's default and its extreme.
    public enum Size: String, CaseIterable, Sendable {
        case large
        case accessibility5

        var category: UIContentSizeCategory {
            switch self {
            case .large:
                .large
            case .accessibility5:
                .accessibilityExtraExtraExtraLarge
            }
        }
    }

    /// The string's single-line width in points at `style` and `size`, rounded to 0.01 pt.
    public static func width(of string: String, locale: String, style: UIFont.TextStyle, size: Size) -> Double {
        let font = UIFont.preferredFont(
            forTextStyle: style,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: size.category)
        )
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            NSAttributedString.Key(kCTLanguageAttributeName as String): locale
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
        return rounded(CTLineGetTypographicBounds(line, nil, nil, nil))
    }

    /// Rounds to 0.01 pt, so no comparison depends on a sub-hundredth difference.
    static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}
