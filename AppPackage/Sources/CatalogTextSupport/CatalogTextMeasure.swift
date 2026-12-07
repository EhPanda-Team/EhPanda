import CoreText
public import UIKit

/// Single-line text measurement with no window and no hosted view: CoreText glyph-advance widths of a string at a text
/// style and Dynamic Type size, with the locale set as the line's language so that CJK text measures in its own
/// locale's font. Every width and height is rounded to 0.01 pt, so no comparison depends on a sub-hundredth
/// difference.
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

    public enum Failure: Error, Equatable, Sendable {
        case unknownRole(String)
        case unknownStyle(String)
        case unknownWeight(String)
    }

    /// One line's size, and whether any of its glyphs came from the `LastResort` font, the font that stands in for a
    /// script no shipped font covers.
    public struct Metrics: Equatable, Sendable {
        public let width: Double
        public let height: Double
        public let usesLastResort: Bool

        public init(width: Double, height: Double, usesLastResort: Bool = false) {
            self.width = width
            self.height = height
            self.usesLastResort = usesLastResort
        }
    }

    /// The string's single-line width in points at `style` and `size`.
    public static func width(
        of string: String,
        locale: String,
        style: UIFont.TextStyle,
        weight: UIFont.Weight? = nil,
        size: Size
    ) -> Double {
        metrics(of: string, locale: locale, style: style, weight: weight, size: size).width
    }

    /// The string's single-line size at `style` and `size`: the width, and ascent plus descent plus leading.
    public static func metrics(
        of string: String,
        locale: String,
        style: UIFont.TextStyle,
        weight: UIFont.Weight? = nil,
        size: Size
    ) -> Metrics {
        metrics(of: string, locale: locale, font: font(style: style, weight: weight, size: size))
    }

    /// The text style's font at a Dynamic Type size, in `weight` when given.
    public static func font(style: UIFont.TextStyle, weight: UIFont.Weight? = nil, size: Size) -> UIFont {
        let base = UIFont.preferredFont(
            forTextStyle: style,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: size.category)
        )
        guard let weight else { return base }
        let descriptor = base.fontDescriptor.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: weight]])
        return UIFont(descriptor: descriptor, size: base.pointSize)
    }

    static func metrics(of string: String, locale: String, font: UIFont) -> Metrics {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            NSAttributedString.Key(kCTLanguageAttributeName as String): locale
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
        return Metrics(
            width: rounded(width),
            height: rounded(Double(ascent + descent + leading)),
            usesLastResort: usesLastResort(line)
        )
    }

    /// Whether any glyph run of the line is set in the `LastResort` font.
    static func usesLastResort(_ line: CTLine) -> Bool {
        let runs = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
        return runs.contains(where: { run in
            let attributes = CTRunGetAttributes(run) as? [NSAttributedString.Key: Any]
            guard let value = attributes?[.font], CFGetTypeID(value as CFTypeRef) == CTFontGetTypeID() else {
                return false
            }
            let font = unsafeBitCast(value as CFTypeRef, to: CTFont.self)
            return (CTFontCopyPostScriptName(font) as String).contains("LastResort")
        })
    }

    /// Rounds to 0.01 pt.
    static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}

// MARK: Table

extension CatalogTextMeasure {
    /// A key's measurement in one locale at one size: the widest and the tallest of its resolved variants.
    public struct Cell: Hashable, Comparable, Sendable {
        public let key: String
        public let locale: String
        public let size: Size

        public init(key: String, locale: String, size: Size) {
            self.key = key
            self.locale = locale
            self.size = size
        }

        /// Key, then locale, then size, so a list of cells reads the same on every run.
        public static func < (lhs: Cell, rhs: Cell) -> Bool {
            if lhs.key != rhs.key { return lhs.key < rhs.key }
            if lhs.locale != rhs.locale { return lhs.locale < rhs.locale }
            return lhs.size.rawValue < rhs.size.rawValue
        }
    }

    /// Every measured key in every shipped locale at every size. Spoken keys are not in it.
    public struct Table: Equatable, Sendable {
        public let locales: [String]
        public let keys: [String]
        let cells: [Cell: Metrics]

        init(locales: [String], keys: [String], cells: [Cell: Metrics]) {
            self.locales = locales
            self.keys = keys
            self.cells = cells
        }

        public func metrics(key: String, locale: String, size: Size) -> Metrics? {
            cells[Cell(key: key, locale: locale, size: size)]
        }

        /// Cells whose text is empty or has a glyph in the `LastResort` font, which the check fails on.
        public var unmeasurable: [Cell] {
            cells
                .filter({ $0.value.width <= 0 || $0.value.usesLastResort })
                .map(\.key)
                .sorted()
        }

        /// Measures every non-spoken key in every shipped locale at every size, at its role's style.
        public static func measure(strings: CatalogStrings, roles: CatalogTextRoles) throws -> Table {
            var fonts: [String: [Size: UIFont]] = [:]
            for (name, role) in roles.roles {
                guard let style = UIFont.TextStyle(catalogName: role.style) else {
                    throw Failure.unknownStyle(role.style)
                }
                let weight = try role.weight.map({ name -> UIFont.Weight in
                    guard let weight = UIFont.Weight(catalogName: name) else { throw Failure.unknownWeight(name) }
                    return weight
                })
                fonts[name] = Dictionary(
                    uniqueKeysWithValues: Size.allCases.map({ ($0, font(style: style, weight: weight, size: $0)) })
                )
            }
            let spoken = Set(roles.spoken)
            let keys = strings.keys.filter({ !spoken.contains($0) })
            var cells: [Cell: Metrics] = [:]
            for key in keys {
                let roleName = roles.roleName(for: key)
                guard let roleFonts = fonts[roleName] else { throw Failure.unknownRole(roleName) }
                for locale in strings.locales {
                    let variants = strings.variants(of: key, locale: locale, samples: roles.samples)
                    for (size, font) in roleFonts {
                        let all = variants.map({ text -> Metrics in
                            CatalogTextMeasure.metrics(of: text, locale: locale, font: font)
                        })
                        cells[Cell(key: key, locale: locale, size: size)] = Metrics(
                            width: all.map(\.width).max() ?? 0,
                            height: all.map(\.height).max() ?? 0,
                            usesLastResort: all.contains(where: \.usesLastResort)
                        )
                    }
                }
            }
            return Table(locales: strings.locales, keys: keys, cells: cells)
        }
    }
}

extension UIFont.TextStyle {
    /// The style named in the role manifest (`caption1`, not `caption`); `nil` for a name that is not a style.
    init?(catalogName: String) {
        switch catalogName {
        case "largeTitle": self = .largeTitle
        case "title1": self = .title1
        case "title2": self = .title2
        case "title3": self = .title3
        case "headline": self = .headline
        case "subheadline": self = .subheadline
        case "body": self = .body
        case "callout": self = .callout
        case "footnote": self = .footnote
        case "caption1": self = .caption1
        case "caption2": self = .caption2
        default: return nil
        }
    }
}

extension UIFont.Weight {
    /// The weight named in the role manifest; `nil` for a name that is not a weight.
    init?(catalogName: String) {
        switch catalogName {
        case "ultraLight": self = .ultraLight
        case "thin": self = .thin
        case "light": self = .light
        case "regular": self = .regular
        case "medium": self = .medium
        case "semibold": self = .semibold
        case "bold": self = .bold
        case "heavy": self = .heavy
        case "black": self = .black
        default: return nil
        }
    }
}
