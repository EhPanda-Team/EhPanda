import AppComponents
import AppModels
import AppTools
import SwiftUI

/// Pure adaptive sizing rules for Home skeletons across iPhone, iPad, macOS, and visionOS.
enum HomeSkeletonMetrics: Sendable {
    static let macFrontPageTileWidth: CGFloat = 132.5
    static let macFrontPageSpacing: CGFloat = 12
    static let frontPageLeadingMargin: CGFloat = 20
    static let frontPageColumnSpacing: CGFloat = 20

    static func frontPageColumnCount(
        forWidth width: CGFloat,
        isMac: Bool,
        isVision: Bool,
        isRich: Bool,
        coverWidth: CGFloat? = nil
    ) -> Int {
        guard width > 0 else { return 2 }
        let columnSpacing: CGFloat = isMac ? macFrontPageSpacing : frontPageColumnSpacing
        let defaultWidth: CGFloat = if isMac {
            macFrontPageTileWidth
        } else if isVision {
            GalleryCoverStyle.homeFrontPage.size(scale: 1, displayScale: 2).width
        } else if isRich {
            width >= 744
                ? GalleryCoverStyle.homeFrontPage.size(scale: 1, displayScale: 2).width
                : GalleryCoverStyle.homeCompact.size(scale: 1, displayScale: 2).width
        } else {
            GalleryCoverStyle.standard.size(scale: 1, displayScale: 2).width
        }
        let cellWidth = max(1, coverWidth ?? defaultWidth)
        let usableWidth = max(cellWidth, width - frontPageLeadingMargin)
        let count = Int(((usableWidth + columnSpacing) / (cellWidth + columnSpacing)).rounded(.up))
        return min(max(count, 2), 16)
    }

    static func usesTwoToplistColumns(
        viewportWidth: CGFloat,
        rankingCoverWidth: CGFloat,
        isMac: Bool
    ) -> Bool {
        let minimumTextWidth: CGFloat = isMac ? 200 : 280
        let singleColumnWidth = rankingCoverWidth + 44 + minimumTextWidth
        let twoColumnMinimumWidth = singleColumnWidth * 2 + 8
        return viewportWidth * 0.8 >= twoColumnMinimumWidth
    }
}

/// Matched-layout initial-load skeleton mirroring Home across iPhone, iPad, macOS, and visionOS.
struct HomeSkeletonView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @GalleryCoverMetrics(.homeCompact) private var compactCoverSize
    @GalleryCoverMetrics(.homeRanking) private var rankingCoverSize
    @State private var viewportSize: CGSize = .zero

    private var isMac: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }

    private var isRegularWidth: Bool {
        #if os(macOS)
        horizontalSizeClass != .compact
        #else
        horizontalSizeClass == .regular
        #endif
    }

    private var effectiveSize: CGSize {
        if viewportSize.width > 0 {
            return viewportSize
        }
        #if os(macOS)
        return CGSize(width: 900, height: 800)
        #elseif os(visionOS)
        return CGSize(width: 1000, height: 800)
        #else
        return isRegularWidth ? CGSize(width: 820, height: 900) : CGSize(width: 390, height: 844)
        #endif
    }

    private var galleryViewport: GalleryViewport {
        GalleryViewport(size: effectiveSize, isRegularWidth: isRegularWidth)
    }

    private var usesCompactCard: Bool {
        !galleryViewport.isLarge
    }

    private var maximumCardHeight: CGFloat {
        galleryViewport.maximumSlideshowHeight
    }

    private var cardWidth: CGFloat {
        let minimumHeight = usesCompactCard
            ? compactCoverSize.height + 2 * HomeSlideshowSizing.compactPadding
            : HomeSlideshowSizing.regularMinimumContentHeight + 2 * HomeSlideshowSizing.regularPadding
        let width = HomeSlideshowSizing.cardWidth(
            availableWidth: effectiveSize.width,
            minimumHeight: minimumHeight,
            showsRichInformation: true
        )
        return isMac ? min(width, 640) : width
    }

    private var maximumFrontPageCoverHeight: CGFloat? {
        galleryViewport.isLarge ? nil : compactCoverSize.height
    }

    var body: some View {
        SkeletonContainer {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    popularSection
                        .padding(.vertical)
                    frontPageSection
                        .padding(.vertical)
                    toplistsSection
                        .padding(.vertical)
                    #if !os(macOS)
                    moreSection
                        .padding(.vertical)
                    #endif
                }
                .frame(minWidth: 0, maxWidth: .infinity)
            }
            .platformScrollEdgeEffect(.soft, for: .top)
        }
        .onGeometryChange(for: CGSize.self, of: \.size) {
            viewportSize = $0
        }
    }

    private var popularSection: some View {
        HStack(spacing: HomeSlideshowSizing.cardSpacing) {
            popularCard
                .opacity(0.6)
            popularCard
            popularCard
                .opacity(0.6)
        }
        .fixedSize(horizontal: true, vertical: false)
        .frame(width: effectiveSize.width)
        .clipped()
    }

    private var popularCard: some View {
        Group {
            if usesCompactCard {
                compactPopularCard
            } else {
                regularPopularCard
            }
        }
        .padding(usesCompactCard ? HomeSlideshowSizing.compactPadding : HomeSlideshowSizing.regularPadding)
        .frame(width: cardWidth)
        .background(Color.homeCardFallback, in: .rect(cornerRadius: 15))
    }

    @ViewBuilder private var compactPopularCard: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 16) {
                    SkeletonCover(style: .homeCompact)
                    VStack(alignment: .leading, spacing: 0) {
                        SkeletonTextLine(.subheadline, widthFraction: 0.94)
                        SkeletonTextLine(.subheadline, widthFraction: 0.68)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                VStack(alignment: .leading, spacing: 4) {
                    statLine(labelWidth: 64, valueWidth: 36)
                    statLine(labelWidth: 68, valueWidth: 32)
                    statLine(labelWidth: 84, valueWidth: 72)
                }
            }
        } else {
            HStack(alignment: .top, spacing: 16) {
                SkeletonCover(style: .homeCompact)
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        SkeletonTextLine(.subheadline, widthFraction: 0.94)
                        SkeletonTextLine(.subheadline, widthFraction: 0.68)
                    }
                    Spacer(minLength: 4)
                    HStack(spacing: 14) {
                        statColumn(labelWidth: 36, valueWidth: 28)
                        statColumn(labelWidth: 38, valueWidth: 26)
                        statColumn(labelWidth: 46, valueWidth: 48)
                    }
                    HStack(spacing: 6) {
                        SkeletonPill(
                            width: 52, height: 18, cornerRadius: 5,
                            relativeTo: .caption2, usesSecondaryFill: true
                        )
                        SkeletonPill(
                            width: 60, height: 18, cornerRadius: 5,
                            relativeTo: .caption2, usesSecondaryFill: true
                        )
                    }
                }
                .frame(minHeight: compactCoverSize.height)
            }
        }
    }

    private var regularPopularCard: some View {
        HStack(spacing: 30) {
            SkeletonCover(style: .homeSlideshow)
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    SkeletonTextLine(.title2, widthFraction: 0.92)
                    SkeletonTextLine(.title2, widthFraction: 0.64)
                }
                Spacer(minLength: 4)
                HStack(spacing: 12) {
                    SkeletonTextLine(.subheadline, width: 48, usesSecondaryFill: true)
                    SkeletonTextLine(.subheadline, width: 64, usesSecondaryFill: true)
                }
                HStack(spacing: 28) {
                    statColumn(labelWidth: 44, valueWidth: 32)
                    statColumn(labelWidth: 58, valueWidth: 64)
                }
                HStack(spacing: 6) {
                    SkeletonPill(width: 60, height: 22, cornerRadius: 6, relativeTo: .caption, usesSecondaryFill: true)
                    SkeletonPill(width: 72, height: 22, cornerRadius: 6, relativeTo: .caption, usesSecondaryFill: true)
                    SkeletonPill(width: 56, height: 22, cornerRadius: 6, relativeTo: .caption, usesSecondaryFill: true)
                }
            }
            .frame(minHeight: HomeSlideshowSizing.regularMinimumContentHeight)
        }
    }

    private func statColumn(labelWidth: CGFloat, valueWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            SkeletonTextLine(.caption, width: labelWidth, usesSecondaryFill: true)
            SkeletonTextLine(.caption, width: valueWidth)
        }
    }

    private func statLine(labelWidth: CGFloat, valueWidth: CGFloat) -> some View {
        HStack(spacing: 8) {
            SkeletonTextLine(.caption, width: labelWidth, usesSecondaryFill: true)
            SkeletonTextLine(.caption, width: valueWidth)
        }
    }

    private var frontPageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeaderSkeleton(titleWidth: 112, showsAction: true)
            HomeFrontPageWallSkeleton(
                isRich: true,
                maximumCoverHeight: maximumFrontPageCoverHeight,
                suppressesAccessibilityContainer: true
            )
        }
    }

    private var toplistsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeaderSkeleton(titleWidth: 96, showsAction: true)
            VStack(alignment: .leading, spacing: 8) {
                SkeletonTextLine(.subheadline, width: 88, usesSecondaryFill: true)
                HomeToplistsRowsSkeleton(
                    stacksSixGalleries: false,
                    showsRichInformation: true,
                    viewportWidth: effectiveSize.width,
                    suppressesAccessibilityContainer: true
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 5)
        }
    }

    #if !os(macOS)
    private var moreSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionHeaderSkeleton(titleWidth: 64, showsAction: false)
            HStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { _ in
                    HomeDestinationCardSkeleton(
                        width: HomeDestinationCard.width(
                            in: effectiveSize.width,
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
                        )
                    )
                    .padding(.leading, 20)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .frame(width: effectiveSize.width, alignment: .leading)
            .clipped()
        }
    }
    #endif

    private func sectionHeaderSkeleton(titleWidth: CGFloat, showsAction: Bool) -> some View {
        HStack {
            SkeletonTextLine(.title3, width: titleWidth)
            Spacer()
            if showsAction {
                SkeletonPill(width: 60, height: 18, cornerRadius: 9, relativeTo: .subheadline, usesSecondaryFill: true)
            }
        }
        .padding(.horizontal)
    }
}

/// 2-row adaptive Front Page cover wall skeleton used both on initial Home load and per-section loading.
struct HomeFrontPageWallSkeleton: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var containerWidth: CGFloat = .zero

    private let isRich: Bool
    private let coverStyle: GalleryCoverStyle
    private let maximumCoverHeight: CGFloat?
    private let suppressesAccessibilityContainer: Bool

    init(
        isRich: Bool = true,
        coverStyle: GalleryCoverStyle = .homeFrontPage,
        maximumCoverHeight: CGFloat? = nil,
        suppressesAccessibilityContainer: Bool = false
    ) {
        self.isRich = isRich
        self.coverStyle = coverStyle
        self.maximumCoverHeight = maximumCoverHeight
        self.suppressesAccessibilityContainer = suppressesAccessibilityContainer
    }

    private var isMac: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }

    private var isVision: Bool {
        #if os(visionOS)
        true
        #else
        false
        #endif
    }

    private var resolvedCoverStyle: GalleryCoverStyle {
        guard isRich else { return .standard }
        if coverStyle != .homeFrontPage {
            return coverStyle
        }
        return horizontalSizeClass == .regular ? .homeFrontPage : .homeCompact
    }

    private var effectiveWidth: CGFloat {
        if containerWidth > 0 {
            return containerWidth
        }
        if isMac {
            return 900
        }
        if isVision {
            return 1000
        }
        return horizontalSizeClass == .regular ? 820 : 390
    }

    var body: some View {
        SkeletonContainer(suppressesAccessibilityContainer: suppressesAccessibilityContainer) {
            wallContent
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) {
            containerWidth = $0
        }
    }

    @ViewBuilder private var wallContent: some View {
        #if os(macOS)
        let columns = HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: effectiveWidth,
            isMac: true,
            isVision: false,
            isRich: isRich
        )
        HStack(alignment: .top, spacing: HomeSkeletonMetrics.macFrontPageSpacing) {
            ForEach(0..<columns, id: \.self) { columnIndex in
                VStack(alignment: .leading, spacing: HomeSkeletonMetrics.macFrontPageSpacing) {
                    ForEach(0..<2, id: \.self) { rowOffset in
                        HomeMacTileSkeleton(rowIndex: columnIndex * 2 + rowOffset)
                            .frame(width: HomeSkeletonMetrics.macFrontPageTileWidth, alignment: .top)
                    }
                }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.leading, HomeSkeletonMetrics.frontPageLeadingMargin)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .clipped()
        #else
        HomeFrontPageSkeletonWallContent(
            containerWidth: effectiveWidth,
            isVision: isVision,
            isRich: isRich,
            coverStyle: resolvedCoverStyle,
            maximumCoverHeight: maximumCoverHeight
        )
        #endif
    }
}

#if os(macOS)
private struct HomeMacTileSkeleton: View {
    let rowIndex: Int

    private var secondTitleFraction: CGFloat {
        rowIndex.isMultiple(of: 2) ? 0.68 : 0.56
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkeletonCover(aspectRatio: GalleryCoverStyle.aspectRatio, cornerRadius: 15)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 5) {
                VStack(alignment: .leading, spacing: 0) {
                    SkeletonTextLine(.callout, widthFraction: 0.95)
                    SkeletonTextLine(.callout, widthFraction: secondTitleFraction)
                }
                HStack(spacing: 10) {
                    SkeletonTextLine(.footnote, width: 42, usesSecondaryFill: true)
                    Spacer(minLength: 4)
                    SkeletonTextLine(.footnote, width: 44, usesSecondaryFill: true)
                }
                SkeletonTextLine(.caption, width: 72, usesSecondaryFill: true)
            }
            .padding(.top)
        }
        .accessibilityHidden(true)
    }
}
#else
private struct HomeFrontPageSkeletonWallContent: View {
    @GalleryCoverMetrics private var coverSize: CGSize

    let containerWidth: CGFloat
    let isVision: Bool
    let isRich: Bool
    let coverStyle: GalleryCoverStyle
    let maximumCoverHeight: CGFloat?

    init(
        containerWidth: CGFloat,
        isVision: Bool,
        isRich: Bool,
        coverStyle: GalleryCoverStyle,
        maximumCoverHeight: CGFloat?
    ) {
        self.containerWidth = containerWidth
        self.isVision = isVision
        self.isRich = isRich
        self.coverStyle = coverStyle
        self.maximumCoverHeight = maximumCoverHeight
        _coverSize = GalleryCoverMetrics(coverStyle, maximumHeight: maximumCoverHeight)
    }

    private var columnCount: Int {
        HomeSkeletonMetrics.frontPageColumnCount(
            forWidth: containerWidth,
            isMac: false,
            isVision: isVision,
            isRich: isRich,
            coverWidth: coverSize.width
        )
    }

    var body: some View {
        HStack(alignment: .top, spacing: HomeSkeletonMetrics.frontPageColumnSpacing) {
            ForEach(0..<columnCount, id: \.self) { columnIndex in
                VStack(alignment: .leading, spacing: isRich ? 26 : 20) {
                    cell(index: columnIndex * 2)
                    cell(index: columnIndex * 2 + 1)
                }
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.leading, HomeSkeletonMetrics.frontPageLeadingMargin)
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .clipped()
    }

    @ViewBuilder
    private func cell(index: Int) -> some View {
        if isRich {
            VStack(alignment: .leading, spacing: 10) {
                SkeletonCover(style: coverStyle, maximumHeight: maximumCoverHeight)
                VStack(alignment: .leading, spacing: 0) {
                    SkeletonTextLine(coverStyle == .homeCompact ? .footnote : .subheadline, widthFraction: 0.94)
                    SkeletonTextLine(
                        coverStyle == .homeCompact ? .footnote : .subheadline,
                        widthFraction: index.isMultiple(of: 2) ? 0.68 : 0.56
                    )
                }
                SkeletonTextLine(.caption, widthFraction: 0.72, usesSecondaryFill: true)
            }
            .frame(width: coverSize.width, alignment: .leading)
        } else {
            SkeletonCover(style: .standard, maximumHeight: maximumCoverHeight)
        }
    }
}
#endif

/// Ranked-row skeleton layout used inside Home skeleton and per-column Toplists loading.
struct HomeToplistsRowsSkeleton: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @GalleryCoverMetrics(.homeRanking) private var rankingCoverSize

    private let stacksSixGalleries: Bool
    private let showsRichInformation: Bool
    private let viewportWidth: CGFloat?
    private let rowCount: Int
    private let suppressesAccessibilityContainer: Bool

    init(
        stacksSixGalleries: Bool = false,
        showsRichInformation: Bool = true,
        viewportWidth: CGFloat? = nil,
        rowCount: Int = 3,
        suppressesAccessibilityContainer: Bool = false
    ) {
        self.stacksSixGalleries = stacksSixGalleries
        self.showsRichInformation = showsRichInformation
        self.viewportWidth = viewportWidth
        self.rowCount = max(rowCount, 1)
        self.suppressesAccessibilityContainer = suppressesAccessibilityContainer
    }

    private var isMac: Bool {
        #if os(macOS)
        true
        #else
        false
        #endif
    }

    private var isRegularWidth: Bool {
        #if os(macOS)
        horizontalSizeClass != .compact
        #else
        horizontalSizeClass == .regular
        #endif
    }

    private var usesTwoColumns: Bool {
        guard !stacksSixGalleries, isRegularWidth else { return false }
        let width = viewportWidth ?? (isMac ? 900 : 820)
        return HomeSkeletonMetrics.usesTwoToplistColumns(
            viewportWidth: width,
            rankingCoverWidth: rankingCoverSize.width,
            isMac: isMac
        )
    }

    var body: some View {
        SkeletonContainer(suppressesAccessibilityContainer: suppressesAccessibilityContainer) {
            if stacksSixGalleries {
                stackedRows(count: max(rowCount, 6), widthFraction: 0.9)
            } else if isRegularWidth {
                regularRows
            } else {
                stackedRows(count: rowCount, widthFraction: 0.7)
            }
        }
    }

    private func stackedRows(count: Int, widthFraction: CGFloat) -> some View {
        VStack(spacing: 10) {
            ForEach(0..<count, id: \.self) { offset in
                VStack(spacing: 10) {
                    HomeRankingRowSkeleton(showsRichInformation: showsRichInformation)
                    Divider().opacity(offset == count - 1 ? 0 : 1)
                }
            }
        }
        .containerRelativeFrame(.horizontal) { width, _ in
            width * widthFraction
        }
    }

    @ViewBuilder private var regularRows: some View {
        Group {
            if usesTwoColumns {
                Grid(alignment: .topLeading, horizontalSpacing: 8, verticalSpacing: 10) {
                    ForEach(0..<3, id: \.self) { offset in
                        GridRow {
                            regularCell(rowIndex: offset, showsDivider: offset < 2)
                            regularCell(rowIndex: offset + 3, showsDivider: offset < 2)
                        }
                    }
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(0..<6, id: \.self) { offset in
                        regularCell(rowIndex: offset, showsDivider: offset < 5)
                    }
                }
                #if os(macOS)
                .frame(maxWidth: 420, alignment: .leading)
                #endif
            }
        }
        #if os(macOS)
        .containerRelativeFrame(.horizontal, alignment: .leading) { width, _ in width * 0.8 }
        #else
        .containerRelativeFrame(.horizontal) { width, _ in width * 0.8 }
        #endif
    }

    private func regularCell(rowIndex: Int, showsDivider: Bool) -> some View {
        VStack(spacing: 10) {
            HomeRankingRowSkeleton(showsRichInformation: showsRichInformation, rowIndex: rowIndex)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Divider().opacity(showsDivider ? 1 : 0)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

private struct HomeRankingRowSkeleton: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let showsRichInformation: Bool
    var rowIndex = 0

    private var secondTitleFraction: CGFloat {
        switch abs(rowIndex) % 3 {
        case 0: 0.70
        case 1: 0.56
        default: 0.78
        }
    }

    var body: some View {
        if !dynamicTypeSize.isAccessibilitySize {
            HStack(alignment: .top) {
                cover
                rankNumber
                textColumn
            }
            .fixedSize(horizontal: false, vertical: true)
        } else if showsRichInformation {
            HStack(alignment: .top) {
                cover
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        rankNumber
                        titleLines
                    }
                    details
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    cover
                    rankNumber
                }
                titleLines
            }
        }
    }

    private var cover: some View {
        SkeletonCover(style: showsRichInformation ? .homeRanking : .compact)
    }

    private var rankNumber: some View {
        SkeletonTextLine(.title2, width: 18)
            .padding(.horizontal, showsRichInformation ? 4 : 16)
    }

    private var titleLines: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkeletonTextLine(showsRichInformation ? .subheadline : .caption, widthFraction: 0.94)
            SkeletonTextLine(showsRichInformation ? .subheadline : .caption, widthFraction: secondTitleFraction)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 4) {
            SkeletonTextLine(.caption, width: 64, usesSecondaryFill: true)
            SkeletonTextLine(.caption, width: 96, usesSecondaryFill: true)
            SkeletonTextLine(.caption, width: 44, usesSecondaryFill: true)
        }
    }

    private var textColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            titleLines
            if showsRichInformation {
                Spacer(minLength: 8)
                details
            }
        }
        .frame(maxWidth: .infinity, maxHeight: showsRichInformation ? .infinity : nil, alignment: .leading)
    }
}

#if !os(macOS)
private struct HomeDestinationCardSkeleton: View {
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                SkeletonTextLine(.title2, width: 96)
                Spacer(minLength: 12)
                SkeletonCircle(size: 32, usesSecondaryFill: true)
            }
            VStack(alignment: .leading, spacing: 2) {
                SkeletonTextLine(.subheadline, widthFraction: 0.92, usesSecondaryFill: true)
                SkeletonTextLine(.subheadline, widthFraction: 0.70, usesSecondaryFill: true)
            }
            Spacer(minLength: 0)
            Divider()
            SkeletonTextLine(.caption, width: 120, usesSecondaryFill: true)
        }
        .frame(maxWidth: .infinity, minHeight: 138, alignment: .topLeading)
        .padding(24)
        .background(Color(system: .secondaryBackground), in: .rect(cornerRadius: 15))
        .frame(width: width)
        .accessibilityHidden(true)
    }
}
#endif
