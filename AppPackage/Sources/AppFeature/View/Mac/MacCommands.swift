#if os(macOS)
import AppModels
import ComposableArchitecture
import Resources
import SearchFeature
public import SwiftUI

public struct MacCommands: Commands {
    @FocusedValue(\.macMainWindowContext) private var mainContext
    @FocusedValue(\.macReaderWindowContext) private var readerContext
    @Environment(\.openURL) private var openURL

    private let launch: AppLaunch

    public init(launch: AppLaunch) {
        self.launch = launch
    }

    private var canOpenFromClipboard: Bool {
        launch.store.isUnlocked && launch.store.firstLaunch.step == .complete
    }

    private var canSavePage: Bool {
        if let readerContext {
            return readerContext.canSavePage
        }
        if let mainContext, mainContext.hasActiveInWindowReader {
            return mainContext.activeReaderCanSave
        }
        return false
    }

    private var canReload: Bool {
        if let readerContext {
            return readerContext.canReloadPage
        }
        return mainContext?.canReload == true
    }

    private var canSelectTab: Bool {
        readerContext == nil && canOpenFromClipboard && mainContext?.canSelectTab == true
    }

    private var activeGallery: MacGalleryCommandContext? {
        readerContext?.gallery ?? mainContext?.activeGallery
    }

    public var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button(.RLocalizable.menuCheckForUpdates) {
                launch.checkForUpdates()
            }
            .disabled(!launch.canCheckForUpdates)
        }

        CommandGroup(after: .newItem) {
            Button(.RLocalizable.menuOpenGalleryFromClipboard) {
                launch.store.send(.macCommandOpenGalleryFromClipboard)
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])
            .disabled(!canOpenFromClipboard)

            Divider()

            Button(.RLocalizable.menuSavePage) {
                if let readerContext {
                    readerContext.savePage()
                } else if let mainContext, mainContext.hasActiveInWindowReader {
                    mainContext.saveActiveReaderPage()
                }
            }
            .keyboardShortcut("s", modifiers: .command)
            .disabled(!canSavePage)

            if let mainContext, mainContext.hasActiveInWindowReader {
                Button(.RLocalizable.menuCloseReader) {
                    if MacWindowActions.closeAttachedSheetIfKey() {
                        return
                    }
                    mainContext.closeInWindowReader()
                }
                .keyboardShortcut("w", modifiers: .command)
            }
        }

        CommandGroup(after: .pasteboard) {
            Divider()

            Button(.RLocalizable.menuFind) {
                mainContext?.triggerFind()
            }
            .keyboardShortcut("f", modifiers: .command)
            .disabled(readerContext != nil || mainContext?.canFind != true)

            Button(ImageSearchStrings.searchByImageCommandLabel) {
                mainContext?.openImageSearch()
            }
            .keyboardShortcut("i", modifiers: [.command, .shift])
            .disabled(readerContext != nil || mainContext?.canImageSearch != true)
        }

        SidebarCommands()

        CommandGroup(before: .sidebar) {
            Button(.RLocalizable.home) {
                mainContext?.selectTab(.home)
            }
            .keyboardShortcut("1", modifiers: .command)
            .disabled(!canSelectTab)

            Button(.RLocalizable.search) {
                mainContext?.selectTab(.search)
            }
            .keyboardShortcut("2", modifiers: .command)
            .disabled(!canSelectTab)

            Button(.RLocalizable.favorites) {
                mainContext?.selectTab(.favorites)
            }
            .keyboardShortcut("3", modifiers: .command)
            .disabled(!canSelectTab)

            Button(.RLocalizable.downloads) {
                mainContext?.selectTab(.downloads)
            }
            .keyboardShortcut("4", modifiers: .command)
            .disabled(!canSelectTab)

            Divider()

            Button(.RLocalizable.reload) {
                if let readerContext {
                    readerContext.reloadPage()
                } else {
                    mainContext?.reload()
                }
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(!canReload)
        }

        CommandMenu(.RLocalizable.menuGallery) {
            Button(.RLocalizable.read) {
                activeGallery?.read()
            }
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(activeGallery?.canRead != true)

            Divider()

            Button(.RLocalizable.menuDownload) {
                activeGallery?.download()
            }
            .keyboardShortcut("d", modifiers: .command)
            .disabled(activeGallery?.canDownload != true)

            Button(
                activeGallery?.isFavorited == true
                    ? .RLocalizable.removeFromFavorites
                    : .RLocalizable.addToFavorites
            ) {
                activeGallery?.toggleFavorite()
            }
            .keyboardShortcut("l", modifiers: [.command, .shift])
            .disabled(activeGallery?.canFavorite != true)

            Divider()

            Button(.RLocalizable.openInBrowser) {
                if let url = activeGallery?.galleryURL {
                    openURL(url)
                }
            }
            .keyboardShortcut("b", modifiers: [.command, .shift])
            .disabled(activeGallery?.galleryURL == nil)

            Button(.RLocalizable.menuCopyLink) {
                activeGallery?.copyLink()
            }
            .keyboardShortcut("c", modifiers: [.command, .shift])
            .disabled(activeGallery?.galleryURL == nil)
        }
    }
}
#endif
