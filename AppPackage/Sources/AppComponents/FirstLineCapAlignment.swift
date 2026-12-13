public import SFSafeSymbols
public import SwiftUI

extension View {
    /// Puts the top of this glyph level with the top of the capital letters of the first line of text beside it.
    ///
    /// For a glyph in an `HStack(alignment: .firstTextBaseline)` next to a text block (UI-SPEC C-2, C-3, rev 1.8):
    /// the glyph's first-baseline guide is moved to its top plus the cap height of `style`, so the stack puts the
    /// glyph's top one cap height above the text's first baseline, which is the top of the capitals. An SF Symbol
    /// leaves a little empty padding above the circle it draws, so the guide is moved down by that padding as well
    /// (measured by rendering the symbol and finding its first opaque row), and the drawn circle's edge lines up,
    /// not the image frame.
    ///
    /// `style` is the text style of the first line (body for the age wall's sentence, headline for a choice's name).
    /// `symbols` are the system symbols the glyph draws, in the point size of `glyphStyle` at `.large` image scale
    /// (the glyph's own `.font(_:)` and `.imageScale(_:)`); the padding is the largest of theirs, so no symbol ends
    /// up above the capitals. Both the cap height and the padding are taken at the environment's Dynamic Type size,
    /// so they follow a live size change.
    public func firstLineCapTopAligned(
        _ style: Font.TextStyle,
        symbols: [SFSymbol],
        glyphStyle: Font.TextStyle = .title2
    ) -> some View {
        modifier(FirstLineCapTopAlignedModifier(style: style, symbols: symbols, glyphStyle: glyphStyle))
    }
}

private struct FirstLineCapTopAlignedModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let style: Font.TextStyle
    let symbols: [SFSymbol]
    let glyphStyle: Font.TextStyle

    func body(content: Content) -> some View {
        let metrics = FirstLineCapMetrics(
            style: style, symbols: symbols, glyphStyle: glyphStyle, dynamicTypeSize: dynamicTypeSize
        )
        let offset = metrics.baselineOffsetFromTop
        return content.alignmentGuide(.firstTextBaseline) { dimensions in
            dimensions[.top] + offset
        }
    }
}

/// The numbers behind the alignment, apart from SwiftUI so a test can check them.
@MainActor struct FirstLineCapMetrics: Equatable {
    /// The cap height of the first line's font at the Dynamic Type size.
    let capHeight: CGFloat
    /// The empty padding between the glyph's frame top and the top of the circle it draws.
    let glyphTopPadding: CGFloat

    /// Where the glyph's first-baseline guide goes, measured down from its frame top: the circle's top is then one
    /// cap height above the text's first baseline.
    var baselineOffsetFromTop: CGFloat { capHeight + glyphTopPadding }

    init(style: Font.TextStyle, symbols: [SFSymbol], glyphStyle: Font.TextStyle, dynamicTypeSize: DynamicTypeSize) {
        capHeight = firstLineCapHeight(of: style, dynamicTypeSize: dynamicTypeSize)
        glyphTopPadding = SymbolInk.topPadding(
            of: symbols,
            pointSize: firstLineGlyphPointSize(of: glyphStyle, dynamicTypeSize: dynamicTypeSize)
        )
    }
}
