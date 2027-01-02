import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import ReadingFeature
import Resources
import SwiftUI

struct PreviewsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Namespace private var readerHeroNamespace
    @State private var readerMountedRegistry = HeroMountedSourceRegistry()
    @State private var readerHeroOrigin: ReaderHeroID?
    @State private var lastReaderPage: Int?

    @Bindable private var store: StoreOf<PreviewsReducer>

    init(store: StoreOf<PreviewsReducer>) {
        self.store = store
    }

    private var gridItems: [GridItem] {
        #if os(macOS)
        Array(
            repeating: GridItem(.flexible(), spacing: 12, alignment: .bottom),
            count: 6
        )
        #else
        [GridItem(
            .adaptive(
                minimum: GalleryLayout.previewGridMinimumWidth(
                    regular: horizontalSizeClass == .regular
                ),
                maximum: GalleryLayout.previewGridMaximumWidth(
                    regular: horizontalSizeClass == .regular
                )
            ),
            spacing: 10,
            alignment: .bottom
        )]
        #endif
    }

    private var gridSpacing: CGFloat {
        #if os(macOS)
        12
        #else
        8
        #endif
    }

    private var pageNumberFont: Font {
        #if os(macOS)
        .caption
        #else
        horizontalSizeClass == .regular ? .callout : .caption
        #endif
    }

    var body: some View {
        let displayPreviewURLs = store.localPreviewURLs.merging(
            store.previewURLs,
            uniquingKeysWith: { local, _ in local }
        )
        let resolvedReaderID = readerMountedRegistry.resolvedReaderSourceID(
            origin: readerHeroOrigin,
            currentPage: lastReaderPage
        )
        ScrollView {
            LazyVGrid(columns: gridItems, spacing: gridSpacing) {
                ForEach(1..<store.gallery.pageCount + 1, id: \.self) { page in
                    VStack {
                        Button {
                            readerHeroOrigin = .previewPage(gid: store.gallery.gid, page: page)
                            lastReaderPage = page
                            store.send(.updateReadingProgress(page))
                            store.send(.openReading(page))
                        } label: {
                            PreviewThumbnail(url: displayPreviewURLs[page])
                        }
                        .buttonStyle(.plain)
                        .interactiveHover(.lift, in: GalleryCover.clipShape)
                        .platformMatchedTransitionSource(
                            id: ReaderHeroID.previewPage(gid: store.gallery.gid, page: page),
                            in: readerHeroNamespace,
                            clipShape: GalleryCover.clipShape
                        )
                        // The thumbnail is the button's only content; the page it opens is its name.
                        .accessibilityLabel(.accessibilityPreviewPage(page: page))
                        Text(page, format: .number)
                            .font(pageNumberFont)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal)
            #if os(macOS)
            .padding(.top, 12)
            #endif
            .padding(.bottom)
        }
        .environment(\.heroMountedRegistry, readerMountedRegistry)
        .onChange(of: store.destination?.reading?.readingProgress) { _, newPage in
            if let newPage {
                lastReaderPage = newPage
            }
        }
        .platformFullScreenCover(
            item: $store.scope(\.$destination, action: \.destination).reading,
            onDismiss: {
                readerHeroOrigin = nil
                lastReaderPage = nil
            }
        ) { store in
            ReadingView(store: store)
                .privacyMask()
                .platformHeroNavigationTransition(
                    sourceID: resolvedReaderID,
                    in: readerHeroNamespace,
                    isZoomEnabled: !reduceMotion && resolvedReaderID != nil
                )
        }
        // Paged lazy loading, driven by what is actually on screen rather than by each cell's
        // appearance. Preview URLs arrive ten at a time, so only every tenth page triggers a fetch;
        // the first page is requested by the reducer on presentation.
        .onScrollTargetVisibilityChange(idType: Int.self) { visiblePages in
            for page in visiblePages where displayPreviewURLs[page] == nil && (page - 1) % 10 == 0 {
                store.send(.fetchPreviewURLs(page))
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(.previews)
        #if os(macOS)
        .navigationSubtitle(
            store.gallery.pageCount > 0
                ? String(localized: .galleryPagesCount(count: store.gallery.pageCount))
                : ""
        )
        #endif
    }
}

#Preview("Loaded") {
    NavigationStack {
        PreviewsView(
            store: .init(initialState: .init(gallery: .preview), reducer: PreviewsReducer.init)
        )
    }
}
