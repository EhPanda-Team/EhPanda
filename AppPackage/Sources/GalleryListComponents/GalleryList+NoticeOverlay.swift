import SwiftUI

extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    static var galleryList: NamedCoordinateSpace { .named("GalleryList") }
}

/// Places its one view over the whole list, as an overlay does, unless the view's content, centred there, would
/// reach above `noticeBottom`; then it gets only the space below the notice.
struct NoticeClearingLayout: Layout {
    let noticeBottom: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let view = subviews.first else { return }
        let contentHeight = view.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
        let clearance = min(max(noticeBottom, 0), bounds.height)
        guard (bounds.height - contentHeight) / 2 < clearance else {
            view.place(
                at: CGPoint(x: bounds.midX, y: bounds.midY),
                anchor: .center,
                proposal: ProposedViewSize(bounds.size)
            )
            return
        }
        let availableHeight = bounds.height - clearance
        view.place(
            at: CGPoint(x: bounds.midX, y: bounds.minY + clearance + availableHeight / 2),
            anchor: .center,
            proposal: ProposedViewSize(width: bounds.width, height: availableHeight)
        )
    }
}

/// Reports the notice's bottom edge in the list's frame to `bottom`, or nothing while `bottom` is `nil`, so a
/// scrolling list does not update its parent on every frame.
struct NoticeBottomReporter: ViewModifier {
    let bottom: Binding<CGFloat?>?

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGFloat?.self) { geometry in
            bottom == nil ? nil : geometry.frame(in: .galleryList).maxY
        } action: { value in
            if let value {
                bottom?.wrappedValue = value
            }
        }
    }
}
