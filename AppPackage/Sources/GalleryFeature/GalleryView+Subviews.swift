import AppComponents
import AppLaunchAutomationClient
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Kingfisher
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI
import TagTranslationFeature

// MARK: DescriptionSection
struct DescriptionSection: View {
    @Environment(\.locale) private var locale

    let gallery: Gallery
    let galleryDetail: GalleryDetail
    let navigateGalleryInfoAction: () -> Void

    // 60pt at default (.large); scales with Dynamic Type relative to the row's dominant text style (.title3).
    @ScaledMetric(relativeTo: .title3) private var rowHeight: CGFloat = 60
    /// The designed width floor for one column: 80pt is exactly the width of the five rating stars
    /// drawn at `.caption` at the default size, and they are the widest fixed member any column has
    /// to hold.
    private static let designedColumnMinWidth: CGFloat = 80
    // Scales that floor on the stars' own metric, so it stays the star row as they grow rather than
    // becoming a clip on it. Symbol widths snap to whole points and so track the metric only to
    // within a couple of points — measured across the whole ramp the floor leads the star row
    // everywhere except `.xxxLarge`, where it trails it by 1.7pt, which is less than the symbols'
    // own side bearing. Below the default size the metric would shrink the floor instead; `max`
    // holds it at the designed 80, because narrowing the designed column is not what this is for.
    @ScaledMetric(relativeTo: .caption) private var scaledColumnMinWidth = DescriptionSection.designedColumnMinWidth
    private var columnMinWidth: CGFloat { max(scaledColumnMinWidth, Self.designedColumnMinWidth) }
    // The share of the container one column may take. 90 rather than 100 so a column that has spent
    // its whole budget still leaves a sliver of its neighbour on screen: one that spans the
    // container edge to edge reads as the whole strip and hides that there is more to scroll.
    private let columnWidthFraction: CGFloat = 0.9

    private var infos: [DescScrollInfo] {[
        DescScrollInfo(
            title: .favorited,
            description: String(localized: .favoritedUnit(count: galleryDetail.favoritedCount)),
            value: galleryDetail.favoritedCount.formatted(.number.locale(locale))
        ),
        DescScrollInfo(
            title: .RLocalizable.language,
            description: String(localized: galleryDetail.language.value),
            value: galleryDetail.language.abbreviation,
            isValueDecorative: true
        ),
        DescScrollInfo(
            title: .ratingsCount(count: galleryDetail.ratingCount),
            description: .init(), value: .init(), rating: galleryDetail.rating, isRating: true
        ),
        DescScrollInfo(
            title: .pageCount,
            description: String(localized: .pageCountUnit(count: galleryDetail.pageCount)),
            value: galleryDetail.pageCount.formatted(.number.locale(locale))
        ),
        DescScrollInfo(
            title: .fileSize,
            description: galleryDetail.sizeType,
            value: galleryDetail.fileSize.formattedCount(locale: locale),
            accessibilityDescription: galleryDetail.fileSize.spokenUnit()
        )
    ]}
    /// The strip stays a strip at every size — columns side by side, scrolled horizontally, never
    /// stacked. What gives is a column's *width*.
    ///
    /// The designed rule, a fifth of the container and never below 80 pt, holds the text at the
    /// default size and nothing beyond it: a fifth of a phone is 78 pt, while the five rating stars
    /// alone are 250 pt across at `.accessibility5` and the captions above them three times taller,
    /// so the columns used to abbreviate their captions, then their values, and clip the rating row
    /// at both ends. So the floor scales with the text it has to hold (``columnMinWidth``) and the
    /// whole budget is capped at ``columnWidthFraction`` of the container: a column grows into that
    /// budget and its text wraps inside it, instead of being clipped by it.
    ///
    /// The designed height is a floor at every size, so a caption or tall-script label that wraps
    /// inside its column makes the strip taller rather than being cut off by it. At the default
    /// size the scaled floor is its literal 80, and single-line English/CJK content fits within
    /// the 60 pt floor, preserving default-size parity while supporting tall scripts and wrapped
    /// localized headers.
    var body: some View {
        strip.frame(minHeight: rowHeight)
    }

    private var strip: some View {
        let minWidth = columnMinWidth
        let fraction = columnWidthFraction
        #if os(macOS)
        // 16 pt horizontal margins (32) + 4 dividers (4) + 8 4-pt gaps (32) = 68 pt.
        let fixedOverhead: CGFloat = 32 + 4 + 32
        let metricCount = CGFloat(infos.count)
        let itemWidth: (CGFloat, Axis) -> CGFloat = { width, _ in
            let metricShare = (width - fixedOverhead) / metricCount
            return min(max(metricShare, minWidth), width * fraction)
        }
        return ScrollView(.horizontal) {
            HStack(spacing: 4) {
                ForEach(infos) { info in
                    item(for: info)
                        .containerRelativeFrame(.horizontal, itemWidth)
                    if info != infos.last {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        #else
        let itemWidth: (CGFloat, Axis) -> CGFloat = { width, _ in
            min(max(width / 5, minWidth), width * fraction)
        }
        return ScrollView(.horizontal) {
            HStack {
                ForEach(infos) { info in
                    item(for: info)
                        .containerRelativeFrame(.horizontal, itemWidth)
                    Divider()
                    if info == infos.last {
                        galleryInfoButton
                            .containerRelativeFrame(.horizontal, itemWidth)
                    }
                }
                .withHorizontalSpacing()
            }
        }
        .scrollIndicators(.hidden)
        #endif
    }

    #if !os(macOS)
    private var galleryInfoButton: some View {
        Button(action: navigateGalleryInfoAction) {
            Label(.metadataGalleryInfo, systemSymbol: .ellipsis)
                .labelStyle(.iconOnly)
                .font(.title3.weight(.bold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .interactiveIconHover()
    }
    #endif

    @ContentBuilder private func item(for info: DescScrollInfo) -> some View {
        if info.isRating {
            DescScrollRatingItem(title: info.title, rating: info.rating)
        } else {
            DescScrollItem(
                title: info.title,
                value: info.value,
                description: info.description,
                isValueDecorative: info.isValueDecorative,
                accessibilityDescription: info.accessibilityDescription
            )
        }
    }
}

extension DescriptionSection {
    struct DescScrollInfo: Identifiable, Equatable {
        var id: String { String(localized: title) }
        let title: LocalizedStringResource
        let description: String
        let value: String
        var rating: Float = 0
        var isRating = false
        var isValueDecorative = false
        var accessibilityDescription: String?
    }
    struct DescScrollItem: View {
        let title: LocalizedStringResource
        let value: String
        let description: String
        let isValueDecorative: Bool
        let accessibilityDescription: String?

        var body: some View {
            VStack(spacing: 3) {
                Text(title).textCase(.uppercase).font(.caption)
                valueWithUnit
            }
            .accessibilityElement(children: .combine)
        }

        /// The value and the unit beneath it ("314.3" over "MB", "156" over "Pages") are one reading:
        /// exposed apart, the number is a bare figure the audit reports as "Label not human-readable"
        /// (Phase 16, the file-size column on iPad) and VoiceOver announces without its unit. The
        /// inner stack keeps the outer 3-point spacing, so the column lays out exactly as before.
        private var valueWithUnit: some View {
            VStack(spacing: 3) {
                Text(value)
                    .fontWeight(.medium)
                    .font(.title3)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.default, value: value)
                    .accessibilityHidden(isValueDecorative)
                Text(description)
                    .font(.caption)
                    .accessibilityLabel(accessibilityDescription ?? description)
            }
        }
    }
    struct DescScrollRatingItem: View {
        @Environment(\.locale) private var locale

        let title: LocalizedStringResource
        let rating: Float

        var body: some View {
            VStack(spacing: 3) {
                Text(title)
                    .textCase(.uppercase)
                    .font(.caption)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.default, value: title)
                Text(rating, format: .number.locale(locale).precision(.fractionLength(2)).grouping(.never))
                    .fontWeight(.medium)
                    .font(.title3)
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(rating)))
                    .animation(.default, value: rating)
                // The five symbols are the rating itself, not decoration: three drawn stars for a
                // 4.50 rating misstate the value. They set the column's width floor, so they are
                // never the member that gets clipped. VoiceOver receives the numeric rating once
                // from the text above, so the drawn stars stay out of its combined element.
                RatingView(rating: rating)
                    .font(.caption)
                    .accessibilityHidden(true)
            }
            // One element for the column: the caption-sized star group on its own was a 13-point
            // accessibility element, which the audit reports as a hit region too small (16-24);
            // read together, count, value and stars are one fact anyway.
            .accessibilityElement(children: .combine)
        }
    }
}

// Section-scoped previews: the full GalleryView preview pays the NavigationStack + ScrollView
// scaffolding cost on every canvas update, so iterate on a single section here instead.
#Preview("Description") {
    DescriptionSection(gallery: .preview, galleryDetail: .preview, navigateGalleryInfoAction: {})
}

#Preview("Description, accessibility size") {
    DescriptionSection(gallery: .preview, galleryDetail: .preview, navigateGalleryInfoAction: {})
        .environment(\.dynamicTypeSize, .accessibility5)
}

// MARK: ActionSection
struct ActionSection: View {
    #if DEBUG
    @Dependency(\.appLaunchAutomationClient) private var appLaunchAutomationClient
    #endif
    @SharedReader(.didLogin) private var didLogin: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    let galleryDetail: GalleryDetail
    let userRating: Int
    let showUserRating: Bool
    let showUserRatingAction: () -> Void
    let updateRatingAction: (Int) -> Void
    let confirmRatingAction: (Int) -> Void
    let findSimilarAction: () -> Void
    @State private var ratingViewWidth: CGFloat = 0
    // 24pt at default (.large); scales with Dynamic Type relative to the nearest text style (.title2, 22pt).
    @ScaledMetric(relativeTo: .title2) private var userRatingSymbolSize: CGFloat = 24

    private var isRatingEnabled: Bool {
        #if DEBUG
        // Screenshot-only presentation; account state and production authentication stay unchanged.
        if let route = appLaunchAutomationClient.current()?.captureRoute, case .detail = route {
            return true
        }
        #endif
        return didLogin
    }

    /// Edit Rating once the site has the user's rating, Rate Gallery before (design decision, 2026-11-21). The
    /// label reads the fetched page, not the row's `userRating`: a drag across the stars moves only the row's value,
    /// so a first rating turns it into Edit Rating once the site has accepted it and the page has been fetched again,
    /// never mid-gesture.
    private var ratingButtonTitle: LocalizedStringResource {
        galleryDetail.userRating > 0 ? .editRating : .rateGallery
    }

    var body: some View {
        VStack {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading) {
                    actionButtons
                }
            } else {
                HStack {
                    actionButtons
                }
            }
            if showUserRating {
                HStack {
                    // The user's own rating shows here and nowhere else, in the site's colour for it
                    // (design decision, 2026-11-21).
                    RatingView(rating: Float(userRating) / 2)
                        .font(.system(size: userRatingSymbolSize))
                        .foregroundStyle(
                            galleryDetail.userRatingTint.map({ AnyShapeStyle($0.color) }) ?? AnyShapeStyle(.foreground)
                        )
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                            ratingViewWidth = width
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    updateRatingAction(
                                        GalleryReducer.ratingValue(
                                            locationX: value.location.x,
                                            width: ratingViewWidth,
                                            layoutDirection: layoutDirection
                                        )
                                    )
                                }
                                .onEnded { value in
                                    confirmRatingAction(
                                        GalleryReducer.ratingValue(
                                            locationX: value.location.x,
                                            width: ratingViewWidth,
                                            layoutDirection: layoutDirection
                                        )
                                    )
                                }
                        )
                }
                .padding(.top, 10)
            }
        }
        .padding(.horizontal)
    }

    @ContentBuilder private var actionButtons: some View {
        actionButton(title: ratingButtonTitle, symbol: .squareAndPencil, action: showUserRatingAction)
            .foregroundStyle(isRatingEnabled ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
            .platformHoverEffectDisabled(!isRatingEnabled)
            .disabled(!isRatingEnabled)

        actionButton(title: .findSimilar, symbol: .photoOnRectangleAngled, action: findSimilarAction)
            .foregroundStyle(.primary)
    }

    private func actionButton(
        title: LocalizedStringResource, symbol: SFSymbol, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text(title).bold()
            } icon: {
                Image(systemSymbol: symbol)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #else
        .buttonStyle(.borderless)
        #endif
        .font(.callout)
        .tint(.primary)
        .interactiveHover(.highlight, in: HoverTextCapsule())
    }
}

@MainActor private func previewActionSection(
    siteUserRating: Float, userRatingTint: UserRatingTint?, userRating: Int, showUserRating: Bool
) -> some View {
    var galleryDetail = GalleryDetail.preview
    galleryDetail.userRating = siteUserRating
    galleryDetail.userRatingTint = userRatingTint
    return withDependencies {
        $0.cookieClient = .previewLoggedIn
    } operation: {
        ActionSection(
            galleryDetail: galleryDetail, userRating: userRating, showUserRating: showUserRating,
            showUserRatingAction: {}, updateRatingAction: { _ in }, confirmRatingAction: { _ in },
            findSimilarAction: {}
        )
    }
}

#Preview("Actions") {
    previewActionSection(siteUserRating: 0, userRatingTint: nil, userRating: 0, showUserRating: false)
}

#Preview("Actions (rating shown)") {
    previewActionSection(siteUserRating: 0, userRatingTint: nil, userRating: 7, showUserRating: true)
}

#Preview("Actions (rated)") {
    previewActionSection(siteUserRating: 3.5, userRatingTint: .green, userRating: 7, showUserRating: false)
}

#Preview("Actions (rated, rating shown)") {
    previewActionSection(siteUserRating: 3.5, userRatingTint: .green, userRating: 7, showUserRating: true)
}

// MARK: TagsSection
struct TagsSection: View {
    #if os(visionOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif

    let tags: [GalleryTag]
    let showsImages: Bool
    /// The account's cached My Tags, whose tags carry their symbol (design approved 2026-11-22).
    let myTags: MyTags?
    let galleryHost: GalleryHost
    let voteTagAction: (String, Int) -> Void
    /// Add to My Tags: the tag's full `namespace:tag`.
    let addToMyTagsAction: (String) -> Void
    /// Edit in My Tags: the tag's id in the tag set last chosen on My Tags.
    let editInMyTagsAction: (Int) -> Void
    /// Remove from My Tags: the tag's id in the tag set last chosen on My Tags.
    let removeFromMyTagsAction: (Int) -> Void
    // Carries the tapped tag's namespace alongside the assembled search keyword so the reducer can
    // emit the namespace without parsing it back out of the keyword (which would be tag content).
    let navigateSearchAction: (String, TagNamespace?) -> Void
    let navigateTagDetailAction: (TagDetail) -> Void
    let translateAction: (String) -> TagTranslationLookup
    let copyTextAction: (String) -> Void

    var body: some View {
        #if os(macOS) || os(visionOS)
        VStack(alignment: .leading, spacing: 6) {
            tagRows
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(cardSurfaceStyle, in: .rect(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
                .allowsHitTesting(false)
        }
        #else
        VStack(alignment: .leading) {
            tagRows
        }
        .padding(.horizontal)
        #endif
    }

    private var tagRows: some View {
        ForEach(tags) { tag in
            TagRow(
                tag: tag, showsImages: showsImages, myTags: myTags,
                galleryHost: galleryHost, voteTagAction: voteTagAction,
                addToMyTagsAction: addToMyTagsAction, editInMyTagsAction: editInMyTagsAction,
                removeFromMyTagsAction: removeFromMyTagsAction,
                navigateSearchAction: navigateSearchAction,
                navigateTagDetailAction: navigateTagDetailAction,
                translateAction: translateAction, copyTextAction: copyTextAction
            )
        }
    }

    #if os(macOS) || os(visionOS)
    private var cardSurfaceStyle: AnyShapeStyle {
        #if os(visionOS)
        let isOpaque = GalleryInspectorView.usesOpaqueSurface(
            reduceTransparency: reduceTransparency, colorSchemeContrast: colorSchemeContrast
        )
        return isOpaque
            ? AnyShapeStyle(GalleryInspectorView.inspectorSurfaceBackground)
            : AnyShapeStyle(.regularMaterial)
        #else
        return AnyShapeStyle(Color(light: Color.black.opacity(0.025), dark: Color.white.opacity(0.04)))
        #endif
    }
    #endif
}

extension TagsSection {
    struct TagRow: View {
        @SharedReader(.didLogin) private var didLogin: Bool
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize

        let tag: GalleryTag
        let showsImages: Bool
        let myTags: MyTags?
        let galleryHost: GalleryHost
        let voteTagAction: (String, Int) -> Void
        let addToMyTagsAction: (String) -> Void
        let editInMyTagsAction: (Int) -> Void
        let removeFromMyTagsAction: (Int) -> Void
        // Mirrors `TagsSection`: the row passes the namespace it already holds for its header text,
        // so no caller has to recover it from the assembled keyword.
        let navigateSearchAction: (String, TagNamespace?) -> Void
        let navigateTagDetailAction: (TagDetail) -> Void
        let translateAction: (String) -> TagTranslationLookup
        let copyTextAction: (String) -> Void

        private var reversedPrimary: Color { colorScheme == .light ? .white : .black }
        private var backgroundColor: Color { Color(system: .gray5) }
        private var padding: EdgeInsets {
            #if os(macOS) || os(visionOS)
            .init(top: 3, leading: 8, bottom: 3, trailing: 8)
            #else
            .init(top: 5, leading: 14, bottom: 5, trailing: 14)
            #endif
        }

        /// The namespace chip is a whole tag-sized block sitting in front of the cloud of its
        /// children, so as the type size grows it takes an ever larger share of the row and leaves
        /// the cloud a channel too narrow to flow in — every child ends up on a line of its own,
        /// indented under a chip that is wider than they are. Stacked, the chip heads its children
        /// the way a section header heads a section, and the cloud flows across the whole row.
        ///
        /// The arrangement is chosen by an explicit size read, not by `ViewThatFits`: the cloud is a
        /// flow layout whose *ideal* width is every child on one line, so no candidate containing it
        /// can report a fitting width and the fallback would win at every size, the default
        /// included. Below the accessibility sizes the designed row renders verbatim.
        ///
        /// The 8pt gap is deliberately narrower than the 14pt of air inside the chip: the chip and
        /// its children are one group, and the gap has to read as smaller than the space separating
        /// this row from the next one.
        @ContentBuilder var body: some View {
            #if os(macOS) || os(visionOS)
            if usesStackedTagRow {
                VStack(alignment: .leading, spacing: 8) {
                    namespaceText
                    tagCloud
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    NamespaceColumnLayout(
                        minWidth: namespaceColumnWidth,
                        maxWidth: 112
                    ) {
                        namespaceText
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    tagCloud
                }
            }
            #else
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    namespaceChip
                    tagCloud
                }
            } else {
                HStack(alignment: .top) {
                    namespaceChip
                    tagCloud
                }
            }
            #endif
        }

        private var namespaceDisplayName: String {
            tag.namespace.map({ String(localized: $0.value) }) ?? tag.rawNamespace
        }

        #if os(macOS) || os(visionOS)
        private var usesStackedTagRow: Bool {
            dynamicTypeSize.isAccessibilitySize
        }

        private var namespaceColumnWidth: CGFloat {
            #if os(visionOS)
            76
            #else
            72
            #endif
        }

        private var namespaceText: some View {
            Text(namespaceDisplayName)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        #endif

        private var namespaceChip: some View {
            Text(namespaceDisplayName)
                .font(.subheadline.bold())
                .foregroundStyle(reversedPrimary)
                .padding(padding)
                .background(Color(system: .gray))
                .clipShape(.rect(cornerRadius: 5))
        }

        private var chipFont: Font {
            #if os(macOS) || os(visionOS)
            .caption
            #else
            .subheadline
            #endif
        }

        private var tagCloud: some View {
            TagCloudView(data: tag.contents) { content in
                tagContentView(content: content)
            }
        }

        @ContentBuilder
        private func tagContentView(content: GalleryTag.Content) -> some View {
            let translation = translateAction(content.rawNamespace + content.text).translation
            Button {
                navigateSearchAction(content.serachKeyword(tag: tag), tag.namespace)
            } label: {
                TagCloudCell(
                    text: translation?.displayValue ?? content.text,
                    imageURL: translation?.valueImageURL,
                    showsImages: showsImages,
                    font: chipFont, padding: padding, textColor: .primary,
                    backgroundColor: backgroundColor,
                    myTag: content.myTagHighlight(in: myTags)
                )
            }
            .buttonStyle(.plain)
            .interactiveHover(.highlight, in: .rect(cornerRadius: 5))
            #if !os(macOS)
            .contentShape(.contextMenuPreview, .rect(cornerRadius: 5))
            #endif
            .contextMenu {
                tagMenuContent(content: content, translation: translation, forAccessibilityActions: false)
            }
            // SwiftUI surfaces swipe actions, but not context-menu items, as VoiceOver custom
            // actions (16-CONTRAST-AUDIT, `CONTEXTMENU=not-exposed`), and hands them to UIKit in
            // reverse declaration order. One builder drives both surfaces so the Actions rotor
            // matches menu order, uses flattened full names, and omits disabled items.
            .accessibilityActions {
                tagMenuContent(content: content, translation: translation, forAccessibilityActions: true)
            }
        }

        private func copiedTranslation(for translation: TagTranslation?) -> String? {
            guard let translation else { return nil }
            if translation.valueImageURL != nil && translation.valuePlainText == nil {
                return nil
            }
            let raw = (translation.valuePlainText ?? translation.value)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !raw.isEmpty else { return nil }
            let chipText = (showsImages ? translation.displayValue : translation.displayValue.emojisRipped)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return chipText.isEmpty ? nil : chipText
        }

        @ContentBuilder
        private func tagMenuContent(
            content: GalleryTag.Content,
            translation: TagTranslation?,
            forAccessibilityActions: Bool
        ) -> some View {
            let translationText = copiedTranslation(for: translation)
            if forAccessibilityActions {
                tagCopyButtons(
                    content: content, copiedTranslation: translationText,
                    useFullNames: true, omitDisabled: true, isReversed: true
                )
                if didLogin {
                    if let tagSet = myTags?.selectedTagSet {
                        myTagsItem(content: content, tagSet: tagSet, isReversed: true)
                    }
                    tagVoteButtons(content: content, isReversed: true)
                }
                if let detail = translation?.detail {
                    menuButton(.RLocalizable.detail, symbol: .richtextPage) { navigateTagDetailAction(detail) }
                }
            } else {
                let hasLeadingItems = translation?.detail != nil || didLogin
                if let detail = translation?.detail {
                    menuButton(.RLocalizable.detail, symbol: .richtextPage) { navigateTagDetailAction(detail) }
                }
                if didLogin {
                    tagVoteButtons(content: content, isReversed: false)
                    if let tagSet = myTags?.selectedTagSet {
                        Divider()
                        myTagsItem(content: content, tagSet: tagSet, isReversed: false)
                    }
                }
                if hasLeadingItems {
                    Divider()
                    Menu {
                        tagCopyButtons(
                            content: content, copiedTranslation: translationText,
                            useFullNames: false, omitDisabled: false, isReversed: false
                        )
                    } label: {
                        Label(.copyMenu, systemSymbol: .documentOnDocument)
                    }
                } else {
                    tagCopyButtons(
                        content: content, copiedTranslation: translationText,
                        useFullNames: true, omitDisabled: false, isReversed: false
                    )
                }
            }
        }

        @ContentBuilder
        private func tagCopyButtons(
            content: GalleryTag.Content,
            copiedTranslation: String?,
            useFullNames: Bool,
            omitDisabled: Bool,
            isReversed: Bool
        ) -> some View {
            let originalName = content.originalName
            let searchLink = URLUtil
                .tagPage(host: galleryHost, rawNamespace: content.rawNamespace, text: content.text)
                .absoluteString
            let originalLabel: LocalizedStringResource = useFullNames
                ? .accessibilityCopyOriginalName : .copyOriginalName
            let translationLabel: LocalizedStringResource = useFullNames
                ? .accessibilityCopyTranslation : .copyTranslation
            let linkLabel: LocalizedStringResource = useFullNames
                ? .accessibilityCopySearchLink : .copySearchLink
            if isReversed {
                menuButton(linkLabel, symbol: .link) { copyTextAction(searchLink) }
                copyTranslationButton(translationLabel, value: copiedTranslation, omitDisabled: omitDisabled)
                menuButton(originalLabel, symbol: .textformat) { copyTextAction(originalName) }
            } else {
                menuButton(originalLabel, symbol: .textformat) { copyTextAction(originalName) }
                copyTranslationButton(translationLabel, value: copiedTranslation, omitDisabled: omitDisabled)
                menuButton(linkLabel, symbol: .link) { copyTextAction(searchLink) }
            }
        }

        @ContentBuilder
        private func copyTranslationButton(
            _ title: LocalizedStringResource, value: String?, omitDisabled: Bool
        ) -> some View {
            if let value {
                menuButton(title, symbol: .characterBubble) { copyTextAction(value) }
            } else if !omitDisabled {
                menuButton(title, symbol: .characterBubble) {}.disabled(true)
            }
        }

        private func menuButton(
            _ title: LocalizedStringResource,
            role: ButtonRole? = nil,
            symbol: SFSymbol,
            action: @escaping () -> Void
        ) -> some View {
            Button(role: role, action: action) {
                Label(title, systemSymbol: symbol)
            }
        }

        /// The tag's My Tags items, after the shipped items (design approved 2026-11-22): for a tag the tag set last
        /// chosen on My Tags holds, Edit in My Tags, which opens Edit Tag, then Remove from My Tags, which removes it
        /// at once and is last, as on the My Tags page's own menu; otherwise Add to My Tags, which opens Add Tag with
        /// the tag filled in.
        @ContentBuilder
        private func myTagsItem(content: GalleryTag.Content, tagSet: MyTagSet, isReversed: Bool) -> some View {
            let name = content.myTagsName
            if let myTag = tagSet.tags.first(where: { $0.name == name }) {
                if isReversed {
                    menuButton(.RLocalizable.myTagsRemoveFromMyTags, role: .destructive, symbol: .tagSlash) {
                        removeFromMyTagsAction(myTag.id)
                    }
                    menuButton(.myTagsEditInMyTags, symbol: .squareAndPencil) { editInMyTagsAction(myTag.id) }
                } else {
                    menuButton(.myTagsEditInMyTags, symbol: .squareAndPencil) { editInMyTagsAction(myTag.id) }
                    menuButton(.RLocalizable.myTagsRemoveFromMyTags, role: .destructive, symbol: .tagSlash) {
                        removeFromMyTagsAction(myTag.id)
                    }
                }
            } else {
                menuButton(.myTagsAddToMyTags, symbol: .tag) { addToMyTagsAction(name) }
            }
        }

        @ContentBuilder
        private func tagVoteButtons(content: GalleryTag.Content, isReversed: Bool) -> some View {
            if content.isVotedUp || content.isVotedDown {
                // The slashed outline thumb of the vote it undoes, as a comment's Withdraw Vote has.
                menuButton(.withdrawVote, symbol: CommentVoteSlot.withdrawSymbol(isVotedUp: content.isVotedUp)) {
                    voteTagAction(content.voteKeyword(tag: tag), content.isVotedUp ? -1 : 1)
                }
            } else if isReversed {
                menuButton(.voteDown, symbol: .handThumbsdown) { voteTagAction(content.voteKeyword(tag: tag), -1) }
                menuButton(.voteUp, symbol: .handThumbsup) { voteTagAction(content.voteKeyword(tag: tag), 1) }
            } else {
                menuButton(.voteUp, symbol: .handThumbsup) { voteTagAction(content.voteKeyword(tag: tag), 1) }
                menuButton(.voteDown, symbol: .handThumbsdown) { voteTagAction(content.voteKeyword(tag: tag), -1) }
            }
        }
    }
}

// `translateAction` returns the word unchanged: previewing the tag layout does not need a
// populated TagTranslator, and returning no translation keeps the rows on their raw text.
#Preview("Tags") {
    withDependencies {
        $0.cookieClient = .previewLoggedIn
    } operation: {
        TagsSection(
            tags: [
                .init(rawNamespace: "language", contents: [
                    .init(rawNamespace: "language", text: "japanese", isVotedUp: false, isVotedDown: false),
                    .init(rawNamespace: "language", text: "translated", isVotedUp: true, isVotedDown: false)
                ]),
                .init(rawNamespace: "artist", contents: [
                    .init(rawNamespace: "artist", text: "Anonymous", isVotedUp: false, isVotedDown: false)
                ])
            ],
            showsImages: false, myTags: nil, galleryHost: .ehentai,
            voteTagAction: { _, _ in }, addToMyTagsAction: { _ in },
            editInMyTagsAction: { _ in }, removeFromMyTagsAction: { _ in },
            navigateSearchAction: { _, _ in }, navigateTagDetailAction: { _ in },
            translateAction: { .init(text: $0, translation: nil) }, copyTextAction: { _ in }
        )
    }
}

// MARK: CommentsSection
/// The screen's moderation alert as the row or card that asked for it sees it: the alert while `isPresented`, else
/// `nil`, so the alert sits on the control that triggered it (AGENTS.md).
typealias CommentModerationAlertItem = (_ isPresented: Bool) -> CommentModerationAlertBinding

struct CommentsSection: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @SharedReader(.didLogin) private var didLogin: Bool
    @SharedReader(.user) private var user: User
    /// The card whose Report or Block was chosen last: it presents the moderation alert, and after a Block VoiceOver
    /// moves to its collapsed card (C-4, C-8).
    @State private var moderationTargetID: String?
    @AccessibilityFocusState private var focusedCommentID: String?

    let comments: [GalleryComment]
    /// The screen's moderation, as a store: a copy of its state would go stale, as a Show or Hide changes the
    /// moderation state without the Detail screen observing that change.
    let moderationStore: StoreOf<CommentModerationReducer>
    let moderationAlert: CommentModerationAlertItem
    let navigateCommentAction: () -> Void
    /// Votes on the comment with the ID, `1` up or `-1` down; the same vote again withdraws it.
    let voteAction: (_ commentID: String, _ vote: Int) -> Void

    private var backgroundColor: Color { Color(system: .gray5) }
    private var moderation: CommentModerationReducer.State { moderationStore.state }

    private func moderationAction(_ action: CommentModerationReducer.Action) {
        moderationStore.send(action)
    }

    // The strip is not composited as one drawing group: that flattens the cards into one bitmap, which would take the
    // context menus, the collapsed cards' buttons and their hover effects with it (C-8, research §5.6 a).
    var body: some View {
        SubSection(
            title: .comments,
            showAll: !comments.isEmpty, showAllAction: navigateCommentAction
        ) {
            ScrollView(.horizontal) {
                HStack {
                    ForEach(comments.prefix(min(comments.count, 6))) { comment in
                        card(comment)
                            .appAlert(moderationAlert(moderationTargetID == comment.commentID))
                    }
                }
                .scrollTargetLayout()
            }
            // The Home rows' snapping, as for the previews: the nearest card's leading edge settles on the
            // 16pt content margin the first card rests at (an 8pt spacer plus the 8pt stack spacing it had).
            .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.hidden)
            .animation(reduceMotion ? nil : .default, value: moderation.blockedMemberIDs)
            .animation(reduceMotion ? nil : .default, value: moderation.revealedCommentIDs)
            .onChange(of: moderation.blockedMemberIDs) {
                // After a Block, VoiceOver continues on the collapsed card of the comment acted on (C-4).
                if let moderationTargetID,
                   let comment = comments.first(where: { $0.commentID == moderationTargetID }),
                   moderation.isCollapsed(comment)
                {
                    focusedCommentID = moderationTargetID
                }
            }
        }
    }

    /// A blocked author's comment as the collapsed card (C-8), else the comment card with its moderation items.
    @ViewBuilder private func card(_ comment: GalleryComment) -> some View {
        if moderation.isCollapsed(comment) {
            BlockedCommentCard(
                commentID: comment.commentID,
                backgroundColor: backgroundColor,
                showAction: { moderationAction(.show(commentID: comment.commentID)) },
                unblockAction: {
                    if let memberID = comment.authorMemberID {
                        moderationAction(.unblock(memberID: memberID))
                    }
                }
            )
            .accessibilityFocused($focusedCommentID, equals: comment.commentID)
        } else {
            // The vote row leads the menu, and the user's own comment keeps it, disabled, as its whole menu.
            let actions = moderationActions(for: comment)
            GalleryView.CommentCell(comment: comment, backgroundColor: backgroundColor, moderation: actions)
                .accessibilityIdentifier(AccessibilityIdentifiers.commentCard(id: comment.commentID))
                #if !os(macOS)
                // A macOS context menu draws no preview; Phase 26 designs macOS menus.
                .contentShape(.contextMenuPreview, .rect(cornerRadius: CommentCardMetrics.cornerRadius))
                #endif
                .contextMenu {
                    CommentModerationButtons(actions: actions)
                }
        }
    }

    private func moderationActions(for comment: GalleryComment) -> CommentModerationActions {
        let actions = moderation.actions(
            for: comment, on: .card, didLogin: didLogin, displayName: user.displayName
        ) { item in
            switch item {
            case .report:
                moderationTargetID = comment.commentID
                moderationAction(.reportTapped(comment))
            case .block:
                moderationTargetID = comment.commentID
                moderationAction(.blockTapped(comment))
            case .unblock:
                if let memberID = comment.authorMemberID {
                    moderationAction(.unblock(memberID: memberID))
                }
            case .hide:
                moderationAction(.hide(commentID: comment.commentID))
            }
        }
        return actions.voting(on: comment, didLogin: didLogin) { voteAction(comment.commentID, $0.value) }
    }
}

private func previewComment(
    id: String, author: String, score: String, votedUp: Bool, text: String
) -> GalleryComment {
    .init(
        votedUp: votedUp, votedDown: false, votable: true, editable: false,
        score: score, author: author,
        contents: [.init(type: .plainText, text: AttributedString(text))],
        commentID: id, commentDate: .now
    )
}

#Preview("Comments") {
    withDependencies {
        $0.cookieClient = .previewLoggedIn
    } operation: {
        CommentsSection(
            comments: [
                previewComment(
                    id: "0", author: "Nreo", score: "+15", votedUp: false,
                    text: "Thanks for the upload, great quality scans!"
                ),
                previewComment(
                    id: "1", author: "Chihchy", score: "+42", votedUp: true,
                    text: "Agreed. The later pages look excellent."
                )
            ],
            moderationStore: Store(initialState: .init(galleryURL: nil), reducer: CommentModerationReducer.init),
            moderationAlert: { _ in .constant(nil) }, navigateCommentAction: {}, voteAction: { _, _ in }
        )
    }
}

#Preview("Comments (empty)") {
    withDependencies {
        $0.cookieClient = .previewLoggedIn
    } operation: {
        CommentsSection(
            comments: [],
            moderationStore: Store(initialState: .init(galleryURL: nil), reducer: CommentModerationReducer.init),
            moderationAlert: { _ in .constant(nil) }, navigateCommentAction: {}, voteAction: { _, _ in }
        )
    }
}
