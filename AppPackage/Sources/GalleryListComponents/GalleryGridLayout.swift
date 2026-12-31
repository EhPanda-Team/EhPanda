public import SwiftUI

/// The columns the gallery grids of the lists and of Downloads share on iPhone, iPad and visionOS.
public enum GalleryGridLayout {
    /// The narrowest a column is at the default text size. It scales with the callout style.
    public static let minimumCellWidth: CGFloat = 180
    public static let columnSpacing: CGFloat = 12

    /// As many columns as fit at the minimum width, and below the accessibility sizes never fewer than two: a 402 pt
    /// iPhone leaves the grid 370 pt, which two 180 pt columns and their gap do not fit.
    ///
    /// - Parameter gridWidth: the width the grid lays its columns in, `nil` before its first layout.
    public static func columns(
        minimumCellWidth: CGFloat, gridWidth: CGFloat?, dynamicTypeSize: DynamicTypeSize
    ) -> [GridItem] {
        var minimum = minimumCellWidth
        if let gridWidth, gridWidth >= 2 * columnSpacing, !dynamicTypeSize.isAccessibilitySize {
            minimum = min(minimum, ((gridWidth - columnSpacing) / 2).rounded(.down))
        }
        return [GridItem(.adaptive(minimum: minimum), spacing: columnSpacing, alignment: .top)]
    }
}
