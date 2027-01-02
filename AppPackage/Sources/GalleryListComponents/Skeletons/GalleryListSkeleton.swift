import AppComponents
public import AppModels
import AppTools
import Sharing
public import SwiftUI

/// Pure gating rules separating initial empty-list skeleton loading from populated refresh and reader-opening states.
public enum GalleryListLoadingPresentation: Sendable {
    public static func showsSkeletons(galleriesIsEmpty: Bool, loadingState: LoadingState) -> Bool {
        galleriesIsEmpty && loadingState == .loading
    }

    public static func showsOpeningOverlay(isOpeningReader: Bool) -> Bool {
        isOpeningReader
    }
}

/// Pure adaptive grid sizing helpers shared between `GalleryListSkeleton` and unit tests.
public enum GalleryListSkeletonMetrics: Sendable {
    public static let macMinimumCellWidth: CGFloat = 132
    public static let macMaximumCellWidth: CGFloat = 170
    public static let macColumnSpacing: CGFloat = 8
    public static let macRowSpacing: CGFloat = 8
    public static let macHorizontalPadding: CGFloat = 12
    public static let maximumGridPlaceholderCount = 28

    /// Matches macOS `GridItem(.adaptive(minimum: 132, maximum: 170), spacing: 8)`.
    public static func macColumnCount(forWidth width: CGFloat) -> Int {
        guard width > 0 else { return 1 }
        let denominator = macMinimumCellWidth + macColumnSpacing
        return max(1, Int(((width + macColumnSpacing) / denominator).rounded(.down)))
    }

    /// Computes a balanced placeholder tile count for `columns` so rows fill evenly without dangling slots.
    public static func gridPlaceholderCount(forColumnCount columns: Int, minimumRows: Int = 3) -> Int {
        let safeColumns = max(columns, 1)
        let safeMinimumRows = max(minimumRows, 1)
        let minimumTiles = 6
        let rowsForMinimumTiles = (minimumTiles + safeColumns - 1) / safeColumns
        let desiredRows = max(safeMinimumRows, rowsForMinimumTiles)
        let maximumRows = max(1, maximumGridPlaceholderCount / safeColumns)
        return min(desiredRows, maximumRows) * safeColumns
    }
}

/// Matched-layout row and adaptive-grid skeleton view reusable by `GalleryList` and `DownloadsView`.
public struct GalleryListSkeleton<Header: View>: View {
    @SharedReader(.setting) private var setting: Setting
    #if !os(macOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.galleryGridKeepsTwoColumns) private var keepsTwoColumns
    @ScaledMetric(relativeTo: .callout) private var minCellWidth = GalleryGridLayout.minimumCellWidth
    #endif
    @State private var gridWidth: CGFloat?

    private let displayMode: GalleryListDisplayMode
    private let showsGridRating: Bool
    private let showsTags: Bool?
    private let notice: LocalizedStringResource?
    private let showsHeader: Bool
    private let rowCount: Int
    private let minimumGridRows: Int
    private let header: Header

    public init(
        displayMode: GalleryListDisplayMode,
        showsGridRating: Bool = true,
        showsTags: Bool? = nil,
        notice: LocalizedStringResource? = nil,
        showsHeader: Bool = false,
        rowCount: Int = 8,
        minimumGridRows: Int = 3,
        @ViewBuilder header: () -> Header
    ) {
        self.displayMode = displayMode
        self.showsGridRating = showsGridRating
        self.showsTags = showsTags
        self.notice = notice
        self.showsHeader = showsHeader
        self.rowCount = max(rowCount, 1)
        self.minimumGridRows = max(minimumGridRows, 1)
        self.header = header()
    }

    private var effectiveDisplayMode: GalleryListDisplayMode {
        #if os(macOS) || os(visionOS)
        .grid
        #else
        displayMode
        #endif
    }

    private var effectiveShowsTags: Bool {
        showsTags ?? setting.showTagsInList
    }

    public var body: some View {
        switch effectiveDisplayMode {
        case .row:
            rowSkeletonList
        case .grid:
            gridSkeletonScroll
        }
    }

    private var rowSkeletonList: some View {
        List {
            if showsHeader {
                Section {
                    header
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            }
            if let notice {
                ListNoticeView(notice: notice)
            }
            ForEach(0..<rowCount, id: \.self) { index in
                SkeletonContainer(suppressesAccessibilityContainer: index > 0) {
                    GalleryDetailCellSkeleton(showsTags: effectiveShowsTags, rowIndex: index)
                }
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
    }

    private var gridSkeletonScroll: some View {
        #if os(macOS)
        ScrollView {
            VStack(spacing: 0) {
                gridScrollContent
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        #else
        ScrollView {
            gridScrollContent
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .gridLeadingMargin()
        #endif
    }

    private var gridScrollContent: some View {
        VStack(spacing: GalleryGridLayout.rowSpacing) {
            if showsHeader {
                header
                    .padding(gridMarginEdges)
                    .padding(.top, GalleryGridLayout.rowSpacing)
            }
            if let notice {
                ListNoticeView(notice: notice)
                    .padding(gridMarginEdges)
                    .padding(.top, showsHeader ? 0 : GalleryGridLayout.rowSpacing)
            }
            SkeletonContainer {
                LazyVGrid(columns: gridColumns, spacing: gridRowSpacing) {
                    ForEach(0..<gridTileCount, id: \.self) { index in
                        GalleryThumbnailCellSkeleton(
                            showsRating: showsGridRating,
                            showsTags: effectiveShowsTags,
                            rowIndex: index
                        )
                        #if os(macOS)
                        .padding(8)
                        #endif
                    }
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.width) {
                    gridWidth = $0
                }
                #if os(macOS)
                .padding(.horizontal, GalleryListSkeletonMetrics.macHorizontalPadding)
                .padding(.top, (notice == nil && !showsHeader) ? 8 : 0)
                .padding(.bottom, 8)
                #else
                .padding(gridMarginEdges)
                #endif
            }
        }
    }

    private var gridMarginEdges: Edge.Set {
        #if os(macOS)
        .horizontal
        #else
        .trailing
        #endif
    }

    private var gridRowSpacing: CGFloat {
        #if os(macOS)
        GalleryListSkeletonMetrics.macRowSpacing
        #else
        GalleryGridLayout.rowSpacing
        #endif
    }

    private var gridTileCount: Int {
        GalleryListSkeletonMetrics.gridPlaceholderCount(
            forColumnCount: gridColumnCount,
            minimumRows: minimumGridRows
        )
    }

    #if os(macOS)
    private var gridColumns: [GridItem] {
        [
            GridItem(
                .adaptive(
                    minimum: GalleryListSkeletonMetrics.macMinimumCellWidth,
                    maximum: GalleryListSkeletonMetrics.macMaximumCellWidth
                ),
                spacing: GalleryListSkeletonMetrics.macColumnSpacing,
                alignment: .top
            )
        ]
    }

    private var gridColumnCount: Int {
        guard let gridWidth else { return 4 }
        return GalleryListSkeletonMetrics.macColumnCount(forWidth: gridWidth)
    }
    #else
    private var gridColumns: [GridItem] {
        GalleryGridLayout.columns(
            minimumCellWidth: minCellWidth,
            gridWidth: gridWidth,
            dynamicTypeSize: dynamicTypeSize,
            keepsTwoColumns: keepsTwoColumns
        )
    }

    private var gridColumnCount: Int {
        if let gridWidth {
            return GalleryGridLayout.columnCount(
                forWidth: gridWidth,
                minimumCellWidth: minCellWidth,
                dynamicTypeSize: dynamicTypeSize,
                keepsTwoColumns: keepsTwoColumns
            )
        }
        return (keepsTwoColumns ?? GalleryGridLayout.isOnPhone) && !dynamicTypeSize.isAccessibilitySize ? 2 : 1
    }
    #endif
}

extension GalleryListSkeleton where Header == EmptyView {
    public init(
        displayMode: GalleryListDisplayMode,
        showsGridRating: Bool = true,
        showsTags: Bool? = nil,
        notice: LocalizedStringResource? = nil,
        rowCount: Int = 8,
        minimumGridRows: Int = 3
    ) {
        self.init(
            displayMode: displayMode,
            showsGridRating: showsGridRating,
            showsTags: showsTags,
            notice: notice,
            showsHeader: false,
            rowCount: rowCount,
            minimumGridRows: minimumGridRows,
            header: { EmptyView() }
        )
    }
}

#if DEBUG
#Preview("Row", traits: .sizeThatFitsLayout) {
    GalleryListSkeleton(displayMode: .row)
}

#Preview("Grid", traits: .sizeThatFitsLayout) {
    GalleryListSkeleton(displayMode: .grid)
}
#endif
