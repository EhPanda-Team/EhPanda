import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
public import Foundation
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// Typed routes hosted inside the trailing inspector column on macOS.
@Reducer
public enum GalleryInspector {
    case galleryInfo(GalleryInfoReducer)
    case archives(ArchivesReducer)
    case torrents(TorrentsReducer)
    @ReducerCaseIgnored case tagDetail(TagDetail)
    case comments(CommentsReducer)
}

extension GalleryInspector.State: Equatable {}

/// Remembers which inspector route was shown last so toggling the inspector reopens it cleanly.
public enum GalleryInspectorKind: Equatable, Sendable {
    case galleryInfo
    case archives
    case torrents
    case tagDetail(TagDetail)
    case comments
}

/// The four fixed tabs displayed in the macOS trailing sidebar header.
enum GalleryInspectorTab: CaseIterable, Identifiable, Equatable, Sendable {
    case info
    case comments
    case archives
    case torrents

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .info: .inspectorTabInfo
        case .comments: .comments
        case .archives: .archives
        case .torrents: .torrents
        }
    }

    init?(state: GalleryInspector.State) {
        switch state {
        case .galleryInfo: self = .info
        case .comments: self = .comments
        case .archives: self = .archives
        case .torrents: self = .torrents
        case .tagDetail: return nil
        }
    }
}

/// Hosts the active trailing inspector view at the designed 339 pt column width.
struct GalleryInspectorView: View {
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let store: StoreOf<GalleryInspector>
    let gid: String
    let token: String
    let galleryURL: URL?
    let archiveURL: URL?
    let onSelectTab: (GalleryInspectorTab) -> Void
    let onToggleInspector: () -> Void

    private var activeTab: GalleryInspectorTab? {
        GalleryInspectorTab(state: store.state)
    }

    private var usesOpaqueTabSurface: Bool {
        colorSchemeContrast == .increased || reduceTransparency
    }

    @ContentBuilder var body: some View {
        let content = inspectorContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    inspectorHeader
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

    private var inspectorHeader: some View {
        HStack(spacing: 6) {
            tabStrip
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onToggleInspector) {
                Label(.inspectorHide, systemSymbol: .sidebarTrailing)
                    .labelStyle(.iconOnly)
                    .font(.body.weight(.medium))
                    .frame(width: 28, height: 28)
                    .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .interactiveHover(.highlight, in: .circle)
            #if os(macOS)
            .help(.inspectorHide)
            #endif
        }
        .padding(.horizontal, 8)
        .frame(height: 52)
    }

    private var tabStrip: some View {
        PlatformGlassEffectContainer(spacing: 2) {
            HStack(spacing: 2) {
                ForEach(GalleryInspectorTab.allCases) { tab in
                    tabButton(for: tab)
                }
            }
            .padding(2)
            .frame(height: 32)
            .background(Color(system: .tertiaryFill), in: .capsule)
            .overlay {
                Capsule()
                    .strokeBorder(Color(system: .separator), lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(.inspectorTabsLabel)
        }
    }

    private func tabButton(for tab: GalleryInspectorTab) -> some View {
        let isSelected = activeTab == tab
        return Button {
            guard !isSelected else { return }
            onSelectTab(tab)
        } label: {
            Text(tab.title)
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? .primary : .secondary)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background {
                    if isSelected {
                        activeTabPill
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: .capsule)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .animation(.default, value: activeTab)
    }

    @ViewBuilder private var activeTabPill: some View {
        if usesOpaqueTabSurface {
            Capsule()
                .fill(Color(light: .white, dark: Color(system: .gray3)))
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
        } else {
            Capsule()
                .fill(Color(light: .white, dark: Color(system: .gray3)))
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
                .platformGlassEffect(.regular, in: .capsule)
        }
    }

    @ContentBuilder private var inspectorContent: some View {
        switch store.case {
        case .galleryInfo(let infoStore):
            GalleryInfoView(
                store: infoStore,
                gallery: infoStore.gallery,
                galleryDetail: infoStore.galleryDetail
            )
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
}
