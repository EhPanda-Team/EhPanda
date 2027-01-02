import AppComponents
import AppTools
public import SwiftUI

/// Matched-layout row skeleton mirroring `GalleryDetailCell`, including its accessibility stacking breakpoint.
public struct GalleryDetailCellSkeleton: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var rowWidth: CGFloat = .zero

    private let showsTags: Bool
    private let rowIndex: Int
    private let coverTextStackWidth: CGFloat = 550

    public init(showsTags: Bool = true, rowIndex: Int = 0) {
        self.showsTags = showsTags
        self.rowIndex = rowIndex
    }

    private var leadingInset: CGFloat { dynamicTypeSize <= .large ? -10 : 0 }
    private var trailingInset: CGFloat { dynamicTypeSize <= .large ? -5 : 0 }
    private var stacksCoverAboveText: Bool { dynamicTypeSize.isAccessibilitySize && rowWidth < coverTextStackWidth }
    private var textColumnSpacing: CGFloat { dynamicTypeSize.isAccessibilitySize ? 10 : 5 }
    private var pairSpacing: CGFloat? { dynamicTypeSize <= .large ? nil : 6 }

    private var secondTitleFraction: CGFloat {
        switch abs(rowIndex) % 4 {
        case 0: 0.72
        case 1: 0.56
        case 2: 0.80
        default: 0.64
        }
    }

    public var body: some View {
        coverAndText
            .padding(.vertical, 5)
            .padding(.leading, leadingInset)
            .padding(.trailing, trailingInset)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) {
                rowWidth = $0
            }
            .accessibilityHidden(true)
    }

    @ContentBuilder private var coverAndText: some View {
        if stacksCoverAboveText {
            VStack(alignment: .leading, spacing: 12) {
                cover
                textColumn
            }
        } else {
            HStack(spacing: 10) {
                cover
                textColumn
            }
        }
    }

    private var cover: some View {
        SkeletonCover(style: .standard)
    }

    private var textColumn: some View {
        VStack(alignment: .leading, spacing: textColumnSpacing) {
            VStack(alignment: .leading, spacing: 0) {
                SkeletonTextLine(.headline)
                SkeletonTextLine(.headline, widthFraction: secondTitleFraction)
            }

            HStack {
                SkeletonTextLine(.subheadline, widthFraction: 0.42, usesSecondaryFill: true)
                Spacer(minLength: 8)
                SkeletonTextLine(.subheadline, width: 52, usesSecondaryFill: true)
            }

            if showsTags {
                HStack(spacing: 4) {
                    SkeletonPill(width: 56, height: 18, cornerRadius: 5, relativeTo: .caption2, usesSecondaryFill: true)
                    SkeletonPill(width: 72, height: 18, cornerRadius: 5, relativeTo: .caption2, usesSecondaryFill: true)
                    SkeletonPill(width: 48, height: 18, cornerRadius: 5, relativeTo: .caption2, usesSecondaryFill: true)
                }
            }

            AdaptiveStack(hSpaceBetween: true, vSpacing: pairSpacing) {
                SkeletonTextLine(.caption, width: 72, usesSecondaryFill: true)
                SkeletonTextLine(.footnote, width: 44, usesSecondaryFill: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            AdaptiveStack(hSpaceBetween: true, hAlignment: .bottom, vSpacing: pairSpacing) {
                SkeletonPill(width: 64, height: 18, cornerRadius: 4, relativeTo: .footnote)
                SkeletonTextLine(.footnote, width: 88, usesSecondaryFill: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 1)
        }
    }
}

#if DEBUG
#Preview("Default", traits: .sizeThatFitsLayout) {
    SkeletonContainer {
        GalleryDetailCellSkeleton()
            .padding(.horizontal)
    }
}

#Preview("Accessibility 5", traits: .sizeThatFitsLayout) {
    SkeletonContainer {
        GalleryDetailCellSkeleton()
            .padding(.horizontal)
    }
    .environment(\.dynamicTypeSize, .accessibility5)
}
#endif
