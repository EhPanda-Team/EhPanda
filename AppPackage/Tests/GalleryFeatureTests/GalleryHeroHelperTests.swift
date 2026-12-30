import AppModels
import Foundation
@testable import GalleryFeature
import SFSafeSymbols
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryHeroHelperTests {
    private static let sampleGallery = Gallery(
        gid: "100",
        token: "tok",
        title: "Fallback English Title",
        jpnTitle: "  フォールバック日本語  ",
        rating: 4.5,
        tags: [],
        category: .doujinshi,
        uploader: "Uploader",
        pageCount: 10,
        postedDate: Date(timeIntervalSince1970: 0),
        coverURL: nil,
        galleryURL: nil
    )

    private static let populatedDetail = GalleryDetail(
        gid: "100",
        title: "Detail English Title",
        jpnTitle: "詳細日本語タイトル",
        isFavorited: false,
        visibility: .yes,
        rating: 4.5,
        userRating: 0,
        ratingCount: 10,
        category: .doujinshi,
        language: .japanese,
        uploader: "Uploader",
        postedDate: Date(timeIntervalSince1970: 0),
        archiveURL: nil,
        favoritedCount: 10,
        pageCount: 10,
        sizeCount: 12.0,
        sizeType: "MiB",
        torrentCount: 0
    )

    // MARK: Title Resolution

    @Test
    func resolvesTitlesFromDetailAndFallsBackToGalleryWhenDetailTitleIsEmpty() {
        #expect(
            GalleryHeroHelper.originalTitle(gallery: Self.sampleGallery, galleryDetail: Self.populatedDetail)
                == "Detail English Title"
        )
        #expect(
            GalleryHeroHelper.japaneseTitle(gallery: Self.sampleGallery, galleryDetail: Self.populatedDetail)
                == "詳細日本語タイトル"
        )
        #expect(
            GalleryHeroHelper.displayTitle(
                gallery: Self.sampleGallery,
                galleryDetail: Self.populatedDetail,
                displayJapaneseTitle: false
            ) == "Detail English Title"
        )
        #expect(
            GalleryHeroHelper.displayTitle(
                gallery: Self.sampleGallery,
                galleryDetail: Self.populatedDetail,
                displayJapaneseTitle: true
            ) == "詳細日本語タイトル"
        )

        var emptyTitleDetail = Self.populatedDetail
        emptyTitleDetail.title = ""
        emptyTitleDetail.jpnTitle = "   "
        #expect(
            GalleryHeroHelper.originalTitle(gallery: Self.sampleGallery, galleryDetail: emptyTitleDetail)
                == "Fallback English Title"
        )
        #expect(
            GalleryHeroHelper.japaneseTitle(gallery: Self.sampleGallery, galleryDetail: emptyTitleDetail)
                == "フォールバック日本語"
        )
    }

    @Test
    func japaneseTitleReturnsNilWhenWhitespaceOrMissing() {
        var galleryWithoutJapanese = Self.sampleGallery
        galleryWithoutJapanese.jpnTitle = nil
        var detailBlankJapanese = Self.populatedDetail
        detailBlankJapanese.jpnTitle = " \n\t "

        #expect(
            GalleryHeroHelper.japaneseTitle(
                gallery: galleryWithoutJapanese, galleryDetail: detailBlankJapanese
            ) == nil
        )
    }

    // MARK: Download Badge Presentation

    private func makeBadge(_ status: DownloadDisplayStatus, completed: Int) -> DownloadBadge {
        DownloadBadge(status: status, progress: DownloadProgress(completedPageCount: completed, pageCount: 10))
    }

    @Test
    func downloadButtonTintSymbolAndRingReflectBadgeState() {
        #expect(GalleryHeroHelper.downloadButtonTint(badge: nil) == .accentColor)
        #expect(GalleryHeroHelper.downloadIconSymbol(badge: nil, needsRepair: false) == .icloudAndArrowDown)
        #expect(GalleryHeroHelper.downloadRing(badge: nil) == nil)

        let queued = makeBadge(.queued, completed: 2)
        let queuedRing = GalleryHeroHelper.downloadRing(badge: queued)
        #expect(queuedRing?.isWaiting == true)
        #expect(queuedRing?.fraction == 0.2)

        let active = makeBadge(.active, completed: 5)
        let activeRing = GalleryHeroHelper.downloadRing(badge: active)
        #expect(activeRing?.isWaiting == false)
        #expect(activeRing?.fraction == 0.5)

        let paused = makeBadge(.inactive, completed: 4)
        #expect(GalleryHeroHelper.downloadRing(badge: paused)?.fraction == 0.4)

        let completed = makeBadge(.completed, completed: 10)
        #expect(GalleryHeroHelper.downloadButtonTint(badge: completed) == .red)
        #expect(GalleryHeroHelper.downloadIconSymbol(badge: completed, needsRepair: false) == .trash)
        #expect(GalleryHeroHelper.downloadRing(badge: completed) == nil)

        let update = makeBadge(.updateAvailable, completed: 10)
        #expect(GalleryHeroHelper.downloadButtonTint(badge: update) == .orange)
        #expect(
            GalleryHeroHelper.downloadIconSymbol(badge: update, needsRepair: false)
                == .arrowTrianglehead2ClockwiseRotate90
        )

        let partialError = makeBadge(.error, completed: 3)
        #expect(GalleryHeroHelper.isPartialDownloadError(partialError))
        #expect(GalleryHeroHelper.downloadButtonTint(badge: partialError) == .orange)

        let emptyError = makeBadge(.error, completed: 0)
        #expect(!GalleryHeroHelper.isPartialDownloadError(emptyError))
        #expect(GalleryHeroHelper.downloadButtonTint(badge: emptyError) == .red)
        #expect(GalleryHeroHelper.downloadIconSymbol(badge: emptyError, needsRepair: false) == .exclamationmarkCircle)
        #expect(GalleryHeroHelper.downloadIconSymbol(badge: emptyError, needsRepair: true) == .wrenchAndScrewdriver)
    }

    @Test
    func downloadButtonAccessibilityLabelCoversAllStates() {
        let loginLabel = GalleryHeroHelper.downloadButtonAccessibilityLabel(
            canDownload: false, isPreparingDownload: false, badge: nil, needsRepair: false
        )
        let preparingLabel = GalleryHeroHelper.downloadButtonAccessibilityLabel(
            canDownload: true, isPreparingDownload: true, badge: nil, needsRepair: false
        )
        let readyLabel = GalleryHeroHelper.downloadButtonAccessibilityLabel(
            canDownload: true, isPreparingDownload: false, badge: nil, needsRepair: false
        )
        let partialError = makeBadge(.error, completed: 3)
        let partialLabel = GalleryHeroHelper.downloadButtonAccessibilityLabel(
            canDownload: true, isPreparingDownload: false, badge: partialError, needsRepair: false
        )
        let fullError = makeBadge(.error, completed: 0)
        let repairLabel = GalleryHeroHelper.downloadButtonAccessibilityLabel(
            canDownload: true, isPreparingDownload: false, badge: fullError, needsRepair: true
        )
        let retryLabel = GalleryHeroHelper.downloadButtonAccessibilityLabel(
            canDownload: true, isPreparingDownload: false, badge: fullError, needsRepair: false
        )

        let labels = [loginLabel, preparingLabel, readyLabel, partialLabel, repairLabel, retryLabel]
        #expect(labels.allSatisfy({ !$0.isEmpty }))
        #expect(Set(labels).count == labels.count)
    }

    // MARK: Favorite Category Selection

    @Test
    func favoriteCategorySelectionResolvesAddChangeAndRemove() {
        #expect(
            GalleryHeroHelper.favoriteCategorySelection(slot: 2, isFavorited: false, currentSlot: nil)
                == .add(2)
        )
        #expect(
            GalleryHeroHelper.favoriteCategorySelection(slot: 2, isFavorited: false, currentSlot: 2)
                == .add(2)
        )
        #expect(
            GalleryHeroHelper.favoriteCategorySelection(slot: 2, isFavorited: true, currentSlot: 2)
                == .remove
        )
        #expect(
            GalleryHeroHelper.favoriteCategorySelection(slot: 5, isFavorited: true, currentSlot: 2)
                == .changeCategory(5)
        )
        #expect(
            GalleryHeroHelper.favoriteCategorySelection(slot: 5, isFavorited: true, currentSlot: nil)
                == .changeCategory(5)
        )
    }

    // MARK: macOS Page Previews Cap

    @MainActor
    @Test
    func macPreviewsSectionCapsDisplayedPagesAtTenAndShowsViewAllAboveTen() throws {
        var previewURLs = [Int: URL]()
        for page in 1...18 {
            previewURLs[page] = try #require(URL(string: "https://example.com/p/\(page).jpg"))
        }

        let displayed = PreviewsSection.macDisplayedPreviews(from: previewURLs)
        #expect(displayed.count == 10)
        #expect(displayed.map(\.page) == Array(1...10))

        let fivePages = Dictionary(uniqueKeysWithValues: previewURLs.filter({ $0.key <= 5 }))
        #expect(PreviewsSection.macDisplayedPreviews(from: fivePages).map(\.page) == Array(1...5))

        #expect(!PreviewsSection.showsMacViewAll(pageCount: 10, previewCount: 10))
        #expect(PreviewsSection.showsMacViewAll(pageCount: 11, previewCount: 10))
        #expect(PreviewsSection.showsMacViewAll(pageCount: 10, previewCount: 12))
    }
}
