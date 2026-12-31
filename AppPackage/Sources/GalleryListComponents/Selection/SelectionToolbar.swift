#if os(iOS)
import AppTools
import Resources
public import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// The action row of select mode (design component `SelectionToolbar`): one glass capsule with a page's actions on the
/// selected galleries, side by side and equally wide.
///
/// The row stays on one line at every text size, its type grows no further than Extra Large, and each control offers
/// the Large Content Viewer. It carries no edge effect or background of its own beyond its glass: put it in a
/// `safeAreaBar` at the bottom, and give the scrolling page the system's scroll edge effect there.
///
/// Where the centered row would lie on the fold of iPhone Duo, the whole row moves to the wider side of the fold.
public struct SelectionToolbar<Content: View>: View {
    @State private var fold: CGRect?

    private let content: Content

    /// - Parameter content: The row's ``SelectionToolbarButton``s. A page attaches a confirmation to its own button.
    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        SelectionToolbarRow(fold: fold) { content }
            // The row's view spans the bar, so the fold's frame is in the same coordinates as the row's place.
            .onGeometryChange(for: CGRect?.self) { proxy in
                guard #available(iOS 27.1, *) else { return nil }
                return proxy.reservedRegions(kind: .division).first?.frame
            } action: {
                fold = $0
            }
    }
}

/// The capsule of ``SelectionToolbar``, placed for a fold that is already known.
struct SelectionToolbarRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let fold: CGRect?
    @ViewBuilder let content: Content

    var body: some View {
        SelectionToolbarPlacement(fold: fold) {
            HStack(spacing: dynamicTypeSize.isAccessibilitySize ? 4 : 6) {
                content
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .platformGlassEffect(.regular.interactive(), in: .capsule)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
    }
}

/// Centers the row, at most as wide as the board draws it. A centered row that would cross the fold moves whole to the
/// side of the fold that holds more of the page.
struct SelectionToolbarPlacement: Layout {
    private static let maximumWidth: CGFloat = 380
    private static let margin: CGFloat = 20

    let fold: CGRect?

    /// The row's leading edge and width in a bar `barWidth` wide.
    static func span(in barWidth: CGFloat, fold: CGRect?) -> (minX: CGFloat, width: CGFloat) {
        func centered(from minX: CGFloat, over available: CGFloat) -> (minX: CGFloat, width: CGFloat) {
            let width = min(maximumWidth, max(0, available - 2 * margin))
            return (minX + (available - width) / 2, width)
        }
        let row = centered(from: 0, over: barWidth)
        guard let fold, fold.minX < row.minX + row.width, fold.maxX > row.minX else { return row }
        let leading = max(0, fold.minX)
        let trailing = max(0, barWidth - fold.maxX)
        return trailing > leading ? centered(from: fold.maxX, over: trailing) : centered(from: 0, over: leading)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let rowWidth = Self.span(in: width, fold: fold).width
        let height = subviews.first?.sizeThatFits(ProposedViewSize(width: rowWidth, height: nil)).height
        return CGSize(width: width, height: height ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let span = Self.span(in: bounds.width, fold: fold)
        subviews.first?.place(
            at: CGPoint(x: bounds.minX + span.minX, y: bounds.minY),
            proposal: ProposedViewSize(width: span.width, height: bounds.height)
        )
    }
}

/// One action of ``SelectionToolbar``: a symbol and a title on one line. `.disabled(_:)` turns it off.
public struct SelectionToolbarButton: View {
    /// What colour the action has.
    public enum ColorRole: Sendable {
        /// The label colour.
        case standard
        /// The app's tint, for the action that starts something.
        case tinted
        /// The system's red, for an action that removes something.
        case destructive

        var style: AnyShapeStyle {
            switch self {
            case .standard: AnyShapeStyle(.primary)
            case .tinted: AnyShapeStyle(.tint)
            case .destructive: AnyShapeStyle(.red)
            }
        }
    }

    @Environment(\.isEnabled) private var isEnabled

    private let title: LocalizedStringResource
    private let systemSymbol: SFSymbol
    private let colorRole: ColorRole
    private let isRunning: Bool
    private let action: () -> Void

    /// - Parameter isRunning: `true` while the action is on its way: a progress view takes the control's place, keeps
    ///   its spoken name, and the button does not act.
    public init(
        _ title: LocalizedStringResource,
        systemSymbol: SFSymbol,
        colorRole: ColorRole = .standard,
        isRunning: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemSymbol = systemSymbol
        self.colorRole = colorRole
        self.isRunning = isRunning
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Group {
                if isRunning {
                    ProgressView()
                } else {
                    HStack(spacing: 6) {
                        Image(systemSymbol: systemSymbol)
                        Text(title)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isEnabled ? colorRole.style : AnyShapeStyle(.tertiary))
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: .capsule)
        .accessibilityLabel(title)
        .disabled(isRunning)
        .accessibilityShowsLargeContentViewer {
            Label(title, systemSymbol: systemSymbol)
        }
    }
}
#endif
