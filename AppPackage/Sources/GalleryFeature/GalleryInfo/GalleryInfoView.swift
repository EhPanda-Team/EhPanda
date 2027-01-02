import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI
import SystemNotification

struct GalleryInfoView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.locale) private var locale
    #if os(macOS) || os(visionOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif
    @ScaledMetric(relativeTo: .body) private var rowVerticalPadding: CGFloat = 4
    @Bindable private var store: StoreOf<GalleryInfoReducer>
    @SharedReader(.setting) private var setting: Setting
    private let gallery: Gallery
    private let galleryDetail: GalleryDetail

    init(store: StoreOf<GalleryInfoReducer>, gallery: Gallery, galleryDetail: GalleryDetail) {
        self.store = store
        self.gallery = gallery
        self.galleryDetail = galleryDetail
    }

    private var identityInfos: [Info] {
        [
            Info(title: .metadataId, value: galleryDetail.gid, isolatesLTR: true),
            Info(title: .metadataToken, value: gallery.token, isolatesLTR: true),
            Info(title: .metadataTitle, value: galleryDetail.title, prefersStacked: true),
            Info(title: .metadataJapaneseTitle, value: galleryDetail.jpnTitle, prefersStacked: true)
        ]
    }

    private var linkInfos: [Info] {
        [
            Info(
                title: .metadataGalleryUrl,
                value: gallery.galleryURL?.absoluteString,
                prefersStacked: true,
                isolatesLTR: true
            ),
            Info(
                title: .metadataCoverUrl,
                value: galleryDetail.coverURL?.absoluteString,
                prefersStacked: true,
                isolatesLTR: true
            ),
            Info(
                title: .metadataArchiveUrl,
                value: galleryDetail.archiveURL?.absoluteString,
                prefersStacked: true,
                isolatesLTR: true
            ),
            Info(
                title: .metadataTorrentUrl,
                value: URLUtil.galleryTorrents(
                    host: setting.galleryHost,
                    gid: gallery.gid,
                    token: gallery.token
                ).absoluteString,
                prefersStacked: true,
                isolatesLTR: true
            ),
            Info(
                title: .metadataParentUrl,
                value: galleryDetail.parentURL?.absoluteString,
                prefersStacked: true,
                isolatesLTR: true
            )
        ]
    }

    private var detailInfos: [Info] {
        [
            Info(title: .metadataCategory, value: String(localized: galleryDetail.category.value)),
            Info(title: .metadataUploader, value: galleryDetail.uploader),
            Info(title: .metadataPostedDate, value: galleryDetail.formattedDateString),
            Info(title: .metadataVisibility, value: galleryDetail.visibility.value),
            Info(title: .metadataLanguage, value: String(localized: galleryDetail.language.value)),
            Info(title: .metadataPageCount, value: galleryDetail.pageCount.formatted(.number.locale(locale))),
            Info(
                title: .metadataFileSize,
                value: galleryDetail.fileSize.formatted(locale: locale),
                accessibilityValue: galleryDetail.fileSize.spoken(locale: locale)
            )
        ]
    }

    private var activityInfos: [Info] {
        [
            Info(
                title: .metadataFavoritedTimes,
                value: galleryDetail.favoritedCount.formatted(.number.locale(locale))
            ),
            Info(
                title: .metadataFavorited,
                value: galleryDetail.isFavorited ? String(localized: .metadataYes)
                    : String(localized: .metadataNo)
            ),
            Info(title: .metadataRatingCount, value: galleryDetail.ratingCount.formatted(.number.locale(locale))),
            Info(
                title: .metadataAverageRating,
                value: galleryDetail.rating.formatted(
                    .number.locale(locale).precision(.fractionLength(2)).grouping(.never)
                )
            ),
            Info(
                title: .metadataMyRating,
                value: galleryDetail.userRating == 0 ? nil
                    : galleryDetail.userRating.formatted(.number.locale(locale).precision(.fractionLength(1)))
            ),
            Info(title: .metadataTorrentCount, value: galleryDetail.torrentCount.formatted(.number.locale(locale)))
        ]
    }

    private var infos: [Info] {
        identityInfos + linkInfos + detailInfos + activityInfos
    }

    private var macSections: [InfoSection] {
        [
            InfoSection(id: "identity", title: .metadataSectionIdentity, items: identityInfos),
            InfoSection(id: "details", title: .metadataSectionDetails, items: detailInfos),
            InfoSection(id: "activity", title: .metadataSectionActivity, items: activityInfos),
            InfoSection(id: "links", title: .metadataSectionLinks, items: linkInfos)
        ]
    }

    /// Every value on this screen is a URL, an identifier or a title — a string whose meaning lives
    /// in the tail a cap removes first, and one the row exists to let the reader copy. Above the
    /// default size the cap is lifted, so the row grows and the whole token reads; at and below it
    /// the designed three-line budget is kept verbatim. The title beside the value stays flexible
    /// and the row flips to a stack as soon as the pair no longer fits a line, so an uncapped value
    /// wraps across the full width rather than into a narrow trailing column.
    private var valueLineLimit: Int? {
        dynamicTypeSize <= .large ? 3 : nil
    }

    /// The row keeps its designed look — the title, and the value as the copy button (owner
    /// decision, 2026-09-15) — and is one accessibility element: named by the title and carrying the
    /// value, so VoiceOver reads "Gallery URL, https://…" and activates the copy, instead of a bare
    /// URL or identifier as the button's name (the audit's "label not human-readable").
    var body: some View {
        #if os(macOS) || os(visionOS)
        macBody
        #else
        iosBody
        #endif
    }

    #if os(macOS) || os(visionOS)
    private var macBody: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(macSections) { section in
                    macSectionCard(section)
                }
            }
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .platformScrollEdgeEffect(.soft, for: .top)
        .toast($store.scope(\.$toast, action: \.toast))
        .navigationTitle(.metadataGalleryInfo)
    }

    private func macSectionCard(_ section: InfoSection) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(section.title)
                .textCase(.uppercase)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(section.items.enumerated()), id: \.element.id) { index, info in
                    if index > 0 {
                        Divider()
                    }
                    macRow(info)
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

    private func macRow(_ info: Info) -> some View {
        Button {
            if let text = info.value {
                store.send(.copyText(text))
            }
        } label: {
            Group {
                if info.prefersStacked {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(info.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(valueText(for: info))
                            .font(.subheadline)
                            .foregroundStyle(info.value == nil ? .tertiary : .primary)
                            .multilineTextAlignment(.leading)
                            .environment(\.layoutDirection, effectiveLayoutDirection(for: info))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) {
                            Text(info.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                            Spacer(minLength: 12)
                            Text(valueText(for: info))
                                .font(.subheadline)
                                .foregroundStyle(info.value == nil ? .tertiary : .primary)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                                .environment(\.layoutDirection, effectiveLayoutDirection(for: info))
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(info.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                            Text(valueText(for: info))
                                .font(.subheadline)
                                .foregroundStyle(info.value == nil ? .tertiary : .primary)
                                .multilineTextAlignment(.leading)
                                .environment(\.layoutDirection, effectiveLayoutDirection(for: info))
                        }
                    }
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: .rect(cornerRadius: 0))
        .disabled(info.value == nil)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(info.title)
        .accessibilityValue(info.accessibilityValue ?? valueText(for: info))
        .contextMenu {
            Button {
                if let text = info.value {
                    store.send(.copyText(text))
                }
            } label: {
                Label(.copy, systemSymbol: .documentOnDocument)
            }
            .disabled(info.value == nil)
        }
    }
    #endif

    private var iosBody: some View {
        List(infos) { info in
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    Text(info.title)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 12)
                    content(for: info, lineLimit: 1)
                        .fixedSize(horizontal: true, vertical: false)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(info.title)
                    content(for: info, lineLimit: valueLineLimit)
                }
            }
            .padding(.vertical, rowVerticalPadding)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(info.title)
            .accessibilityValue(info.accessibilityValue ?? valueText(for: info))
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .toast($store.scope(\.$toast, action: \.toast))
        .navigationTitle(.metadataGalleryInfo)
    }

    private func content(for info: Info, lineLimit: Int?) -> some View {
        Button {
            if let text = info.value {
                store.send(.copyText(text))
            }
        } label: {
            Text(valueText(for: info))
                .lineLimit(lineLimit)
                .font(.caption)
                .foregroundStyle(.tint)
                .multilineTextAlignment(.leading)
                .environment(\.layoutDirection, effectiveLayoutDirection(for: info))
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: HoverTextCapsule())
    }

    private func effectiveLayoutDirection(for info: Info) -> LayoutDirection {
        (info.isolatesLTR && info.value != nil) ? .leftToRight : layoutDirection
    }

    private func valueText(for info: Info) -> String {
        info.value ?? String(localized: .metadataNone)
    }
}

private struct InfoSection: Identifiable {
    let id: String
    let title: LocalizedStringResource
    let items: [Info]
}

private struct Info: Identifiable {
    var id: Int { String(localized: title).hashValue }
    let title: LocalizedStringResource
    let value: String?
    let accessibilityValue: String?
    let prefersStacked: Bool
    let isolatesLTR: Bool

    init(
        title: LocalizedStringResource,
        value: String?,
        accessibilityValue: String? = nil,
        prefersStacked: Bool = false,
        isolatesLTR: Bool = false
    ) {
        self.title = title
        self.value = value
        self.accessibilityValue = accessibilityValue
        self.prefersStacked = prefersStacked
        self.isolatesLTR = isolatesLTR
    }
}

#Preview("Loaded") {
    NavigationStack {
        GalleryInfoView(
            store: .init(
                initialState: .init(gallery: .preview, galleryDetail: .preview),
                reducer: GalleryInfoReducer.init
            ),
            gallery: .preview,
            galleryDetail: .preview
        )
    }
}
