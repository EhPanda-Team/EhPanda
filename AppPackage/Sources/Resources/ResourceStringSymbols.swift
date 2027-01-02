// Xcode generates one `internal` symbol per key for this module's two string catalogs
// (`Localizable.xcstrings`, `Constant.xcstrings`) under `STRING_CATALOG_GENERATE_SYMBOLS`, naming
// each after its key. This file is the module's public surface over those symbols, and it exists
// for exactly two reasons:
//
// 1. Access level. The generated members are `internal` and Swift offers no way to re-export them,
//    while every consumer reaches these strings from another module as `.RLocalizable.…` /
//    `.RConstant.…`.
// 2. Labels. A key whose value is a bare `%lld` generates a POSITIONAL signature
//    (`days(_ arg1: Int)`); this project's convention is a semantic label, so `days(count:)` and
//    its siblings are written out here and forward positionally.
//
// Every body forwards and hand-types nothing, so a key renamed, mistyped or deleted in a catalog is
// a compile error at its forwarder rather than a raw key name rendered on screen. That is why no
// runtime "does this key resolve" test exists for these keys: the compiler is the check. The
// dependency on generated symbols is not particular to this file either, since the project builds
// only through Xcode and every module-local catalog already resolves the same way.

public import Foundation

@available(macOS 13, iOS 16, tvOS 16, watchOS 9, *)
public nonisolated extension LocalizedStringResource {
    enum RLocalizable {
        public static var read: LocalizedStringResource { .read }

        public static var cancel: LocalizedStringResource { .cancel }

        public static var edit: LocalizedStringResource { .edit }

        public static var myTagsStateWatched: LocalizedStringResource { .myTagsStateWatched }

        public static var myTagsStateHidden: LocalizedStringResource { .myTagsStateHidden }

        public static var myTagsAddTag: LocalizedStringResource { .myTagsAddTag }

        public static var myTagsRemoveFromMyTags: LocalizedStringResource { .myTagsRemoveFromMyTags }

        public static var myTagsRemoved: LocalizedStringResource { .myTagsRemoved }

        public static var myTagsSaveFailed: LocalizedStringResource { .myTagsSaveFailed }

        public static var myTagsRemoveFailed: LocalizedStringResource { .myTagsRemoveFailed }

        public static var myTagsSelect: LocalizedStringResource { .myTagsSelect }

        public static var myTagsDeselectAll: LocalizedStringResource { .myTagsDeselectAll }

        public static var myTagsMove: LocalizedStringResource { .myTagsMove }

        public static var myTagsRemove: LocalizedStringResource { .myTagsRemove }

        public static func selectionCount(count: Int) -> LocalizedStringResource { .selectionCount(count: count) }

        public static var selectionSelectItems: LocalizedStringResource { .selectionSelectItems }

        public static var accessibilityDoneSelecting: LocalizedStringResource { .accessibilityDoneSelecting }

        public static var accessibilitySwitchToGrid: LocalizedStringResource { .accessibilitySwitchToGrid }

        public static var accessibilitySwitchToList: LocalizedStringResource { .accessibilitySwitchToList }

        public static var openInBrowser: LocalizedStringResource { .openInBrowser }

        public static var actions: LocalizedStringResource { .actions }

        public static var addToFavorites: LocalizedStringResource { .addToFavorites }

        public static var changeCategory: LocalizedStringResource { .changeCategory }

        public static var chooseFavoriteCategory: LocalizedStringResource { .chooseFavoriteCategory }

        public static var favoritesAddFailed: LocalizedStringResource { .favoritesAddFailed }

        public static var favoritesChangeCategoryFailed: LocalizedStringResource { .favoritesChangeCategoryFailed }

        public static var favoritesRemoveFailed: LocalizedStringResource { .favoritesRemoveFailed }

        public static func favoritesRemoveConfirmationTitle(count: Int) -> LocalizedStringResource {
            .favoritesRemoveConfirmationTitle(count: count)
        }

        public static func favoritesRemoveConfirmationMessage(count: Int) -> LocalizedStringResource {
            .favoritesRemoveConfirmationMessage(count: count)
        }

        public static func favoritesRemoveConfirmationAction(count: Int) -> LocalizedStringResource {
            .favoritesRemoveConfirmationAction(count: count)
        }

        public static var favoritesRemoveBatchFailed: LocalizedStringResource { .favoritesRemoveBatchFailed }

        public static var favoritesAddBatchFailed: LocalizedStringResource { .favoritesAddBatchFailed }

        public static var removeFromFavorites: LocalizedStringResource { .removeFromFavorites }

        public static var ageRangeRestrictedTitle: LocalizedStringResource { .ageRangeRestrictedTitle }

        public static var ageRangeRestrictedBody: LocalizedStringResource { .ageRangeRestrictedBody }

        public static var ageRangeRestrictedFootnoteIOS: LocalizedStringResource { .ageRangeRestrictedFootnoteIos }

        public static var ageRangeRestrictedFootnoteMacOS: LocalizedStringResource {
            .ageRangeRestrictedFootnoteMacos
        }

        public static var ageRangeRestrictedFootnoteVisionOS: LocalizedStringResource {
            .ageRangeRestrictedFootnoteVisionos
        }

        public static var ageWallTitle: LocalizedStringResource { .ageWallTitle }

        public static var ageWallBody: LocalizedStringResource { .ageWallBody }

        public static var ageWallDeclaration: LocalizedStringResource { .ageWallDeclaration }

        public static var ageWallContinue: LocalizedStringResource { .ageWallContinue }

        public static var ageWallContinueHint: LocalizedStringResource { .ageWallContinueHint }

        public static var ageWallFootnote: LocalizedStringResource { .ageWallFootnote }

        public static var blockedUsers: LocalizedStringResource { .blockedUsers }

        public static var blockedUsersFooter: LocalizedStringResource { .blockedUsersFooter }

        public static var blockedUsersEmpty: LocalizedStringResource { .blockedUsersEmpty }

        public static var blockedUsersUnblock: LocalizedStringResource { .blockedUsersUnblock }

        public static var clear: LocalizedStringResource { .clear }

        public static var consentTitle: LocalizedStringResource { .consentTitle }

        public static var consentBody: LocalizedStringResource { .consentBody }

        public static var consentCrashReports: LocalizedStringResource { .consentCrashReports }

        public static var consentFooter: LocalizedStringResource { .consentFooter }

        public static var consentLevelMinimal: LocalizedStringResource { .consentLevelMinimal }

        public static var consentLevelMinimalDescription: LocalizedStringResource { .consentLevelMinimalDescription }

        public static var consentLevelBasic: LocalizedStringResource { .consentLevelBasic }

        public static var consentLevelBasicDescription: LocalizedStringResource { .consentLevelBasicDescription }

        public static var consentLevelRecommended: LocalizedStringResource { .consentLevelRecommended }

        public static var consentLevelFull: LocalizedStringResource { .consentLevelFull }

        public static var consentLevelFullDescription: LocalizedStringResource { .consentLevelFullDescription }

        public static var consentPrivacyLink: LocalizedStringResource { .consentPrivacyLink }

        /// The continued-download card's subtitle: three counts, no wording of its own.
        ///
        /// The catalog owns every separator and plural form, and the key accepts nothing but
        /// integers, so no content-identifying text has a path onto the card.
        ///
        /// Unlike the plural keys below, this symbol is labelled rather than positional because its
        /// catalog value is built from three *named* substitutions (`%#@completed@`, `%#@total@`,
        /// `%#@galleries@`): the generator derives the labels from those names, and this forwarder
        /// passes them straight through.
        public static func continuedSessionSubtitle(
            completed: Int,
            total: Int,
            galleries: Int
        ) -> LocalizedStringResource {
            .continuedSessionSubtitle(completed: completed, total: total, galleries: galleries)
        }

        public static var continuedSessionTitle: LocalizedStringResource { .continuedSessionTitle }

        public static var createDefaultFolder: LocalizedStringResource { .createDefaultFolder }

        public static var dateSeek: LocalizedStringResource { .dateSeek }

        public static func days(count: Int) -> LocalizedStringResource { .days(count) }

        public static var delete: LocalizedStringResource { .delete }

        public static var deleteDownload: LocalizedStringResource { .deleteDownload }

        public static var deleteDownloadedGallery: LocalizedStringResource { .deleteDownloadedGallery }

        public static var detail: LocalizedStringResource { .detail }

        public static var downloadStoreDownloadBusy: LocalizedStringResource { .downloadStoreDownloadBusy }

        public static var downloadStoreDownloadFolderMissing: LocalizedStringResource {
            .downloadStoreDownloadFolderMissing
        }

        public static var downloadStoreFolderAlreadyExists: LocalizedStringResource {
            .downloadStoreFolderAlreadyExists
        }

        public static var downloadStoreFolderBusyDownloading: LocalizedStringResource {
            .downloadStoreFolderBusyDownloading
        }

        public static var downloadStoreInvalidFolderName: LocalizedStringResource { .downloadStoreInvalidFolderName }

        public static var downloadStoreInvalidPageSelection: LocalizedStringResource {
            .downloadStoreInvalidPageSelection
        }

        public static var downloadStoreManifestCorrupted: LocalizedStringResource { .downloadStoreManifestCorrupted }

        public static var downloadStoreManifestMissing: LocalizedStringResource { .downloadStoreManifestMissing }

        public static func downloadStorePageImageCorrupted(page: Int) -> LocalizedStringResource {
            .downloadStorePageImageCorrupted(page)
        }

        public static func downloadStorePageMissing(page: Int) -> LocalizedStringResource {
            .downloadStorePageMissing(page)
        }

        public static var downloadStorePageSelectionOutdated: LocalizedStringResource {
            .downloadStorePageSelectionOutdated
        }

        public static var downloads: LocalizedStringResource { .downloads }

        public static var favorites: LocalizedStringResource { .favorites }

        public static var filters: LocalizedStringResource { .filters }

        public static var home: LocalizedStringResource { .home }

        public static func hours(count: Int) -> LocalizedStringResource { .hours(count) }

        public static var jumpPage: LocalizedStringResource { .jumpPage }

        public static var language: LocalizedStringResource { .language }

        public static var library: LocalizedStringResource { .library }

        public static var librarySelectionPrompt: LocalizedStringResource { .librarySelectionPrompt }

        public static var login: LocalizedStringResource { .login }

        public static var manageFolders: LocalizedStringResource { .manageFolders }

        public static var menuOpenGalleryFromClipboard: LocalizedStringResource { .menuOpenGalleryFromClipboard }

        public static var menuSavePage: LocalizedStringResource { .menuSavePage }

        public static var menuSelectAll: LocalizedStringResource { .menuSelectAll }

        public static var menuCloseReader: LocalizedStringResource { .menuCloseReader }

        public static var menuCloseWindow: LocalizedStringResource { .menuCloseWindow }

        public static var menuFind: LocalizedStringResource { .menuFind }

        public static var menuCopyLink: LocalizedStringResource { .menuCopyLink }

        public static var menuManageFolders: LocalizedStringResource { .menuManageFolders }

        public static var menuGallery: LocalizedStringResource { .menuGallery }

        public static var menuDownload: LocalizedStringResource { .menuDownload }

        public static var menuCheckForUpdates: LocalizedStringResource { .menuCheckForUpdates }

        public static func minutes(count: Int) -> LocalizedStringResource { .minutes(count) }

        public static func pages(count: Int) -> LocalizedStringResource { .pages(count) }

        public static var quickSearch: LocalizedStringResource { .quickSearch }

        public static var saveSearch: LocalizedStringResource { .saveSearch }

        public static var layout: LocalizedStringResource { .layout }

        public static var list: LocalizedStringResource { .list }

        public static var grid: LocalizedStringResource { .grid }

        public static var retry: LocalizedStringResource { .retry }

        public static var reload: LocalizedStringResource { .reload }

        public static var galleryListFilteredEmptyTitle: LocalizedStringResource { .galleryListFilteredEmptyTitle }

        public static var galleryListFilteredEmptyMoreAvailable: LocalizedStringResource {
            .galleryListFilteredEmptyMoreAvailable
        }

        public static var galleryListFilteredEmptyEndOfList: LocalizedStringResource {
            .galleryListFilteredEmptyEndOfList
        }

        public static var galleryListLoadMore: LocalizedStringResource { .galleryListLoadMore }

        public static var galleryListSkipCapFooterNote: LocalizedStringResource { .galleryListSkipCapFooterNote }

        public static var search: LocalizedStringResource { .search }

        public static func seconds(count: Int) -> LocalizedStringResource { .seconds(count) }

        public static var setting: LocalizedStringResource { .setting }

        public static var share: LocalizedStringResource { .share }

        public static func stars(count: Int) -> LocalizedStringResource { .stars(count) }

        public static var update: LocalizedStringResource { .update }

        public static var updatesUnavailableTitle: LocalizedStringResource { .updatesUnavailableTitle }

        public static var updatesUnavailableMessage: LocalizedStringResource { .updatesUnavailableMessage }

        public static var updatesCheckFailedTitle: LocalizedStringResource { .updatesCheckFailedTitle }

        public static var updatesCheckFailedMessage: LocalizedStringResource { .updatesCheckFailedMessage }

        public static var updatesUpToDateTitle: LocalizedStringResource { .updatesUpToDateTitle }

        public static func updatesUpToDateMessage(version: String) -> LocalizedStringResource {
            .updatesUpToDateMessage(version)
        }
    }

    enum RConstant {
        public static var contactPrivacyPolicy: LocalizedStringResource { Constant.contactPrivacyPolicy }

        public static var responseGalleryUnavailable: LocalizedStringResource { Constant.responseGalleryUnavailable }
    }
}
