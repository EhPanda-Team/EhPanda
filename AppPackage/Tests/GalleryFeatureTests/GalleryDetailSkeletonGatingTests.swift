import AppModels
import Foundation
@testable import GalleryFeature
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryDetailSkeletonGatingTests {
    @Test
    func resolvesWarmEntryColdEntryAndRefreshModes() {
        let warmGallery = makeGallery(title: "Known Title")
        let coldGallery = makeGallery(title: "")

        #expect(
            GalleryDetailLoadingMode.resolve(
                gallery: warmGallery,
                galleryDetail: nil,
                loadingState: .loading
            ) == .warmBodyOnly
        )
        #expect(
            GalleryDetailLoadingMode.resolve(
                gallery: coldGallery,
                galleryDetail: nil,
                loadingState: .loading
            ) == .coldFullPage
        )
        #expect(
            GalleryDetailLoadingMode.resolve(
                gallery: warmGallery,
                galleryDetail: .preview,
                loadingState: .loading
            ) == .none
        )
        #expect(
            GalleryDetailLoadingMode.resolve(
                gallery: coldGallery,
                galleryDetail: .preview,
                loadingState: .loading
            ) == .none
        )
        #expect(
            GalleryDetailLoadingMode.resolve(
                gallery: warmGallery,
                galleryDetail: nil,
                loadingState: .idle
            ) == .none
        )
        #expect(
            GalleryDetailLoadingMode.resolve(
                gallery: coldGallery,
                galleryDetail: nil,
                loadingState: .failed(.unknown)
            ) == .none
        )
    }

    @Test
    func previewsColumnCountFollowsInspectorVisibility() {
        #expect(PreviewsSection.macColumnCount(isInspectorPresented: true) == 5)
        #expect(PreviewsSection.macColumnCount(isInspectorPresented: false) == 6)
    }

    @Test
    func warmEntryDisplayTitlePreservesKnownGalleryTitle() {
        var warmGallery = makeGallery(title: "Known English Title")
        warmGallery.jpnTitle = "既知のタイトル"

        #expect(
            GalleryHeroHelper.displayTitle(
                gallery: warmGallery,
                galleryDetail: .empty,
                displayJapaneseTitle: false
            ) == "Known English Title"
        )
        #expect(
            GalleryHeroHelper.displayTitle(
                gallery: warmGallery,
                galleryDetail: .empty,
                displayJapaneseTitle: true
            ) == "既知のタイトル"
        )
        #expect(
            GalleryHeroHelper.displayTitle(
                gallery: warmGallery,
                galleryDetail: .preview,
                displayJapaneseTitle: false
            ) == "Preview"
        )
    }

    @Test
    func secondarySurfacesShowSkeletonsOnlyDuringInitialEmptyLoad() {
        #expect(CommentsView.showsSkeleton(commentsIsEmpty: true, isLoading: true))
        #expect(!CommentsView.showsSkeleton(commentsIsEmpty: false, isLoading: true))
        #expect(!CommentsView.showsSkeleton(commentsIsEmpty: true, isLoading: false))

        #expect(
            ArchivesView.showsSkeleton(
                hathArchivesIsEmpty: true,
                loadingState: .loading,
                hasArchiveURL: true,
                isDetailLoading: false
            )
        )
        #expect(
            ArchivesView.showsSkeleton(
                hathArchivesIsEmpty: true,
                loadingState: .idle,
                hasArchiveURL: false,
                isDetailLoading: true
            )
        )
        #expect(
            !ArchivesView.showsSkeleton(
                hathArchivesIsEmpty: false,
                loadingState: .loading,
                hasArchiveURL: true,
                isDetailLoading: false
            )
        )
        #expect(
            !ArchivesView.showsSkeleton(
                hathArchivesIsEmpty: true,
                loadingState: .failed(.unknown),
                hasArchiveURL: true,
                isDetailLoading: false
            )
        )

        #expect(TorrentsView.showsSkeleton(torrentsIsEmpty: true, loadingState: .loading, isDetailLoading: false))
        #expect(TorrentsView.showsSkeleton(torrentsIsEmpty: true, loadingState: .idle, isDetailLoading: true))
        #expect(!TorrentsView.showsSkeleton(torrentsIsEmpty: false, loadingState: .loading, isDetailLoading: true))
        #expect(
            !TorrentsView.showsSkeleton(
                torrentsIsEmpty: true,
                loadingState: .failed(.unknown),
                isDetailLoading: false
            )
        )

        #expect(FolderManagerView.showsSkeleton(foldersIsEmpty: true, loadingState: .loading))
        #expect(!FolderManagerView.showsSkeleton(foldersIsEmpty: false, loadingState: .loading))
        #expect(!FolderManagerView.showsSkeleton(foldersIsEmpty: true, loadingState: .idle))
        #expect(!FolderManagerView.showsSkeleton(foldersIsEmpty: true, loadingState: .failed(.unknown)))
    }
}

private extension GalleryDetailSkeletonGatingTests {
    func makeGallery(title: String) -> Gallery {
        Gallery(
            gid: "42",
            token: "tok42",
            title: title,
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            uploader: "Nreo",
            pageCount: 24,
            postedDate: .distantPast,
            coverURL: nil,
            galleryURL: URL(string: "https://e-hentai.org/g/42/tok42/")
        )
    }
}
