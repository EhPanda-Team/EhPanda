import AppComponents
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import DownloadClient
@testable import DownloadsFeature
import Foundation
import GalleryFeature
import Sharing
import SwiftUI
import Testing
import UIKit

/// VoiceOver custom action names, exact UI-SPEC ordering, signed-out omission, Voice Control name
/// separation, category picker activation, and live `@Shared(.favoriteMarks)` heart rendering for
/// `Downloads` list rows and grid cells (Phase 24).
@MainActor
@Suite(.accessibilityRuntime)
struct DownloadsFavoritesAccessibilityTests {
    private static let hostSize = CGSize(width: 402, height: 600)

    private struct DownloadItemHost: View {
        @AccessibilityFocusState private var rowFocus: String?

        let store: StoreOf<DownloadsReducer>
        let rowStore: StoreOf<DownloadRowReducer>
        let layout: DownloadGalleryItem.Layout
        let isSignedIn: Bool
        var openInspectorAction: () -> Void = {}

        var body: some View {
            switch layout {
            case .row:
                List {
                    DownloadGalleryItem(
                        store: store,
                        rowStore: rowStore,
                        layout: .row,
                        isSignedIn: isSignedIn,
                        rowFocus: $rowFocus,
                        openInspectorAction: openInspectorAction
                    )
                }
            case .grid:
                ScrollView {
                    DownloadGalleryItem(
                        store: store,
                        rowStore: rowStore,
                        layout: .grid,
                        isSignedIn: isSignedIn,
                        rowFocus: $rowFocus,
                        openInspectorAction: openInspectorAction
                    )
                    .frame(width: 190)
                }
            }
        }
    }

    private func makeDownload(
        gid: String = "8001",
        displayStatus: DownloadDisplayStatus = .completed,
        queuePlace: DownloadQueuePlace? = nil
    ) -> DownloadedGallery {
        let manifest = DownloadManifest(
            gid: gid,
            host: .ehentai,
            token: "tok-\(gid)",
            title: "Downloaded Gallery \(gid)",
            jpnTitle: nil,
            category: .doujinshi,
            language: .english,
            remoteCoverURL: nil,
            uploader: "Uploader",
            tags: [],
            postedDate: Date(timeIntervalSince1970: 0),
            rating: 4.5,
            pages: [1: "sha256:page1", 2: "sha256:page2"]
        )
        return DownloadedGallery(
            manifest: manifest,
            folderURL: URL(filePath: "/tmp/downloads/\(gid)"),
            folderName: "Folder A",
            localCoverURL: nil,
            localPageURLs: [:],
            modificationDate: Date(timeIntervalSince1970: 0),
            displayStatus: displayStatus,
            queuePlace: queuePlace
        )
    }

    private func withHostedEnvironment<Result>(
        download: DownloadedGallery,
        folders: [String] = ["Folder A", "Folder B"],
        marks: [String: FavoriteMark] = [:],
        user: User = User(favoriteCategories: [2: "Artbooks"]),
        isLoggedIn: Bool,
        _ body: (StoreOf<DownloadsReducer>, StoreOf<DownloadRowReducer>) throws -> Result
    ) throws -> Result {
        return try withIsolatedAppStorage(named: "DownloadsFavoritesAccessibilityTests") { defaults in
            let memory = InMemoryStorage()
            let cookieClient: CookieClient = isLoggedIn ? .previewLoggedIn : .noop
            return try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = memory
                $0.cookieClient = cookieClient
                $0.downloadClient = DownloadClient()
            } operation: {
                @Shared(.user) var sharedUser
                $sharedUser.withLock({ $0 = user })
                @Shared(.favoriteMarks) var sharedMarks
                $sharedMarks.withLock({ $0 = marks })

                var state = DownloadsReducer.State()
                state.loadingState = .idle
                state.folders = folders
                state.downloads = [download]
                let store = Store(initialState: state, reducer: DownloadsReducer.init)
                let rowStore = try #require(
                    store.scope(\.rows, action: \.rows).first,
                    "Expected row store for download \(download.gid)"
                )
                return try body(store, rowStore)
            }
        }
    }

    private func itemElement(
        in elements: [NSObject],
        gid: String
    ) throws -> NSObject {
        let identifier = AccessibilityIdentifiers.downloadGallery(gid: gid)
        return try #require(
            elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier }),
            "Missing download item with identifier \(identifier)"
        )
    }

    @Test(arguments: [DownloadGalleryItem.Layout.row, .grid])
    func liveFavoriteMarksDriveHeartIndicatorAlongsideDownloadBadge(
        layout: DownloadGalleryItem.Layout
    ) throws {
        let download = makeDownload(gid: "8001")

        try withHostedEnvironment(download: download, marks: ["8001": .favorited(2)], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: layout, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: download.gid)
                let label = item.accessibilityLabel ?? ""
                #expect(label.contains("Favorited"))
                #expect(label.contains("Downloaded"))
            }
        }

        try withHostedEnvironment(download: download, marks: ["8001": .notFavorited], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: layout, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: download.gid)
                let label = item.accessibilityLabel ?? ""
                #expect(!label.contains("Favorited"))
                #expect(label.contains("Downloaded"))
            }
        }

        try withHostedEnvironment(download: download, marks: [:], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: layout, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: download.gid)
                let label = item.accessibilityLabel ?? ""
                #expect(!label.contains("Favorited"))
            }
        }
    }

    /// The row's and tile's context menu follows a favorite that changes while the download is on screen, as its
    /// heart does: the Gallery List rows kept a menu built before the change, so this pins the Downloads twin.
    @Test(arguments: [DownloadGalleryItem.Layout.row, .grid])
    func contextMenuFollowsAFavoriteThatChangesWhileTheItemIsShown(layout: DownloadGalleryItem.Layout) throws {
        let download = makeDownload(gid: "8009")

        try withHostedEnvironment(download: download, marks: ["8009": .notFavorited], isLoggedIn: true) { store, row in
            @Shared(.favoriteMarks) var marks
            let view = DownloadItemHost(store: store, rowStore: row, layout: layout, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements, root in
                let item = try itemElement(in: elements, gid: download.gid)
                let before = Self.menuTitles(of: item, in: root) ?? []
                #expect(before.contains("Add to Favorites"))
                #expect(!before.contains("Remove from Favorites"))

                $marks.withLock({ $0["8009"] = .favorited(2) })
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))

                let updated = try itemElement(in: AccessibilityElements.elements(under: root), gid: download.gid)
                #expect(updated.accessibilityLabel?.contains("Favorited") == true)
                let after = Self.menuTitles(of: updated, in: root) ?? []
                #expect(!after.contains("Add to Favorites"))
                #expect(after.contains("Change Category"))
                #expect(after.contains("Remove from Favorites"))
            }
        }
    }

    /// The context menu a long press at the centre of `element` opens.
    private static func menuTitles(of element: NSObject, in root: UIView) -> [String]? {
        let frame = element.accessibilityFrame
        let point = root.convert(CGPoint(x: frame.midX, y: frame.midY), from: nil)
        return ContextMenuItems.titles(in: root, at: point)
    }

    @Test
    func gridCustomActionsMatchExactUISpecOrderAcrossSignedInAndSignedOutStates() throws {
        let completed = makeDownload(gid: "8002", displayStatus: .completed)

        // Signed-in non-favorite: Read, Select, Download Status, Move, Add to Favorites, Delete.
        try withHostedEnvironment(download: completed, marks: [:], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .grid, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let customActions = item.accessibilityCustomActions ?? []
                #expect(
                    customActions.map(\.name) == [
                        "Read",
                        "Select",
                        "Download Status",
                        "Move",
                        "Add to Favorites",
                        "Delete"
                    ]
                )
                let addAction = try #require(customActions.first(where: { $0.name == "Add to Favorites" }))
                #expect(Self.activate(addAction))
            }
            guard case .categoryPicker(let request) = store.favorites.destination else {
                Issue.record("Expected category picker to open in .add mode")
                return
            }
            #expect(request.galleries.map(\.gid) == [completed.gid])
            #expect(request.behavior == .add)
        }

        // Signed-in favorite: Read, Select, Download Status, Move, Change Category, Remove from Favorites, Delete.
        try withHostedEnvironment(download: completed, marks: ["8002": .favorited(2)], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .grid, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let customActions = item.accessibilityCustomActions ?? []
                #expect(
                    customActions.map(\.name) == [
                        "Read",
                        "Select",
                        "Download Status",
                        "Move",
                        "Change Category",
                        "Remove from Favorites",
                        "Delete"
                    ]
                )
                let changeAction = try #require(customActions.first(where: { $0.name == "Change Category" }))
                #expect(Self.activate(changeAction))
            }
            guard case .categoryPicker(let request) = store.favorites.destination else {
                Issue.record("Expected category picker to open in .changeDisablingCurrent(2) mode")
                return
            }
            #expect(request.galleries.map(\.gid) == [completed.gid])
            #expect(request.behavior == .changeDisablingCurrent(2))
        }

        // Signed-out omits Favorites actions completely even when marks exist.
        try withHostedEnvironment(
            download: completed,
            marks: ["8002": .favorited(2)],
            isLoggedIn: false
        ) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .grid, isSignedIn: false)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let names = item.accessibilityCustomActions?.map(\.name) ?? []
                #expect(names == ["Read", "Select", "Download Status", "Move", "Delete"])
            }
        }
    }

    @Test
    func gridQueuedDownloadPlacesQueueOperationsBeforeFavoritesAndDeleteLast() throws {
        let queued = makeDownload(
            gid: "8003",
            displayStatus: .queued,
            queuePlace: DownloadQueuePlace(position: 2, waitingCount: 3)
        )

        try withHostedEnvironment(download: queued, marks: ["8003": .favorited(2)], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .grid, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: queued.gid)
                let names = item.accessibilityCustomActions?.map(\.name) ?? []
                #expect(
                    names == [
                        "Read",
                        "Select",
                        "Download Status",
                        "Move",
                        "Pause",
                        "Download Now",
                        "Download Next",
                        "Move Up",
                        "Move Down",
                        "Download Last",
                        "Change Category",
                        "Remove from Favorites",
                        "Delete"
                    ]
                )
            }
        }
    }

    @Test
    func rowCustomActionsExposeFavoritesWhenSignedInOmitWhenSignedOutAndOpenPicker() throws {
        let completed = makeDownload(gid: "8004", displayStatus: .completed)

        // Signed-in non-favorite row opens category picker in .add mode.
        try withHostedEnvironment(download: completed, marks: [:], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .row, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let customActions = item.accessibilityCustomActions ?? []
                let names = customActions.map(\.name)
                #expect(names.contains("Add to Favorites"))
                #expect(!names.contains("Change Category"))
                #expect(!names.contains("Remove from Favorites"))
                let addAction = try #require(customActions.first(where: { $0.name == "Add to Favorites" }))
                #expect(Self.activate(addAction))
            }
            guard case .categoryPicker(let request) = store.favorites.destination else {
                Issue.record("Expected row Add to Favorites action to open category picker in .add mode")
                return
            }
            #expect(request.galleries.map(\.gid) == [completed.gid])
            #expect(request.behavior == .add)
        }

        // Signed-in favorite row exposes Change Category before Remove from Favorites and opens picker.
        try withHostedEnvironment(download: completed, marks: ["8004": .favorited(2)], isLoggedIn: true) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .row, isSignedIn: true)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let customActions = item.accessibilityCustomActions ?? []
                let names = customActions.map(\.name)
                let changeIndex = try #require(names.firstIndex(of: "Change Category"))
                let removeIndex = try #require(names.firstIndex(of: "Remove from Favorites"))
                #expect(changeIndex < removeIndex)
                let changeAction = try #require(customActions.first(where: { $0.name == "Change Category" }))
                #expect(Self.activate(changeAction))
            }
            guard case .categoryPicker(let request) = store.favorites.destination else {
                Issue.record("Expected row Change Category action to open category picker")
                return
            }
            #expect(request.galleries.map(\.gid) == [completed.gid])
            #expect(request.behavior == .changeDisablingCurrent(2))
        }

        // Signed-out row omits Favorites actions completely.
        try withHostedEnvironment(
            download: completed,
            marks: ["8004": .favorited(2)],
            isLoggedIn: false
        ) { store, row in
            let view = DownloadItemHost(store: store, rowStore: row, layout: .row, isSignedIn: false)
                .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let names = item.accessibilityCustomActions?.map(\.name) ?? []
                #expect(!names.contains("Add to Favorites"))
                #expect(!names.contains("Change Category"))
                #expect(!names.contains("Remove from Favorites"))
            }
        }
    }

    @Test(arguments: [
        VoiceOverActionsCase(
            layout: .row,
            marks: [:],
            isSignedIn: true,
            names: ["Add to Favorites", "Read", "Select", "Download Status", "Move", "Delete"]
        ),
        VoiceOverActionsCase(
            layout: .row,
            marks: ["8010": .favorited(2)],
            isSignedIn: true,
            names: ["Change Category", "Remove from Favorites", "Read", "Select", "Download Status", "Move", "Delete"]
        ),
        VoiceOverActionsCase(
            layout: .row,
            marks: ["8010": .favorited(2)],
            isSignedIn: false,
            names: ["Read", "Select", "Download Status", "Move", "Delete"]
        ),
        VoiceOverActionsCase(
            layout: .grid,
            marks: [:],
            isSignedIn: true,
            names: ["Read", "Select", "Download Status", "Move", "Add to Favorites", "Delete"]
        ),
        VoiceOverActionsCase(
            layout: .grid,
            marks: ["8010": .favorited(2)],
            isSignedIn: true,
            names: ["Read", "Select", "Download Status", "Move", "Change Category", "Remove from Favorites", "Delete"]
        ),
        VoiceOverActionsCase(
            layout: .grid,
            marks: ["8010": .favorited(2)],
            isSignedIn: false,
            names: ["Read", "Select", "Download Status", "Move", "Delete"]
        )
    ])
    func voiceOverReadsEachActionOnceInRotorOrder(_ testCase: VoiceOverActionsCase) throws {
        let completed = makeDownload(gid: "8010", displayStatus: .completed)

        try withHostedEnvironment(
            download: completed,
            marks: testCase.marks,
            isLoggedIn: testCase.isSignedIn
        ) { store, row in
            let view = DownloadItemHost(
                store: store,
                rowStore: row,
                layout: testCase.layout,
                isSignedIn: testCase.isSignedIn
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let names = try AccessibilityElements.voiceOverCustomActions(of: item).map(\.name)
                #expect(names == testCase.names)
                #expect(Set(names).count == names.count)
            }
        }
    }

    @Test(arguments: [DownloadGalleryItem.Layout.row, .grid])
    func voiceOverDownloadStatusOpensTheInspectorAndDeleteArmsTheConfirmation(
        layout: DownloadGalleryItem.Layout
    ) throws {
        let completed = makeDownload(gid: "8011", displayStatus: .completed)
        let inspections = LockIsolated(0)

        try withHostedEnvironment(download: completed, isLoggedIn: true) { store, row in
            let view = DownloadItemHost(
                store: store,
                rowStore: row,
                layout: layout,
                isSignedIn: true,
                openInspectorAction: { inspections.withValue({ $0 += 1 }) }
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            try AccessibilityElements.read(of: view, size: Self.hostSize) { elements in
                let item = try itemElement(in: elements, gid: completed.gid)
                let actions = try AccessibilityElements.voiceOverCustomActions(of: item)
                let inspect = try #require(actions.first(where: { $0.name == "Download Status" }))
                #expect(Self.activate(inspect))
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
                #expect(inspections.value == 1)

                let delete = try #require(actions.first(where: { $0.name == "Delete" }))
                #expect(Self.activate(delete))
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
                #expect(row.confirmationDialog != nil)
            }
        }
    }

    @Test
    func voiceControlActionNamesKeepLocalFolderMoveDistinctFromFavoritesActions() {
        var moveTo = LocalizedStringResource.moveToFolder
        moveTo.locale = Locale(identifier: "en_US")
        var move = LocalizedStringResource.move
        move.locale = Locale(identifier: "en_US")

        let names = [
            String(localized: moveTo),
            String(localized: move),
            "Change Category",
            "Add to Favorites",
            "Remove from Favorites",
            "Delete"
        ]
        #expect(String(localized: moveTo) == "Move to")
        #expect(String(localized: move) == "Move")
        #expect(Set(names).count == names.count)
    }

    private static func activate(_ action: UIAccessibilityCustomAction) -> Bool {
        if let handler = action.actionHandler {
            return handler(action)
        }
        guard let target = action.target as? NSObject else { return false }
        if NSStringFromSelector(action.selector).hasSuffix(":") {
            _ = target.perform(action.selector, with: action)
        } else {
            _ = target.perform(action.selector)
        }
        return true
    }
}

struct VoiceOverActionsCase: Sendable, CustomTestStringConvertible {
    let layout: DownloadGalleryItem.Layout
    let marks: [String: FavoriteMark]
    let isSignedIn: Bool
    let names: [String]

    var testDescription: String {
        "\(layout) signedIn=\(isSignedIn) favorited=\(!marks.isEmpty)"
    }
}
