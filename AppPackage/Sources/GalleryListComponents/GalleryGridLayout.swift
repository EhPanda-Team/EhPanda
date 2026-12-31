public import SwiftUI

/// The columns the gallery grids of the lists and of Downloads share on iPhone, iPad and visionOS.
public enum GalleryGridLayout {
    /// The narrowest a column is at the default text size. It scales with the callout style.
    public static let minimumCellWidth: CGFloat = 180
    public static let columnSpacing: CGFloat = 12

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
        var minimum = minimumCellWidth
        if keepsTwoColumns ?? isOnPhone, let gridWidth, gridWidth >= 2 * columnSpacing,
           !dynamicTypeSize.isAccessibilitySize {
            minimum = min(minimum, ((gridWidth - columnSpacing) / 2).rounded(.down))
        }
        return [GridItem(.adaptive(minimum: minimum), spacing: columnSpacing, alignment: .top)]
    }
}

extension EnvironmentValues {
    /// Whether the gallery grids keep two columns, as they do on an iPhone. `nil` follows the device; a test sets it
    /// to lay a grid out as another device does.
    @Entry public var galleryGridKeepsTwoColumns: Bool?
}
