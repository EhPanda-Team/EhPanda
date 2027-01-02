import AppComponents
public import SwiftUI

/// Matched-layout grid tile skeleton mirroring `GalleryThumbnailCell`.
public struct GalleryThumbnailCellSkeleton: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let showsRating: Bool
    private let showsTags: Bool
    private let rowIndex: Int
    private let textBottomPadding: CGFloat?

    public init(
        showsRating: Bool = true,
        showsTags: Bool = false,
        rowIndex: Int = 0,
        textBottomPadding: CGFloat? = nil
    ) {
        self.showsRating = showsRating
        self.showsTags = showsTags
        self.rowIndex = rowIndex
        self.textBottomPadding = textBottomPadding
    }

    private var textColumnSpacing: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 10 : 5
    }

    private var pairSpacing: CGFloat? {
        dynamicTypeSize <= .large ? nil : 6
    }

    private var secondTitleFraction: CGFloat {
        switch abs(rowIndex) % 4 {
        case 0: 0.68
        case 1: 0.54
        case 2: 0.78
        default: 0.62
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkeletonCover(aspectRatio: GalleryCoverStyle.aspectRatio, cornerRadius: 15)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: textColumnSpacing) {
                VStack(alignment: .leading, spacing: 0) {
                    SkeletonTextLine(.callout, widthFraction: 0.95)
                    SkeletonTextLine(.callout, widthFraction: secondTitleFraction)
                }

                if showsTags {
                    HStack(spacing: 4) {
                        SkeletonPill(
                            width: 48,
                            height: 18,
                            cornerRadius: 5,
                            relativeTo: .caption2,
                            usesSecondaryFill: true
                        )
                        SkeletonPill(
                            width: 56,
                            height: 18,
                            cornerRadius: 5,
                            relativeTo: .caption2,
                            usesSecondaryFill: true
                        )
                    }
                }

                pageCountAndLanguage

                if dynamicTypeSize.isAccessibilitySize {
                    SkeletonPill(width: 64, height: 18, cornerRadius: 4, relativeTo: .footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if showsRating {
                    SkeletonTextLine(.caption, width: 72, usesSecondaryFill: true)
                }
            }
            .padding(.top)
            .padding(.bottom, textBottomPadding)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityHidden(true)
    }

    @ContentBuilder private var pageCountAndLanguage: some View {
        if dynamicTypeSize <= .large {
            HStack(spacing: 10) {
                SkeletonTextLine(.footnote, width: 42, usesSecondaryFill: true)
                Spacer(minLength: 4)
                SkeletonTextLine(.footnote, width: 44, usesSecondaryFill: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            AdaptiveStack(hSpaceBetween: true, vSpacing: pairSpacing) {
                SkeletonTextLine(.footnote, width: 42, usesSecondaryFill: true)
                SkeletonTextLine(.footnote, width: 44, usesSecondaryFill: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#if DEBUG
#Preview("Default", traits: .sizeThatFitsLayout) {
    SkeletonContainer {
        GalleryThumbnailCellSkeleton()
            .frame(width: 180)
    }
}

#Preview("Accessibility 5", traits: .sizeThatFitsLayout) {
    SkeletonContainer {
        GalleryThumbnailCellSkeleton(showsTags: true)
            .frame(width: 320)
    }
    .environment(\.dynamicTypeSize, .accessibility5)
}
#endif
