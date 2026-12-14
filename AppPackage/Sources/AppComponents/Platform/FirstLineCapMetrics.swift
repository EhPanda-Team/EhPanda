public import SFSafeSymbols
public import SwiftUI
#if canImport(UIKit)
import UIKit

/// The cap height of the first line's preferred font for `style` at `dynamicTypeSize`.
func firstLineCapHeight(of style: Font.TextStyle, dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    UIFont.preferredFont(
        forTextStyle: style.uiTextStyle,
        compatibleWith: UITraitCollection(preferredContentSizeCategory: dynamicTypeSize.contentSizeCategory)
    ).capHeight
}

/// The point size the glyph's text style resolves to at `dynamicTypeSize`.
func firstLineGlyphPointSize(of style: Font.TextStyle, dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    UIFont.preferredFont(
        forTextStyle: style.uiTextStyle,
        compatibleWith: UITraitCollection(preferredContentSizeCategory: dynamicTypeSize.contentSizeCategory)
    ).pointSize
}

/// Measures the padding an SF Symbol leaves above what it draws.
enum SymbolInk {
    /// An alpha at or above this counts as the circle's edge: the visible edge, not its faint anti-aliased fringe.
    private static let edgeAlpha: UInt8 = 128
    /// The scale the symbol is rendered at, high enough for a measure finer than a device pixel.
    private static let renderScale: CGFloat = 12

    private struct Key: Hashable {
        let symbol: SFSymbol
        let pointSize: CGFloat
    }

    @MainActor private static var cache: [Key: CGFloat] = [:]

    /// The padding, in points, between the frame of the stack of `symbols` (centred on one another, as in a
    /// `ZStack`, the frame as tall as the tallest) and the topmost row any of them draws. The most padding of the
    /// symbols, so the lowest drawn edge is the one lined up. 0 for a symbol that cannot be rendered.
    @MainActor static func topPadding(of symbols: [SFSymbol], pointSize: CGFloat) -> CGFloat {
        let sizes = symbols.compactMap({ imageHeight(of: $0, pointSize: pointSize) })
        guard let frameHeight = sizes.max() else { return 0 }
        let paddings = symbols.compactMap { symbol -> CGFloat? in
            guard let height = imageHeight(of: symbol, pointSize: pointSize),
                  let padding = inkPadding(of: symbol, pointSize: pointSize) else { return nil }
            return (frameHeight - height) / 2 + padding
        }
        return paddings.max() ?? 0
    }

    private static func configuration(pointSize: CGFloat) -> UIImage.SymbolConfiguration {
        UIImage.SymbolConfiguration(pointSize: pointSize, weight: .regular, scale: .large)
    }

    private static func image(of symbol: SFSymbol, pointSize: CGFloat) -> UIImage? {
        UIImage(systemSymbol: symbol, withConfiguration: configuration(pointSize: pointSize))
    }

    private static func imageHeight(of symbol: SFSymbol, pointSize: CGFloat) -> CGFloat? {
        image(of: symbol, pointSize: pointSize)?.size.height
    }

    /// The padding of one symbol inside its own image frame, found by drawing it and taking its first row whose
    /// alpha reaches `edgeAlpha`.
    @MainActor private static func inkPadding(of symbol: SFSymbol, pointSize: CGFloat) -> CGFloat? {
        let key = Key(symbol: symbol, pointSize: pointSize)
        if let cached = cache[key] { return cached }
        guard let image = image(of: symbol, pointSize: pointSize),
              let padding = firstOpaqueRow(of: image).map({ CGFloat($0) / renderScale }) else { return nil }
        cache[key] = padding
        return padding
    }

    private static func firstOpaqueRow(of image: UIImage) -> Int? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = renderScale
        format.opaque = false
        format.preferredRange = .standard
        let rendered = UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.withTintColor(.black, renderingMode: .alwaysOriginal).draw(at: .zero)
        }
        guard let cgImage = rendered.cgImage else { return nil }
        return firstRow(reaching: edgeAlpha, in: cgImage)
    }
}

private extension DynamicTypeSize {
    var contentSizeCategory: UIContentSizeCategory {
        switch self {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        case .xxxLarge: .extraExtraExtraLarge
        case .accessibility1: .accessibilityMedium
        case .accessibility2: .accessibilityLarge
        case .accessibility3: .accessibilityExtraLarge
        case .accessibility4: .accessibilityExtraExtraLarge
        case .accessibility5: .accessibilityExtraExtraExtraLarge
        @unknown default: .large
        }
    }
}

extension Font.TextStyle {
    var uiTextStyle: UIFont.TextStyle {
        switch self {
        #if os(visionOS)
        case .extraLargeTitle: .extraLargeTitle
        case .extraLargeTitle2: .extraLargeTitle2
        #endif
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        case .body: .body
        @unknown default: .body
        }
    }
}
#elseif canImport(AppKit)
import AppKit

// A macOS text style has no Dynamic Type size to follow, so `dynamicTypeSize` does not change the measure here;
// Phase 26 designs how macOS text scales (D-13, D-22).
func firstLineCapHeight(of style: Font.TextStyle, dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    NSFont.preferredFont(forTextStyle: style.appKitTextStyle, options: [:]).capHeight
}

func firstLineGlyphPointSize(of style: Font.TextStyle, dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    NSFont.preferredFont(forTextStyle: style.appKitTextStyle, options: [:]).pointSize
}

/// Measures the padding an SF Symbol leaves above what it draws.
enum SymbolInk {
    /// An alpha at or above this counts as the circle's edge: the visible edge, not its faint anti-aliased fringe.
    private static let edgeAlpha: UInt8 = 128
    /// The scale the symbol is rendered at, high enough for a measure finer than a device pixel.
    private static let renderScale: CGFloat = 12

    private struct Key: Hashable {
        let symbol: SFSymbol
        let pointSize: CGFloat
    }

    @MainActor private static var cache: [Key: CGFloat] = [:]

    /// The padding, in points, between the frame of the stack of `symbols` (centred on one another, as in a
    /// `ZStack`, the frame as tall as the tallest) and the topmost row any of them draws. The most padding of the
    /// symbols, so the lowest drawn edge is the one lined up. 0 for a symbol that cannot be rendered.
    @MainActor static func topPadding(of symbols: [SFSymbol], pointSize: CGFloat) -> CGFloat {
        let sizes = symbols.compactMap({ imageHeight(of: $0, pointSize: pointSize) })
        guard let frameHeight = sizes.max() else { return 0 }
        let paddings = symbols.compactMap { symbol -> CGFloat? in
            guard let height = imageHeight(of: symbol, pointSize: pointSize),
                  let padding = inkPadding(of: symbol, pointSize: pointSize) else { return nil }
            return (frameHeight - height) / 2 + padding
        }
        return paddings.max() ?? 0
    }

    private static func image(of symbol: SFSymbol, pointSize: CGFloat) -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .regular, scale: .large)
        return NSImage(systemSymbolName: symbol.rawValue, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration)
    }

    private static func imageHeight(of symbol: SFSymbol, pointSize: CGFloat) -> CGFloat? {
        image(of: symbol, pointSize: pointSize)?.size.height
    }

    @MainActor private static func inkPadding(of symbol: SFSymbol, pointSize: CGFloat) -> CGFloat? {
        let key = Key(symbol: symbol, pointSize: pointSize)
        if let cached = cache[key] { return cached }
        guard let image = image(of: symbol, pointSize: pointSize),
              let padding = firstOpaqueRow(of: image).map({ CGFloat($0) / renderScale }) else { return nil }
        cache[key] = padding
        return padding
    }

    /// The symbol drawn into an RGBA bitmap at `renderScale`, its first row from the top that reaches `edgeAlpha`.
    /// The bitmap carries color: AppKit draws a symbol image into a color context only, and nothing into an
    /// alpha-only one, so `firstRow(reaching:in:)` does the reduction to alpha afterwards, as it does for UIKit.
    private static func firstOpaqueRow(of image: NSImage) -> Int? {
        let width = Int((image.size.width * renderScale).rounded(.up))
        let height = Int((image.size.height * renderScale).rounded(.up))
        guard width > 0, height > 0,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return nil }
        let graphics = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = graphics
        image.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.restoreGraphicsState()
        guard let cgImage = context.makeImage() else { return nil }
        return firstRow(reaching: edgeAlpha, in: cgImage)
    }
}

extension Font.TextStyle {
    var appKitTextStyle: NSFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        case .body: .body
        @unknown default: .body
        }
    }
}
#endif

/// The first row, from the top, of an 8-bit alpha rendering of `image` with an alpha of at least `threshold`.
private func firstRow(reaching threshold: UInt8, in cgImage: CGImage) -> Int? {
    let width = cgImage.width
    let height = cgImage.height
    var alpha = [UInt8](repeating: 0, count: width * height)
    let drew = alpha.withUnsafeMutableBytes { buffer -> Bool in
        guard let context = CGContext(
            data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
        ) else { return false }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
    }
    guard drew else { return nil }
    return (0..<height).first(where: { row in
        alpha[row * width..<(row + 1) * width].contains(where: { $0 >= threshold })
    })
}
