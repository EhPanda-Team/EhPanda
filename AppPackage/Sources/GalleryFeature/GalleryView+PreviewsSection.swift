import AppComponents
import AppModels
import AppTools
import Resources
import SwiftUI

// MARK: PreviewsSection
struct PreviewsSection: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let pageCount: Int
    let previewURLs: [Int: URL]
    var isInspectorPresented = false
    let navigatePreviewsAction: () -> Void
    let navigateReadingAction: (Int) -> Void

    private var width: CGFloat {
        GalleryLayout.previewWidth(regular: horizontalSizeClass == .regular)
    }
    private var height: CGFloat { width / Defaults.ImageSize.previewAspect }
    private var macColumnCount: Int {
        isInspectorPresented ? 5 : 6
    }
    private var macGridColumns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: 12, alignment: .bottom),
            count: macColumnCount
        )
    }

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 12) {
            macHeader
                .padding(.horizontal)

            LazyVGrid(columns: macGridColumns, spacing: 12) {
                ForEach(previewURLs.tuples.sorted(by: { $0.0 < $1.0 }), id: \.0) { index, previewURL in
                    VStack(spacing: 4) {
                        Button {
                            navigateReadingAction(index)
                        } label: {
                            PreviewThumbnail(url: previewURL)
                                .aspectRatio(Defaults.ImageSize.previewAspect, contentMode: .fit)
                        }
                        .buttonStyle(.plain)
                        .interactiveHover(.lift, in: GalleryCover.clipShape)
                        .accessibilityLabel(.accessibilityPreviewPage(page: index))

                        Text(index, format: .number)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .padding(.horizontal)
        }
        #else
        SubSection(
            title: .previews,
            showAll: pageCount > 20, showAllAction: navigatePreviewsAction
        ) {
            ScrollView(.horizontal) {
                LazyHStack {
                    ForEach(previewURLs.tuples.sorted(by: { $0.0 < $1.0 }), id: \.0) { index, previewURL in
                        Button {
                            navigateReadingAction(index)
                        } label: {
                            PreviewThumbnail(url: previewURL)
                                .frame(width: width, height: height)
                        }
                        .buttonStyle(.plain)
                        .interactiveHover(.lift, in: GalleryCover.clipShape)
                        // The thumbnail is the button's only content; the page it opens is its name.
                        .accessibilityLabel(.accessibilityPreviewPage(page: index))
                    }
                    // The 8pt spacers that framed the row now are its content margin below.
                }
                .scrollTargetLayout()
            }
            // The Home rows' snapping: a release coasts as before, then settles with the nearest thumbnail's
            // leading edge on the content margin, the 16pt inset the first thumbnail already rests at (an 8pt
            // spacer plus the 8pt stack spacing it had). Many small items, so a hard flick may pass several.
            .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.hidden)
            // A hovered tile lifts past the row's edges, which the scroll view would otherwise cut off.
            .scrollClipDisabled()
        }
        #endif
    }

    #if os(macOS)
    private var macHeader: some View {
        HStack {
            HStack(spacing: 8) {
                Text(.previews)
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)

                if pageCount > 0 {
                    Text(.galleryPagesCount(count: pageCount))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 8)

            if pageCount > 20 {
                Button(action: navigatePreviewsAction) {
                    Text(.viewAll)
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .interactiveHover(.highlight, in: HoverTextCapsule())
            }
        }
    }
    #endif
}

// The thumbnails are remote, so the canvas shows placeholders; this previews the row layout.
#Preview("Previews row") {
    PreviewsSection(
        pageCount: 114,
        previewURLs: [1: .mock, 2: .mock, 3: .mock, 4: .mock],
        navigatePreviewsAction: {},
        navigateReadingAction: { _ in }
    )
}
