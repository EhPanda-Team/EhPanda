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
    var isGrid = false
    let navigatePreviewsAction: () -> Void
    let navigateReadingAction: (Int) -> Void

    private var width: CGFloat {
        GalleryLayout.previewWidth(regular: horizontalSizeClass == .regular)
    }
    private var height: CGFloat { width / Defaults.ImageSize.previewAspect }
    private var gridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 100, maximum: 130), spacing: 10)]
    }

    var body: some View {
        SubSection(
            title: .previews,
            showAll: pageCount > 20, showAllAction: navigatePreviewsAction
        ) {
            if isGrid {
                LazyVGrid(columns: gridColumns, spacing: 10) {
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
                            #if os(macOS)
                            Text(index, format: .number)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                            #endif
                        }
                    }
                }
                .padding(.horizontal)
            } else {
                ScrollView(.horizontal) {
                    LazyHStack {
                        ForEach(previewURLs.tuples.sorted(by: { $0.0 < $1.0 }), id: \.0) { index, previewURL in
                            VStack(spacing: 4) {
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
                                #if os(macOS)
                                Text(index, format: .number)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                                #endif
                            }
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
        }
    }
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
