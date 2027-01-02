import AppComponents
import AppTools
import SwiftUI

/// Skeleton placeholder for the Comments inspector tab and initial empty comments list.
struct CommentsInspectorSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { index in
                        if index > 0 {
                            Divider()
                        }
                        commentCard(index: index)
                    }
                }
            }
            .scrollIndicators(.hidden)
            .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    private func commentCard(index: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                SkeletonTextLine(.subheadline, width: authorWidth(for: index))
                SkeletonTextLine(.footnote, width: 64, usesSecondaryFill: true)
                Spacer(minLength: 8)
                SkeletonPill(width: 36, height: 18, relativeTo: .footnote, usesSecondaryFill: true)
            }
            SkeletonTextLine(.callout, widthFraction: 0.96)
            SkeletonTextLine(.callout, widthFraction: 0.88)
            SkeletonTextLine(.callout, widthFraction: trailingLineFraction(for: index), usesSecondaryFill: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func authorWidth(for index: Int) -> CGFloat {
        switch index % 4 {
        case 0: 84
        case 1: 108
        case 2: 72
        default: 96
        }
    }

    private func trailingLineFraction(for index: Int) -> CGFloat {
        switch index % 4 {
        case 0: 0.56
        case 1: 0.72
        case 2: 0.44
        default: 0.64
        }
    }
}

/// Skeleton placeholder for the Gallery Info inspector tab while gallery detail metadata loads.
struct GalleryInfoInspectorSkeletonView: View {
    #if os(macOS) || os(visionOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif

    var body: some View {
        SkeletonContainer {
            #if os(macOS) || os(visionOS)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(0..<3, id: \.self) { sectionIndex in
                        macSectionCard(sectionIndex: sectionIndex)
                    }
                }
                .padding(16)
            }
            .scrollIndicators(.hidden)
            .platformScrollEdgeEffect(.soft, for: .top)
            #else
            List {
                ForEach(0..<3, id: \.self) { sectionIndex in
                    Section {
                        ForEach(0..<4, id: \.self) { rowIndex in
                            iosRow(sectionIndex: sectionIndex, rowIndex: rowIndex)
                        }
                    } header: {
                        SkeletonTextLine(.footnote, width: sectionHeaderWidth(for: sectionIndex))
                    }
                }
            }
            .platformScrollEdgeEffect(.soft, for: .top)
            #endif
        }
    }

    #if os(macOS) || os(visionOS)
    private var cardSurfaceStyle: AnyShapeStyle {
        #if os(visionOS)
        if GalleryInspectorView.usesOpaqueSurface(
            reduceTransparency: reduceTransparency,
            colorSchemeContrast: colorSchemeContrast
        ) {
            return AnyShapeStyle(GalleryInspectorView.inspectorSurfaceBackground)
        }
        return AnyShapeStyle(.regularMaterial)
        #else
        return AnyShapeStyle(Color(light: .black.opacity(0.032), dark: .white.opacity(0.045)))
        #endif
    }

    private func macSectionCard(sectionIndex: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            SkeletonTextLine(.caption, width: sectionHeaderWidth(for: sectionIndex), usesSecondaryFill: true)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { rowIndex in
                    if rowIndex > 0 {
                        Divider()
                    }
                    HStack(spacing: 12) {
                        SkeletonTextLine(
                            .subheadline,
                            width: labelWidth(sectionIndex: sectionIndex, rowIndex: rowIndex),
                            usesSecondaryFill: true
                        )
                        Spacer(minLength: 12)
                        SkeletonTextLine(
                            .subheadline,
                            width: valueWidth(sectionIndex: sectionIndex, rowIndex: rowIndex)
                        )
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                }
            }
            .background(cardSurfaceStyle)
            .clipShape(.rect(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(system: .separator), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
    }
    #else
    private func iosRow(sectionIndex: Int, rowIndex: Int) -> some View {
        HStack(spacing: 12) {
            SkeletonTextLine(
                .callout,
                width: labelWidth(sectionIndex: sectionIndex, rowIndex: rowIndex),
                usesSecondaryFill: true
            )
            Spacer(minLength: 12)
            SkeletonTextLine(
                .caption,
                width: valueWidth(sectionIndex: sectionIndex, rowIndex: rowIndex)
            )
        }
        .padding(.vertical, 4)
    }
    #endif

    private func sectionHeaderWidth(for sectionIndex: Int) -> CGFloat {
        switch sectionIndex {
        case 0: 68
        case 1: 76
        default: 84
        }
    }

    private func labelWidth(sectionIndex: Int, rowIndex: Int) -> CGFloat {
        switch (sectionIndex + rowIndex) % 4 {
        case 0: 64
        case 1: 82
        case 2: 72
        default: 92
        }
    }

    private func valueWidth(sectionIndex: Int, rowIndex: Int) -> CGFloat {
        switch (sectionIndex + rowIndex) % 4 {
        case 0: 96
        case 1: 76
        case 2: 112
        default: 84
        }
    }
}

/// Skeleton placeholder for `ArchivesView` across sheet and inspector presentations.
struct ArchivesSkeletonView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var itemWidth: CGFloat {
        GalleryLayout.archiveWidth(regular: horizontalSizeClass == .regular)
    }

    private var gridItems: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        #if os(macOS) || os(visionOS)
        return [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ]
        #else
        return [GridItem(.adaptive(minimum: itemWidth, maximum: itemWidth), spacing: 10)]
        #endif
    }

    private var cardHeight: CGFloat {
        #if os(macOS) || os(visionOS)
        88
        #else
        dynamicTypeSize.isAccessibilitySize ? 104 : itemWidth / 1.5
        #endif
    }

    var body: some View {
        SkeletonContainer {
            ScrollView {
                VStack(spacing: 16) {
                    AdaptiveStack(hSpacing: 12, vSpacing: 8) {
                        SkeletonPill(width: 96, height: 32, cornerRadius: 10, relativeTo: .subheadline)
                        SkeletonPill(width: 96, height: 32, cornerRadius: 10, relativeTo: .subheadline)
                    }
                    .frame(maxWidth: .infinity)

                    LazyVGrid(columns: gridItems, spacing: 10) {
                        ForEach(0..<4, id: \.self) { _ in
                            archiveOptionSkeleton
                        }
                    }
                }
                .padding()
            }
            .scrollIndicators(.hidden)
            .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    private var archiveOptionSkeleton: some View {
        VStack(spacing: 10) {
            SkeletonTextLine(.title3, width: 64)
            VStack(spacing: 4) {
                SkeletonTextLine(.caption, width: 52, usesSecondaryFill: true)
                SkeletonPill(width: 44, height: 18, relativeTo: .caption2, usesSecondaryFill: true)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .frame(height: cardHeight)
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
        }
    }
}

/// Skeleton placeholder for `TorrentsView` across sheet and inspector presentations.
struct TorrentsSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            List(0..<5, id: \.self) { index in
                torrentRow(index: index)
                    #if os(macOS) || os(visionOS)
                    .listRowBackground(Color.clear)
                    #endif
            }
            #if os(macOS) || os(visionOS)
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            #endif
            .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    private func torrentRow(index: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    SkeletonTextLine(.headline, widthFraction: 0.92)
                    SkeletonTextLine(.headline, widthFraction: secondLineFraction(for: index))
                }
                Spacer(minLength: 8)
                SkeletonCircle(size: 24, usesSecondaryFill: true)
            }

            HStack(spacing: 8) {
                SkeletonPill(width: 42, height: 18, relativeTo: .footnote, usesSecondaryFill: true)
                SkeletonPill(width: 42, height: 18, relativeTo: .footnote, usesSecondaryFill: true)
                SkeletonPill(width: 48, height: 18, relativeTo: .footnote, usesSecondaryFill: true)
                Spacer(minLength: 8)
                SkeletonPill(width: 60, height: 18, relativeTo: .footnote, usesSecondaryFill: true)
            }

            HStack(spacing: 8) {
                SkeletonTextLine(.footnote, width: 72, usesSecondaryFill: true)
                Spacer(minLength: 8)
                SkeletonTextLine(.footnote, width: 96, usesSecondaryFill: true)
            }
        }
        .padding(.vertical, 6)
    }

    private func secondLineFraction(for index: Int) -> CGFloat {
        switch index % 3 {
        case 0: 0.64
        case 1: 0.50
        default: 0.74
        }
    }
}

/// Skeleton placeholder for `FolderManagerView` during initial empty folder loading.
struct FolderManagerSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            List(0..<5, id: \.self) { index in
                HStack(spacing: 12) {
                    SkeletonCircle(size: 22, usesSecondaryFill: true)
                    SkeletonTextLine(.callout, widthFraction: titleFraction(for: index))
                    Spacer(minLength: 8)
                    SkeletonPill(width: 34, height: 20, relativeTo: .footnote, usesSecondaryFill: true)
                }
                .padding(5)
            }
            .platformScrollEdgeEffect(.soft, for: .top)
        }
    }

    private func titleFraction(for index: Int) -> CGFloat {
        switch index % 4 {
        case 0: 0.44
        case 1: 0.34
        case 2: 0.54
        default: 0.38
        }
    }
}
