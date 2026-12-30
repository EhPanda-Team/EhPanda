#if os(macOS)
import AppModels
import Foundation
import SwiftUI

struct MacGalleryCommandContext {
    let galleryURL: URL?
    let canRead: Bool
    let read: () -> Void
    let canDownload: Bool
    let download: () -> Void
    let isSignedIn: Bool
    let isFavorited: Bool
    let canFavorite: Bool
    let toggleFavorite: () -> Void
    let copyLink: () -> Void
}

struct MacMainWindowContext {
    let canSelectTab: Bool
    let selectTab: (MacSidebarItem) -> Void
    let canReload: Bool
    let reload: () -> Void
    let canFind: Bool
    let triggerFind: () -> Void
    let canSelectAllDownloads: Bool
    let selectAllDownloads: () -> Void
    let hasActiveInWindowReader: Bool
    let activeReaderGID: String?
    let closeInWindowReader: () -> Void
    let activeReaderCanSave: Bool
    let saveActiveReaderPage: () -> Void
    let activeGallery: MacGalleryCommandContext?
}

struct MacReaderWindowContext {
    let gid: String
    let canSavePage: Bool
    let savePage: () -> Void
    let canReloadPage: Bool
    let reloadPage: () -> Void
    let closeReader: () -> Void
    let gallery: MacGalleryCommandContext?
}

extension FocusedValues {
    @Entry var macMainWindowContext: MacMainWindowContext?
    @Entry var macReaderWindowContext: MacReaderWindowContext?
}
#endif
