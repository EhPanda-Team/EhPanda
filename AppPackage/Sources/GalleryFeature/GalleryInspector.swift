import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
public import Foundation
import Resources
public import SwiftUI

/// Typed routes hosted inside the trailing inspector column on macOS.
@Reducer
public enum GalleryInspector {
    case galleryInfo(GalleryInfoReducer)
    case previews(PreviewsReducer)
    case archives(ArchivesReducer)
    case torrents(TorrentsReducer)
    @ReducerCaseIgnored case tagDetail(TagDetail)
    case comments(CommentsReducer)
}

extension GalleryInspector.State: Equatable {}

/// Remembers which inspector route was shown last so toggling the inspector reopens it cleanly.
public enum GalleryInspectorKind: Equatable, Sendable {
    case galleryInfo
    case previews
    case archives
    case torrents
    case tagDetail(TagDetail)
    case comments
}

/// Hosts the active trailing inspector view at the designed 339 pt column width.
struct GalleryInspectorView: View {
    let store: StoreOf<GalleryInspector>
    let gid: String
    let token: String
    let galleryURL: URL?
    let archiveURL: URL?

    @ContentBuilder var body: some View {
        let content = inspectorContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    Text(inspectorTitle)
                        .font(.headline)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .accessibilityAddTraits(.isHeader)
                    Divider()
                }
                .background(.bar)
            }
        #if os(macOS)
        content
            .inspectorColumnWidth(339)
        #else
        content
        #endif
    }

    @ContentBuilder private var inspectorContent: some View {
        switch store.case {
        case .galleryInfo(let infoStore):
            GalleryInfoView(
                store: infoStore,
                gallery: infoStore.gallery,
                galleryDetail: infoStore.galleryDetail
            )
        case .previews(let previewsStore):
            PreviewsView(store: previewsStore)
        case .archives(let archivesStore):
            if let galleryURL, let archiveURL {
                ArchivesView(
                    store: archivesStore,
                    gid: gid,
                    galleryURL: galleryURL,
                    archiveURL: archiveURL,
                    embedsNavigationStack: false
                )
            } else {
                ErrorView(error: .notFound)
            }
        case .torrents(let torrentsStore):
            TorrentsView(
                store: torrentsStore,
                gid: gid,
                token: token,
                embedsNavigationStack: false
            )
        case .tagDetail(let detail):
            TagDetailView(detail: detail, embedsNavigationStack: false)
        case .comments(let commentsStore):
            CommentsView(
                store: commentsStore,
                gid: commentsStore.gid,
                token: commentsStore.token,
                apiKey: commentsStore.apiKey,
                galleryURL: commentsStore.galleryURL,
                comments: commentsStore.comments
            )
        }
    }

    private var inspectorTitle: String {
        switch store.state {
        case .galleryInfo:
            String(localized: .metadataGalleryInfo)
        case .previews:
            String(localized: .previews)
        case .archives:
            String(localized: .archives)
        case .torrents:
            String(localized: .torrents)
        case .tagDetail(let detail):
            detail.title.emojisRipped
        case .comments:
            String(localized: .comments)
        }
    }
}
