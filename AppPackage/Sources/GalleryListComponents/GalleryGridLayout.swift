public import SwiftUI

/// The columns the gallery grids of the lists and of Downloads share on iPhone, iPad and visionOS.
public enum GalleryGridLayout {
    #if os(visionOS)
    /// The narrowest a column is at the default text size. It scales with the callout style.
    public static let minimumCellWidth: CGFloat = 192
    public static let columnSpacing: CGFloat = 16
    public static let rowSpacing: CGFloat = 24
    #else
    /// The narrowest a column is at the default text size. It scales with the callout style.
    public static let minimumCellWidth: CGFloat = 180
    public static let columnSpacing: CGFloat = 12
    public static let rowSpacing: CGFloat = 16
    #endif

    /// The effective minimum column width passed to `GridItem.adaptive(minimum:)`, honoring `keepsTwoColumns` on
    /// iPhone below accessibility sizes.
    @MainActor
    public static func effectiveMinimumWidth(
        minimumCellWidth: CGFloat,
        columnSpacing: CGFloat = Self.columnSpacing,
        gridWidth: CGFloat?,
        dynamicTypeSize: DynamicTypeSize,
        keepsTwoColumns: Bool?
    ) -> CGFloat {
        var minimum = minimumCellWidth
        if keepsTwoColumns ?? isOnPhone, let gridWidth, gridWidth >= 2 * columnSpacing,
           !dynamicTypeSize.isAccessibilitySize {
            minimum = min(minimum, ((gridWidth - columnSpacing) / 2).rounded(.down))
        }
        return minimum
    }

    /// How many columns an adaptive grid fits inside `gridWidth` at the given cell minimum and column spacing.
    @MainActor
    public static func columnCount(
        forWidth gridWidth: CGFloat,
        minimumCellWidth: CGFloat = Self.minimumCellWidth,
        columnSpacing: CGFloat = Self.columnSpacing,
        dynamicTypeSize: DynamicTypeSize = .large,
        keepsTwoColumns: Bool? = nil
    ) -> Int {
        guard gridWidth > 0 else { return 1 }
        let minimum = effectiveMinimumWidth(
            minimumCellWidth: minimumCellWidth,
            columnSpacing: columnSpacing,
            gridWidth: gridWidth,
            dynamicTypeSize: dynamicTypeSize,
            keepsTwoColumns: keepsTwoColumns
        )
        let denominator = minimum + columnSpacing
        guard denominator > 0 else { return 1 }
        return max(1, Int(((gridWidth + columnSpacing) / denominator).rounded(.down)))
    }

    /// As many columns as fit at the minimum width. On an iPhone, below the accessibility sizes, never fewer than
    /// two: a 402 pt iPhone leaves the grid 370 pt, which two 180 pt columns and their gap do not fit.
    ///
    /// - Parameters:
    ///   - gridWidth: the width the grid lays its columns in, `nil` before its first layout.
    ///   - keepsTwoColumns: `EnvironmentValues.galleryGridKeepsTwoColumns`, `nil` to follow the device.
    @MainActor
    public static func columns(
        minimumCellWidth: CGFloat, gridWidth: CGFloat?, dynamicTypeSize: DynamicTypeSize, keepsTwoColumns: Bool?
    ) -> [GridItem] {
        let minimum = effectiveMinimumWidth(
            minimumCellWidth: minimumCellWidth,
            columnSpacing: columnSpacing,
            gridWidth: gridWidth,
            dynamicTypeSize: dynamicTypeSize,
            keepsTwoColumns: keepsTwoColumns
        )
        return [GridItem(.adaptive(minimum: minimum), spacing: columnSpacing, alignment: .top)]
    }
}

extension EnvironmentValues {
    /// Whether the gallery grids keep two columns, as they do on an iPhone. `nil` follows the device; a test sets it
    /// to lay a grid out as another device does.
    @Entry public var galleryGridKeepsTwoColumns: Bool?
}
