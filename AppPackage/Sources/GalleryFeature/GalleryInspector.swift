import AppComponents
public import AppModels
import AppTools
public import ComposableArchitecture
public import Foundation
import Resources
public import SwiftUI

/// Typed routes hosted inside the trailing inspector column on macOS and visionOS.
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

/// The four fixed tabs displayed in the trailing inspector header.
enum GalleryInspectorTab: CaseIterable, Identifiable, Equatable, Sendable {
    case comments
    case archives
    case torrents
    case galleryInfo

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .comments: .comments
        case .archives: .archives
        case .torrents: .torrents
        case .galleryInfo: .inspectorTabInfo
        }
    }

    init?(state: GalleryInspector.State) {
        switch state {
        case .comments: self = .comments
        case .archives: self = .archives
        case .torrents: self = .torrents
        case .galleryInfo: self = .galleryInfo
        case .tagDetail: return nil
        }
    }
}

/// Hosts the active trailing inspector view at 339 pt on macOS and 340 pt on visionOS.
struct GalleryInspectorView: View {
    static let macColumnWidth: CGFloat = 339
    static let visionColumnWidth: CGFloat = 340

    static var selectedTabLabelColor: Color { Color(light: .black, dark: .white) }
    static var unselectedTabLabelColor: Color {
        Color(light: Color.black.opacity(0.62), dark: Color.white.opacity(0.68))
    }
    static var activeTabFillColor: Color { Color(light: .white, dark: Color(system: .gray3)) }
    static var inspectorSurfaceBackground: Color {
        Color(light: .white, dark: Color(red: 0x1E / 255, green: 0x1E / 255, blue: 0x1E / 255))
    }

    static func usesOpaqueSurface(
        reduceTransparency: Bool,
        colorSchemeContrast: ColorSchemeContrast
    ) -> Bool {
        reduceTransparency || colorSchemeContrast == .increased
    }

    static func backdropStyle(
        reduceTransparency: Bool,
        colorSchemeContrast: ColorSchemeContrast
    ) -> AnyShapeStyle {
        if usesOpaqueSurface(
            reduceTransparency: reduceTransparency,
            colorSchemeContrast: colorSchemeContrast
        ) {
            return AnyShapeStyle(inspectorSurfaceBackground)
        }
        #if os(visionOS)
        return AnyShapeStyle(.regularMaterial)
        #else
        return AnyShapeStyle(.clear)
        #endif
    }

    static func chromeSurfaceStyle(
        reduceTransparency: Bool,
        colorSchemeContrast: ColorSchemeContrast
    ) -> AnyShapeStyle {
        if usesOpaqueSurface(
            reduceTransparency: reduceTransparency,
            colorSchemeContrast: colorSchemeContrast
        ) {
            return AnyShapeStyle(inspectorSurfaceBackground)
        }
        return AnyShapeStyle(.ultraThinMaterial)
    }

    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let store: StoreOf<GalleryInspector>
    let gid: String
    let token: String
    let galleryURL: URL?
    let archiveURL: URL?
    var isLoading = false
    let onSelectTab: (GalleryInspectorTab) -> Void

    private var activeTab: GalleryInspectorTab? {
        GalleryInspectorTab(state: store.state)
    }

    private var usesOpaqueTabSurface: Bool {
        Self.usesOpaqueSurface(
            reduceTransparency: reduceTransparency,
            colorSchemeContrast: colorSchemeContrast
        )
    }

    @ContentBuilder var body: some View {
        let content = inspectorContent
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    inspectorHeader
                    Divider()
                }
                .background(
                    Self.chromeSurfaceStyle(
                        reduceTransparency: reduceTransparency,
                        colorSchemeContrast: colorSchemeContrast
                    )
                )
            }
            .background(
                Self.backdropStyle(
                    reduceTransparency: reduceTransparency,
                    colorSchemeContrast: colorSchemeContrast
                )
            )
        #if os(macOS)
        content
            .inspectorColumnWidth(Self.macColumnWidth)
        #elseif os(visionOS)
        HStack(spacing: 0) {
            Divider()
            content
        }
        .frame(width: Self.visionColumnWidth)
        #else
        content
        #endif
    }

    private var inspectorHeader: some View {
        tabStrip
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .frame(minHeight: 52)
    }

    private var tabStrip: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) {
                ForEach(GalleryInspectorTab.allCases) { tab in
                    tabButton(for: tab, fillsWidth: true)
                }
            }
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(GalleryInspectorTab.allCases) { tab in
                        tabButton(for: tab, fillsWidth: false)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
        .padding(2)
        .frame(minHeight: 32)
        .background(Color(system: .tertiaryFill), in: .capsule)
        .overlay {
            Capsule()
                .strokeBorder(Color(system: .separator), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(.inspectorTabsLabel)
    }

    private func tabButton(for tab: GalleryInspectorTab, fillsWidth: Bool) -> some View {
        let isSelected = activeTab == tab
        return Button {
            guard !isSelected else { return }
            onSelectTab(tab)
        } label: {
            Text(tab.title)
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? Self.selectedTabLabelColor : Self.unselectedTabLabelColor)
                .lineLimit(fillsWidth ? 2 : 1)
                .allowsTightening(true)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: !fillsWidth, vertical: true)
                .padding(.horizontal, fillsWidth ? 6 : 10)
                .padding(.vertical, 5)
                .frame(maxWidth: fillsWidth ? .infinity : nil, minHeight: 28)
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
                .fill(Self.activeTabFillColor)
                .overlay {
                    Capsule()
                        .strokeBorder(Color(system: .separator), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
        } else {
            Capsule()
                .fill(Self.activeTabFillColor)
                .shadow(color: .black.opacity(0.08), radius: 2, y: 1)
        }
    }

    @ContentBuilder private var inspectorContent: some View {
        switch store.case {
        case .galleryInfo(let infoStore):
            if isLoading {
                GalleryInfoInspectorSkeletonView()
            } else {
                GalleryInfoView(
                    store: infoStore,
                    gallery: infoStore.gallery,
                    galleryDetail: infoStore.galleryDetail
                )
            }
        case .archives(let archivesStore):
            ArchivesView(
                store: archivesStore,
                gid: gid,
                galleryURL: galleryURL,
                archiveURL: archiveURL,
                isDetailLoading: isLoading,
                embedsNavigationStack: false
            )
        case .torrents(let torrentsStore):
            TorrentsView(
                store: torrentsStore,
                gid: gid,
                token: token,
                isDetailLoading: isLoading,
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
                comments: commentsStore.comments,
                isLoading: isLoading
            )
        }
    }
}
