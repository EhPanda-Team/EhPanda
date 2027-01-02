import AppComponents
import AppModels
import AppTools
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

/// Shared pure calculations and menus used by both the iOS/iPadOS `HeaderSection` and the
/// macOS `MacGalleryHeroHeader`.
enum GalleryHeroHelper {
    static func displayTitle(
        gallery: Gallery,
        galleryDetail: GalleryDetail,
        displayJapaneseTitle: Bool
    ) -> String {
        var titledGallery = gallery
        if !galleryDetail.title.isEmpty {
            titledGallery.title = galleryDetail.title
            titledGallery.jpnTitle = galleryDetail.jpnTitle
        }
        return titledGallery.displayTitle(prefersJapanese: displayJapaneseTitle)
    }

    static func originalTitle(gallery: Gallery, galleryDetail: GalleryDetail) -> String {
        galleryDetail.title.isEmpty ? gallery.title : galleryDetail.title
    }

    static func japaneseTitle(gallery: Gallery, galleryDetail: GalleryDetail) -> String? {
        let raw = galleryDetail.title.isEmpty ? gallery.jpnTitle : galleryDetail.jpnTitle
        let candidate = raw?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let candidate, !candidate.isEmpty else { return nil }
        return candidate
    }

    static func isPartialDownloadError(_ badge: DownloadBadge?) -> Bool {
        guard let badge, badge.status == .error else { return false }
        return badge.progress.completedPageCount > 0
            && badge.progress.completedPageCount < badge.progress.pageCount
    }

    static func downloadButtonTint(badge: DownloadBadge?) -> Color {
        switch badge?.status {
        case .updateAvailable: return .orange
        case .completed: return .red
        case .error: return isPartialDownloadError(badge) ? .orange : .red
        default: return .accentColor
        }
    }

    static func downloadIconSymbol(badge: DownloadBadge?, needsRepair: Bool) -> SFSymbol {
        switch badge?.status {
        case .completed: return .trash
        case .updateAvailable: return .arrowTrianglehead2ClockwiseRotate90
        case .error:
            return needsRepair ? .wrenchAndScrewdriver : .exclamationmarkCircle
        default: return .icloudAndArrowDown
        }
    }

    static func downloadRing(badge: DownloadBadge?) -> (fraction: Double, isWaiting: Bool)? {
        guard let badge, [.queued, .active, .inactive].contains(badge.status) else {
            return nil
        }
        return (fraction: badge.progress.fraction, isWaiting: badge.status == .queued)
    }

    enum FavoriteCategorySelection: Equatable, Sendable {
        case add(Int)
        case changeCategory(Int)
        case remove
    }

    static func favoriteCategorySelection(
        slot: Int,
        isFavorited: Bool,
        currentSlot: Int?
    ) -> FavoriteCategorySelection {
        guard isFavorited else { return .add(slot) }
        return slot == currentSlot ? .remove : .changeCategory(slot)
    }

    static func downloadButtonAccessibilityLabel(
        canDownload: Bool,
        isPreparingDownload: Bool,
        badge: DownloadBadge?,
        needsRepair: Bool
    ) -> String {
        guard canDownload else { return String(localized: .accessibilityLogin) }
        guard !(isPreparingDownload && badge == nil) else {
            return String(localized: .accessibilityPreparing)
        }
        guard let badge else {
            return String(localized: .accessibilityDownload)
        }
        let progress = badge.progress
        switch badge.status {
        case .queued:
            let queued = progress.completedPageCount == 0
                ? String(localized: .accessibilityQueued)
                : String(localized: .accessibilityQueuedProgress(
                    completed: progress.completedPageCount, total: progress.displayPageCount
                ))
            return [queued, String(localized: .accessibilityPauseAction)].joined(separator: ". ")
        case .active:
            let downloading = String(localized: .accessibilityDownloading(
                completed: progress.completedPageCount, total: progress.displayPageCount
            ))
            return [downloading, String(localized: .accessibilityPauseAction)].joined(separator: ". ")
        case .inactive:
            return String(localized: .accessibilityPaused(
                completed: progress.completedPageCount, total: progress.displayPageCount
            ))
        case .completed:
            return String(localized: .accessibilityDownloaded)
        case .updateAvailable:
            return String(localized: .accessibilityUpdate)
        case .error:
            if isPartialDownloadError(badge) {
                return String(localized: .accessibilityPartial(
                    available: progress.completedPageCount, total: progress.displayPageCount
                ))
            }
            return needsRepair
                ? String(localized: .accessibilityRepair)
                : String(localized: .accessibilityRetry)
        }
    }
}

struct GalleryTitleCopyMenu: View {
    let originalTitle: String
    let japaneseTitle: String?
    let forAccessibilityActions: Bool
    let copyTextAction: (String) -> Void

    var body: some View {
        if forAccessibilityActions {
            if let japaneseTitle {
                Button {
                    copyTextAction(japaneseTitle)
                } label: {
                    Label(.copyJapaneseTitle, systemSymbol: .documentOnDocument)
                }
            }
            Button {
                copyTextAction(originalTitle)
            } label: {
                Label(.copyOriginalTitle, systemSymbol: .documentOnDocument)
            }
        } else {
            Button {
                copyTextAction(originalTitle)
            } label: {
                Label(.copyOriginalTitle, systemSymbol: .documentOnDocument)
            }
            Button {
                if let japaneseTitle {
                    copyTextAction(japaneseTitle)
                }
            } label: {
                Label(.copyJapaneseTitle, systemSymbol: .documentOnDocument)
            }
            .disabled(japaneseTitle == nil)
        }
    }
}

struct OptionalAccessibilityValueModifier: ViewModifier {
    let value: String?

    @ContentBuilder func body(content: Content) -> some View {
        if let value {
            content.accessibilityValue(value)
        } else {
            content
        }
    }
}
