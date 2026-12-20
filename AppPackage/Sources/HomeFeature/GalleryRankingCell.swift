import AppComponents
public import AppModels
import AppTools
import AutomationIdentifiers
import Sharing
public import SwiftUI

#if DEBUG
import PreviewSupport
#endif

public struct GalleryRankingCell: View {
    @SharedReader(.setting) private var setting: Setting
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let showsRichInformation: Bool
    private let gallery: Gallery
    private let ranking: Int
    private let minimumTextWidth: CGFloat?

    public init(gallery: Gallery, ranking: Int, showsRichInformation: Bool = false, minimumTextWidth: CGFloat? = nil) {
        self.showsRichInformation = showsRichInformation
        self.gallery = gallery
        self.ranking = ranking
        self.minimumTextWidth = minimumTextWidth
    }

    public var body: some View {
        rankAndText
    }

    /// The row sits in a column whose width is a fixed fraction of the screen, and both of the
    /// members it leads with — the cover and the rank number — are intrinsically sized and refuse
    /// to compress. At an accessibility size the text column left beside them is narrower than the
    /// text it has to hold. The plain cell keeps the cover and rank on a line of their own and
    /// hands the title the column's whole width beneath them; the rich cell keeps the cover at the
    /// leading edge and stacks the rank and title, the category, the pages and language and the
    /// rating in one text column beside it. The row's height was never bounded, so it simply grows
    /// to hold what it now shows.
    @ContentBuilder private var rankAndText: some View {
        if !dynamicTypeSize.isAccessibilitySize {
            HStack(alignment: .top) {
                cover
                rankNumber
                textColumn
            }
            .fixedSize(horizontal: false, vertical: true)
        } else if showsRichInformation {
            HStack(alignment: .top) {
                cover
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        rankNumber
                        title
                    }
                    details
                }
                .font(.subheadline)
                .frame(
                    minWidth: minimumTextWidth, idealWidth: minimumTextWidth, maxWidth: .infinity, alignment: .leading
                )
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    cover
                    rankNumber
                }
                title
                    .font(.caption)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var cover: some View {
        GalleryCover(url: gallery.coverURL, style: showsRichInformation ? .homeRanking : .compact, contentMode: .fill)
            // Marketing captures find which covers a screenshot shows by this identifier.
            .accessibilityIdentifier(AccessibilityIdentifiers.homeRankingCover(id: gallery.id))
    }

    private var rankNumber: some View {
        Text(String(ranking))
            .fontWeight(.medium)
            .font(.title2)
            .padding(.horizontal, showsRichInformation ? 4 : 16)
    }

    private var title: some View {
        Text(gallery.displayTitle(prefersJapanese: setting.displayJapaneseTitle))
            .accessibilityIdentifier(AccessibilityIdentifiers.homeRankingTitle(id: gallery.id))
            .bold()
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(gallery.category.value)
                .foregroundStyle(.secondary)
            HomePageLanguage(gallery: gallery, stacksFields: dynamicTypeSize >= .accessibility5)
            HomeGalleryRating(rating: gallery.rating, iconFont: .caption)
        }
    }

    private var textColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            title

            if showsRichInformation {
                Spacer(minLength: 8)
                details
            }
        }
        .frame(
            minWidth: showsRichInformation ? minimumTextWidth : nil,
            idealWidth: showsRichInformation ? minimumTextWidth : nil,
            maxWidth: .infinity,
            maxHeight: showsRichInformation ? .infinity : nil,
            alignment: .leading
        )
        .font(showsRichInformation ? .subheadline : .caption)
    }
}

#if DEBUG
private let previewLongTitle =
    "(C99) [Sample Circle (Sample Artist)] An Exceptionally Long Doujinshi "
    + "Title That Wraps Across Several Lines To Exercise Truncation [English]"

private extension Gallery {
    static func previewFixture(identity: Int, title: String, uploader: String?) -> Gallery {
        .init(
            gid: PreviewIdentifiers[identity].uuidString,
            token: "",
            title: title,
            rating: 3.5,
            tags: [],
            category: .doujinshi,
            uploader: uploader,
            pageCount: 24,
            postedDate: .now,
            coverURL: nil,
            galleryURL: nil
        )
    }
}

#Preview("Top rank", traits: .sizeThatFitsLayout) {
    GalleryRankingCell(gallery: .preview, ranking: 1)
}

#Preview("Long title, high rank", traits: .sizeThatFitsLayout) {
    GalleryRankingCell(
        gallery: .previewFixture(identity: 0, title: previewLongTitle, uploader: "Anonymous"), ranking: 999
    )
}

#Preview("Short title, no uploader", traits: .sizeThatFitsLayout) {
    GalleryRankingCell(gallery: .previewFixture(identity: 1, title: "Doujin", uploader: nil), ranking: 10)
}

// The Toplists column is 70% of a compact screen's width, so the stacked arrangement is previewed
// against the width it actually gets (0.7 of a 390-point screen).
#Preview("Long title, accessibility size", traits: .sizeThatFitsLayout) {
    GalleryRankingCell(
        gallery: .previewFixture(identity: 2, title: previewLongTitle, uploader: "AnonymousUploader"), ranking: 12
    )
    .frame(width: 273)
    .environment(\.dynamicTypeSize, .accessibility5)
}
#endif
