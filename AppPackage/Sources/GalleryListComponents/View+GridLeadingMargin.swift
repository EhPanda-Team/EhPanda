public import SwiftUI

extension View {
    /// Gives a gallery grid its leading margin on the scroll view itself, so the content inside adds only the
    /// trailing one. The tiles stand where a margin on both sides of the content would put them.
    ///
    /// The margin has to be outside. A scroll view that touches a leading safe area, such as the one a split view's
    /// sidebar gives the page beside it, is stretched under it, and with a scroll position on it, once a reader has
    /// scrolled, a change of width brings its content back pushed sideways by twice that area: SwiftUI restores the
    /// position with the inset counted twice. It does so for the `scrollPosition(id:)` binding and for
    /// `ScrollPosition`, with any anchor. Margins on the content, `contentMargins`, `safeAreaPadding` and
    /// `defaultScrollAnchor` leave the scroll view stretched.
    ///
    /// Clipping is off so that a tile in the first column can lift or cast a shadow into the margin.
    public func gridLeadingMargin() -> some View {
        scrollClipDisabled()
            .padding(.leading)
    }
}
