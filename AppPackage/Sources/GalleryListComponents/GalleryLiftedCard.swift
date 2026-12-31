public import SwiftUI

/// The card a grid cell lifts into when it is pressed and held: the cell, padded 12, on the page's background.
///
/// At the accessibility sizes the grid has one column, and that cell with its padding is wider and taller than the
/// room the system gives a preview, which cuts off what does not fit. There the card is laid out at its own size and
/// scaled into the room.
public struct GalleryLiftedCard<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var scale: CGFloat = 1

    private let cellSize: CGSize?
    private let content: Content
    private let inset: CGFloat = 12

    /// - Parameter cellSize: the size of the cell in its grid, `nil` before its first layout.
    public init(cellSize: CGSize?, @ViewBuilder content: () -> Content) {
        self.cellSize = cellSize
        self.content = content()
    }

    public var body: some View {
        if dynamicTypeSize.isAccessibilitySize, let cellSize {
            let size = CGSize(width: cellSize.width + 2 * inset, height: cellSize.height + 2 * inset)
            ScaledDownSize(of: size) {
                card
                    .scaleEffect(scale, anchor: .topLeading)
            }
            .onGeometryChange(for: CGFloat.self) { room in
                room.size.width / size.width
            } action: {
                scale = $0
            }
        } else {
            card
        }
    }

    private var card: some View {
        content
            .frame(width: cellSize?.width)
            .fixedSize(horizontal: false, vertical: true)
            .padding(inset)
            .background(.background, in: .rect(cornerRadius: 24))
    }
}

/// Takes `size` scaled down, in proportion, to the room it is offered, and never more than `size`.
private struct ScaledDownSize: Layout {
    private let size: CGSize

    init(of size: CGSize) {
        self.size = size
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let scale = min(
            1,
            (proposal.width ?? size.width) / size.width,
            (proposal.height ?? size.height) / size.height
        )
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        // At its own size, from the corner the content scales down about.
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(size))
        }
    }
}
