import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import ReadingFeature
import Sharing
public import SwiftUI

public struct MacReaderWindowRootView: View {
    @Environment(\.dismiss) private var dismiss
    @SharedReader(.didLogin) private var didLogin: Bool
    #if os(macOS)
    @Environment(\.dismissWindow) private var dismissWindow
    #endif

    private let launch: AppLaunch
    private let gid: String?

    public init(launch: AppLaunch, gid: String?) {
        self.launch = launch
        self.gid = gid
    }

    public var body: some View {
        let sessionStore = gid.flatMap({ readerID in
            launch.store.scope(\.macReaderSessions, action: \.macReaderSession)
                .filter({ $0.state.id == readerID })
                .first
        })

        Group {
            if let sessionStore, let gid {
                ReadingView(
                    store: sessionStore.scope(\.reader, action: \.reader),
                    macPresentationMode: .standaloneWindow,
                    onErrorTap: { launch.store.send(.presentation(.presentErrorInfo($0))) }
                )
                .ignoresSafeArea(.container, edges: .top)
                .navigationTitle(
                    sessionStore.reader.gallery.displayTitle(
                        prefersJapanese: sessionStore.reader.setting.displayJapaneseTitle
                    )
                )
                #if os(macOS)
                .background {
                    MacWindowCloseObserver {
                        launch.store.send(.closeMacReader(id: gid))
                    }
                }
                #endif
            } else {
                Color.clear
            }
        }
        .frame(minWidth: 640, minHeight: 480)
        .privacyMask()
        .modifier(MacWindowBridge(store: launch.store))
        #if os(macOS)
        .focusedSceneValue(\.macReaderWindowContext, readerWindowContext(sessionStore: sessionStore))
        #endif
        .onChange(of: sessionStore == nil, initial: true) { _, isMissing in
            guard isMissing else { return }
            #if os(macOS)
            if let gid {
                dismissWindow(id: MacWindowSceneID.reader, value: gid)
            } else {
                dismiss()
            }
            #else
            dismiss()
            #endif
        }
    }

    #if os(macOS)
    private func readerWindowContext(
        sessionStore: StoreOf<MacReaderSessionReducer>?
    ) -> MacReaderWindowContext? {
        guard let sessionStore, let gid else { return nil }
        let store = launch.store
        let gallery = sessionStore.reader.gallery
        let hasNoModal = sessionStore.reader.destination == nil
        let canDownload = hasNoModal
            && store.state.canDownloadMacReaderGallery(gid: gid)
            && (sessionStore.reader.setting.galleryHost == .ehentai || didLogin)

        return MacReaderWindowContext(
            gid: gid,
            canSavePage: sessionStore.reader.canSaveCurrentPage && hasNoModal,
            savePage: { sessionStore.send(.reader(.saveCurrentPage)) },
            canReloadPage: !sessionStore.reader.isCurrentPageLoading && hasNoModal,
            reloadPage: { sessionStore.send(.reader(.reloadCurrentPage)) },
            closeReader: { store.send(.closeMacReader(id: gid)) },
            gallery: MacGalleryCommandContext(
                galleryURL: gallery.galleryURL,
                canRead: false,
                read: {},
                canDownload: canDownload,
                download: { store.send(.macCommandGalleryDownload(forReaderGID: gid)) },
                isSignedIn: didLogin,
                isFavorited: store.state.isMacReaderGalleryFavorited(gid: gid),
                canFavorite: didLogin && hasNoModal,
                toggleFavorite: { store.send(.macCommandGalleryFavorite(forReaderGID: gid)) },
                copyLink: {
                    if let url = gallery.galleryURL {
                        store.send(.macCommandGalleryCopyLink(url: url, readerGID: gid))
                    }
                }
            )
        )
    }
    #endif
}
