import AppComponents
import AppModels
import AppTools
import SwiftUI

/// Resolves whether Gallery Detail renders full skeletons, body-only warm skeletons, or loaded content.
enum GalleryDetailLoadingMode: Equatable, Sendable {
    case none
    case warmBodyOnly
    case coldFullPage

    static func resolve(
        gallery: Gallery,
        galleryDetail: GalleryDetail?,
        loadingState: LoadingState
    ) -> Self {
        guard galleryDetail == nil, loadingState == .loading else {
            return .none
        }
        return gallery.title.isEmpty ? .coldFullPage : .warmBodyOnly
    }
}

#if !os(macOS) && !os(visionOS)
/// Cold-entry header placeholder mirroring `HeaderSection` across standard and accessibility sizes.
struct GalleryHeaderSkeletonView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @GalleryCoverMetrics(.hero) private var coverSize
    @ScaledMetric(relativeTo: .callout) private var actionButtonSize: CGFloat = 48

    var body: some View {
        SkeletonContainer {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 12) {
                        SkeletonCover(style: .hero)
                        textColumn
                    }
                } else {
                    HStack(alignment: .top) {
                        SkeletonCover(style: .hero)

                        textColumn
                            .padding(.horizontal, 10)
                            .frame(minHeight: coverSize.height)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var textColumn: some View {
        VStack(alignment: .leading, spacing: 6) {
            SkeletonTextLine(.title3, widthFraction: 0.94)
            SkeletonTextLine(.title3, widthFraction: 0.68)
            SkeletonTextLine(.callout, widthFraction: 0.42, usesSecondaryFill: true)
                .frame(maxHeight: .infinity, alignment: .top)

            HeaderActionsLayout {
                SkeletonPill(width: 68, height: 22, cornerRadius: 3, relativeTo: .headline)
                SkeletonCircle(size: actionButtonSize, usesSecondaryFill: true)
                SkeletonCircle(size: actionButtonSize, usesSecondaryFill: true)
                SkeletonCircle(size: actionButtonSize)
            }
        }
    }
}

/// Body placeholder sections mirroring Description, Action, Tags, Previews, and Comments on iOS and iPadOS.
struct GalleryDetailBodySkeletonView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @ScaledMetric(relativeTo: .title3) private var descriptionHeight: CGFloat = 60
    @ScaledMetric(relativeTo: .caption) private var scaledColumnMinWidth: CGFloat = 80
    @ScaledMetric(relativeTo: .body) private var commentCardHeight = CommentCardMetrics.baseHeight

    private let suppressesAccessibilityContainer: Bool

    init(suppressesAccessibilityContainer: Bool = false) {
        self.suppressesAccessibilityContainer = suppressesAccessibilityContainer
    }

    private var descriptionColumnMinWidth: CGFloat {
        max(scaledColumnMinWidth, 80)
    }

    private var previewWidth: CGFloat {
        GalleryLayout.previewWidth(regular: horizontalSizeClass == .regular)
    }

    private var previewHeight: CGFloat {
        previewWidth / Defaults.ImageSize.previewAspect
    }

    private var commentCardWidth: CGFloat {
        CommentCardMetrics.width(for: dynamicTypeSize)
    }

    private var commentCardResolvedHeight: CGFloat {
        commentCardHeight * CommentCardMetrics.heightScale(for: dynamicTypeSize)
    }

    var body: some View {
        SkeletonContainer(suppressesAccessibilityContainer: suppressesAccessibilityContainer) {
            VStack(spacing: 30) {
                descriptionSkeleton
                actionSkeleton
                tagsSkeleton
                previewsSkeleton
                commentsSkeleton
            }
        }
    }

    @ContentBuilder private var descriptionSkeleton: some View {
        let minWidth = descriptionColumnMinWidth
        let itemWidth: (CGFloat, Axis) -> CGFloat = { width, _ in
            min(max(width / 5, minWidth), width * 0.9)
        }
        let strip = ScrollView(.horizontal) {
            HStack {
                ForEach(0..<5, id: \.self) { index in
                    VStack(spacing: 3) {
                        SkeletonTextLine(.caption, width: 44, usesSecondaryFill: true)
                        SkeletonTextLine(.title3, width: 38)
                        SkeletonTextLine(.caption, width: 32, usesSecondaryFill: true)
                    }
                    .containerRelativeFrame(.horizontal, itemWidth)
                    if index < 4 {
                        Divider()
                    }
                }
                .withHorizontalSpacing()
            }
        }
        .scrollIndicators(.hidden)

        if dynamicTypeSize <= .large {
            strip.frame(height: descriptionHeight)
        } else {
            strip.frame(minHeight: descriptionHeight)
        }
    }

    @ContentBuilder private var actionSkeleton: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 12) {
                    SkeletonPill(height: 44, relativeTo: .callout, usesSecondaryFill: true)
                    SkeletonPill(height: 44, relativeTo: .callout, usesSecondaryFill: true)
                }
            } else {
                HStack(spacing: 12) {
                    SkeletonPill(height: 44, relativeTo: .callout, usesSecondaryFill: true)
                    SkeletonPill(height: 44, relativeTo: .callout, usesSecondaryFill: true)
                }
            }
        }
        .padding(.horizontal)
    }

    private var tagsSkeleton: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(0..<3, id: \.self) { rowIndex in
                tagRowSkeleton(rowIndex: rowIndex)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }

    @ContentBuilder private func tagRowSkeleton(rowIndex: Int) -> some View {
        let namespacePill = SkeletonPill(
            width: 68,
            height: 28,
            cornerRadius: 5,
            relativeTo: .subheadline
        )
        let chips = FlowLayout(spacing: 6, lineSpacing: 6) {
            ForEach(tagChipWidths(for: rowIndex), id: \.self) { width in
                SkeletonPill(
                    width: width,
                    height: 28,
                    cornerRadius: 5,
                    relativeTo: .subheadline,
                    usesSecondaryFill: true
                )
            }
        }
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                namespacePill
                chips
            }
        } else {
            HStack(alignment: .top, spacing: 8) {
                namespacePill
                chips
            }
        }
    }

    private var previewsSkeleton: some View {
        VStack(alignment: .leading, spacing: 8) {
            SkeletonTextLine(.title3, width: 96)
                .padding(.horizontal)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(0..<6, id: \.self) { _ in
                        SkeletonBlock(.rect(cornerRadius: GalleryCover.cornerRadius, style: .continuous))
                            .frame(width: previewWidth, height: previewHeight)
                    }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }

    private var commentsSkeleton: some View {
        VStack(alignment: .leading, spacing: 8) {
            SkeletonTextLine(.title3, width: 108)
                .padding(.horizontal)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(0..<2, id: \.self) { index in
                        commentCardSkeleton(index: index)
                    }
                }
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.hidden)
        }
    }

    private func commentCardSkeleton(index: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                SkeletonTextLine(.subheadline, width: index == 0 ? 84 : 96)
                Spacer(minLength: 8)
                SkeletonTextLine(.footnote, width: 64, usesSecondaryFill: true)
            }
            SkeletonTextLine(.callout, widthFraction: 0.94)
            SkeletonTextLine(.callout, widthFraction: index == 0 ? 0.72 : 0.60, usesSecondaryFill: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
        .frame(width: commentCardWidth, height: commentCardResolvedHeight)
        .background(Color(system: .gray5))
        .clipShape(.rect(cornerRadius: CommentCardMetrics.cornerRadius))
    }

    private func tagChipWidths(for rowIndex: Int) -> [CGFloat] {
        switch rowIndex {
        case 0: [64, 82, 56, 74]
        case 1: [76, 58, 90, 62, 68]
        default: [84, 60, 72]
        }
    }
}
#endif

#if os(macOS) || os(visionOS)
/// Shared 4-segment hairline stats rail placeholder used in cold hero and warm-entry headers.
struct MacStatsRailSkeletonView: View {
    var body: some View {
        HStack(spacing: 10) {
            SkeletonTextLine(.caption, width: 92, usesSecondaryFill: true)
            statsHairline
            SkeletonTextLine(.caption, width: 58, usesSecondaryFill: true)
            statsHairline
            SkeletonTextLine(.caption, width: 52, usesSecondaryFill: true)
            statsHairline
            SkeletonTextLine(.caption, width: 76, usesSecondaryFill: true)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var statsHairline: some View {
        Rectangle()
            .fill(Color(system: .separator))
            .frame(width: 1, height: 12)
            .accessibilityHidden(true)
    }
}

/// Shared 5-capsule action pill rail placeholder mirroring `MacGalleryHeroHeader.actionPillRail`.
struct MacActionPillRailSkeletonView: View {
    var body: some View {
        FlowLayout(spacing: 6, lineSpacing: 6) {
            SkeletonPill(width: 72, height: 28, relativeTo: .callout)
            SkeletonPill(width: 96, height: 28, relativeTo: .callout, usesSecondaryFill: true)
            SkeletonPill(width: 88, height: 28, relativeTo: .callout, usesSecondaryFill: true)
            SkeletonPill(width: 68, height: 28, relativeTo: .callout, usesSecondaryFill: true)
            SkeletonPill(width: 94, height: 28, relativeTo: .callout, usesSecondaryFill: true)
        }
    }
}

/// Cold-entry hero placeholder mirroring `MacGalleryHeroHeader` on macOS and visionOS.
struct MacGalleryHeroHeaderSkeletonView: View {
    private static let coverSize = CGSize(width: 144, height: 204)
    private static let coverCornerRadius: CGFloat = 10

    var body: some View {
        SkeletonContainer {
            HStack(alignment: .top, spacing: 20) {
                SkeletonBlock(.rect(cornerRadius: Self.coverCornerRadius, style: .continuous))
                    .frame(width: Self.coverSize.width, height: Self.coverSize.height)

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        SkeletonPill(width: 64, height: 20, cornerRadius: 4, relativeTo: .caption)
                        SkeletonPill(width: 84, height: 20, relativeTo: .caption, usesSecondaryFill: true)
                    }

                    SkeletonTextLine(.title2, widthFraction: 0.90)
                    SkeletonTextLine(.title2, widthFraction: 0.62)
                    SkeletonTextLine(.subheadline, width: 120, usesSecondaryFill: true)

                    MacStatsRailSkeletonView()
                        .padding(.top, 2)

                    Spacer(minLength: 4)

                    MacActionPillRailSkeletonView()
                }
                .frame(minHeight: Self.coverSize.height, alignment: .topLeading)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 16)
        }
    }
}

/// Direction A body placeholder sections mirroring inset Tags card and adaptive Previews grid.
struct MacGalleryDetailBodySkeletonView: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let isInspectorPresented: Bool
    var suppressesAccessibilityContainer = false

    private var previewColumnCount: Int {
        PreviewsSection.macColumnCount(isInspectorPresented: isInspectorPresented)
    }

    private var previewColumns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 12, alignment: .bottom),
            count: previewColumnCount
        )
    }

    private var namespaceColumnWidth: CGFloat {
        #if os(visionOS)
        76
        #else
        72
        #endif
    }

    private var usesStackedTagRow: Bool {
        #if os(visionOS)
        dynamicTypeSize.isAccessibilitySize
        #else
        false
        #endif
    }

    private var cardSurfaceStyle: AnyShapeStyle {
        #if os(visionOS)
        let isOpaque = GalleryInspectorView.usesOpaqueSurface(
            reduceTransparency: reduceTransparency,
            colorSchemeContrast: colorSchemeContrast
        )
        return isOpaque
            ? AnyShapeStyle(GalleryInspectorView.inspectorSurfaceBackground)
            : AnyShapeStyle(.regularMaterial)
        #else
        return AnyShapeStyle(Color(light: Color.black.opacity(0.025), dark: Color.white.opacity(0.04)))
        #endif
    }

    var body: some View {
        SkeletonContainer(suppressesAccessibilityContainer: suppressesAccessibilityContainer) {
            VStack(alignment: .leading, spacing: 16) {
                tagsCardSkeleton
                    .padding(.horizontal, 20)

                previewsGridSkeleton
                    .padding(.horizontal, 4)
            }
        }
    }

    private var tagsCardSkeleton: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(0..<3, id: \.self) { rowIndex in
                tagRowSkeleton(rowIndex: rowIndex)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(cardSurfaceStyle, in: .rect(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    @ContentBuilder private func tagRowSkeleton(rowIndex: Int) -> some View {
        let namespaceText = SkeletonTextLine(.caption, width: 56, usesSecondaryFill: true)
        let chips = FlowLayout(spacing: 4, lineSpacing: 4) {
            ForEach(tagChipWidths(for: rowIndex), id: \.self) { width in
                SkeletonPill(
                    width: width,
                    height: 22,
                    cornerRadius: 5,
                    relativeTo: .caption,
                    usesSecondaryFill: true
                )
            }
        }
        if usesStackedTagRow {
            VStack(alignment: .leading, spacing: 8) {
                namespaceText
                chips
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                namespaceText
                    .frame(width: namespaceColumnWidth, alignment: .trailing)
                chips
            }
        }
    }

    private var previewsGridSkeleton: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SkeletonTextLine(.title3, width: 88)
                SkeletonTextLine(.subheadline, width: 64, usesSecondaryFill: true)
            }
            .padding(.horizontal)

            LazyVGrid(columns: previewColumns, spacing: 12) {
                ForEach(0..<(previewColumnCount * 2), id: \.self) { _ in
                    VStack(spacing: 4) {
                        SkeletonBlock(.rect(cornerRadius: GalleryCover.cornerRadius, style: .continuous))
                            .aspectRatio(Defaults.ImageSize.previewAspect, contentMode: .fit)
                        SkeletonTextLine(.caption, width: 18, usesSecondaryFill: true)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private func tagChipWidths(for rowIndex: Int) -> [CGFloat] {
        switch rowIndex {
        case 0: [58, 74, 52, 68]
        case 1: [66, 54, 82, 60, 64]
        default: [76, 56, 68]
        }
    }
}
#endif
