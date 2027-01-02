import AppComponents
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Foundation
@testable import GalleryFeature
import GalleryListComponents
@testable import HomeFeature
@testable import SettingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct SkeletonAccessibilityAndGatingTests {
    enum SkeletonSurface: String, CaseIterable, Sendable {
        case listRow
        case listGrid
        case home
        case galleryDetailWarm
        case galleryDetailCold
        case archives
        case torrents
        case folderManager
        case myTags
        case ehSetting
        case appActivityLogs
    }

    private static let phoneViewport = CGSize(width: 390, height: 844)
    private static let loadingLabel = "Loading…"
    nonisolated private static let accessibilitySizes: [DynamicTypeSize] = [
        .accessibility1,
        .accessibility3,
        .accessibility5
    ]

    // MARK: - Single VoiceOver Announcement

    @Test(arguments: SkeletonSurface.allCases)
    func skeletonSurfaceExposesSingleLoadingElement(surface: SkeletonSurface) throws {
        try Self.withIsolatedStorage(named: "SkeletonSurface-\(surface.rawValue)") {
            let view = Self.makeSurfaceView(surface)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.dynamicTypeSize, .large)
                .environment(\.skeletonAnimationDisabled, true)
            try AccessibilityElements.read(of: view, size: Self.phoneViewport) { elements, root in
                let exposed = elements.filter({ $0 !== root && $0.isAccessibilityElement })
                let loadingElements = exposed.filter({ $0.accessibilityLabel == Self.loadingLabel })
                let unexpectedElements = exposed.filter({ $0.accessibilityLabel != Self.loadingLabel })
                let unexpectedLabels = unexpectedElements.compactMap(\.accessibilityLabel)
                #expect(
                    loadingElements.count == 1,
                    "Expected 1 Loading element for \(surface.rawValue), got \(loadingElements.count)"
                )
                #expect(
                    unexpectedElements.isEmpty,
                    "Expected hidden decorative shapes for \(surface.rawValue), found \(unexpectedLabels)"
                )
            }
        }
    }

    // MARK: - Initial-Load-Only Gating

    @Test
    func populatedListWithLoadingStateShowsRealCellsAndNoSkeleton() throws {
        let preview = Gallery.preview
        try Self.withIsolatedStorage(named: "PopulatedListLoadingGating") {
            let list = GalleryList(
                displayMode: .row,
                galleries: [preview],
                pageNumber: nil,
                loadingState: .loading,
                footerLoadingState: .idle
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.dynamicTypeSize, .large)

            try AccessibilityElements.read(of: list, size: Self.phoneViewport) { elements, root in
                let itemIdentifier = AccessibilityIdentifiers.galleryListItem(id: preview.id)
                let hasRealCell = elements.contains(where: {
                    AccessibilityElements.identifier(of: $0) == itemIdentifier
                })
                let hasLoadingSkeleton = elements.contains(where: {
                    $0 !== root && $0.isAccessibilityElement && $0.accessibilityLabel == Self.loadingLabel
                })
                #expect(hasRealCell, "Expected populated gallery cell to stay visible during reload.")
                #expect(!hasLoadingSkeleton, "Expected zero skeleton overlays when galleries are populated.")
            }
        }
    }

    @Test
    func openingReaderOverlayKeepsRealCellsMounted() throws {
        let preview = Gallery.preview
        try Self.withIsolatedStorage(named: "OpeningReaderOverlayGating") {
            let list = GalleryList(
                displayMode: .row,
                galleries: [preview],
                pageNumber: nil,
                loadingState: .idle,
                footerLoadingState: .idle,
                isOpeningReader: true
            )
            .environment(\.locale, Locale(identifier: "en_US"))
            .environment(\.dynamicTypeSize, .large)

            try AccessibilityElements.read(of: list, size: Self.phoneViewport) { elements, _ in
                let itemIdentifier = AccessibilityIdentifiers.galleryListItem(id: preview.id)
                let hasRealCell = elements.contains(where: {
                    AccessibilityElements.identifier(of: $0) == itemIdentifier
                })
                #expect(hasRealCell, "Expected real gallery cells to stay mounted while opening reader.")
            }
        }
    }

    // MARK: - Dynamic Type AX1..AX5 Breakpoints

    @Test(arguments: SkeletonAccessibilityAndGatingTests.accessibilitySizes)
    func galleryDetailCellSkeletonStacksBelow550AtAccessibilitySizes(size: DynamicTypeSize) throws {
        let stackedHeight = try Self.detailCellSkeletonHeight(width: 390, dynamicTypeSize: size)
        let horizontalWideHeight = try Self.detailCellSkeletonHeight(width: 620, dynamicTypeSize: size)
        let defaultSizeHeight = try Self.detailCellSkeletonHeight(width: 390, dynamicTypeSize: .large)

        #expect(
            stackedHeight > horizontalWideHeight,
            "Expected \(size) below 550 pt (\(stackedHeight)) to stack taller than 620 pt (\(horizontalWideHeight))."
        )
        #expect(
            stackedHeight > defaultSizeHeight,
            "Expected \(size) stacked height (\(stackedHeight)) to exceed default height (\(defaultSizeHeight))."
        )
    }

    @Test(arguments: SkeletonAccessibilityAndGatingTests.accessibilitySizes)
    func galleryListGridSkeletonCollapsesToOneColumnAtAccessibilitySizes(size: DynamicTypeSize) throws {
        let axTwoColFlagHeight = try Self.gridSkeletonContainerHeight(
            width: 390,
            dynamicTypeSize: size,
            keepsTwoColumns: true
        )
        let axOneColFlagHeight = try Self.gridSkeletonContainerHeight(
            width: 390,
            dynamicTypeSize: size,
            keepsTwoColumns: false
        )
        let largeTwoColHeight = try Self.gridSkeletonContainerHeight(
            width: 390,
            dynamicTypeSize: .large,
            keepsTwoColumns: true
        )

        #expect(
            abs(axTwoColFlagHeight - axOneColFlagHeight) < 1,
            "Expected \(size) grid skeleton to collapse to 1 column even with keepsTwoColumns = true."
        )
        #expect(
            axTwoColFlagHeight > largeTwoColHeight * 2,
            "Expected 1-column \(size) grid height (\(axTwoColFlagHeight)) to exceed 2x default (\(largeTwoColHeight))."
        )
    }

    // MARK: - Warm vs Cold Gallery Detail

    @Test
    func warmEntryDetailExposesKnownTitleImmediatelyWithBodySkeleton() throws {
        let gallery = Gallery.preview
        try Self.withIsolatedStorage(named: "WarmEntryDetail") {
            var state = GalleryReducer.State(gallery: gallery)
            state.galleryDetail = nil
            state.loadingState = .loading
            let store = Store(initialState: state, reducer: GalleryReducer.init)
            let view = GalleryView(store: store, gid: state.gid)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.dynamicTypeSize, .large)
                .environment(\.skeletonAnimationDisabled, true)

            try AccessibilityElements.read(of: view, size: Self.phoneViewport) { elements, root in
                let hasKnownTitle = elements.contains(where: { $0.accessibilityLabel == gallery.title })
                let loadingElements = elements.filter({
                    $0 !== root && $0.isAccessibilityElement && $0.accessibilityLabel == Self.loadingLabel
                })
                #expect(hasKnownTitle, "Warm-entry Detail must expose known gallery title immediately.")
                #expect(loadingElements.count == 1, "Warm-entry Detail body must expose one Loading element.")
            }
        }
    }

    @Test
    func coldEntryDetailCoversScreenWithSingleLoadingSkeleton() throws {
        var gallery = Gallery.preview
        gallery.title = ""
        gallery.jpnTitle = nil
        try Self.withIsolatedStorage(named: "ColdEntryDetail") {
            var state = GalleryReducer.State(gallery: gallery)
            state.galleryDetail = nil
            state.loadingState = .loading
            let store = Store(initialState: state, reducer: GalleryReducer.init)
            let view = GalleryView(store: store, gid: state.gid)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.dynamicTypeSize, .large)
                .environment(\.skeletonAnimationDisabled, true)

            try AccessibilityElements.read(of: view, size: Self.phoneViewport) { elements, root in
                let exposed = elements.filter({ $0 !== root && $0.isAccessibilityElement })
                let loadingElements = exposed.filter({ $0.accessibilityLabel == Self.loadingLabel })
                let unexpectedElements = exposed.filter({ $0.accessibilityLabel != Self.loadingLabel })
                let unexpectedLabels = unexpectedElements.compactMap(\.accessibilityLabel)
                #expect(loadingElements.count == 1, "Cold-entry Detail must expose exactly one Loading element.")
                #expect(
                    unexpectedElements.isEmpty,
                    "Cold-entry Detail must hide all decorative shapes, found \(unexpectedLabels)"
                )
            }
        }
    }

    // MARK: - Reduce Motion Static State

    @Test
    func reduceMotionRendersStaticSkeletonWithZeroShimmer() throws {
        #expect(!SkeletonSurfacePolicy.shouldAnimateShimmer(isReduceMotionEnabled: true, animationDisabled: false))
        #expect(!SkeletonSurfacePolicy.shouldAnimateShimmer(isReduceMotionEnabled: false, animationDisabled: true))

        let view = SkeletonContainer {
            SkeletonBlock(.rect(cornerRadius: 8))
                .frame(width: 200, height: 60)
        }
        .padding(20)
        .environment(\._accessibilityReduceMotion, true)

        try HostedView.withRoot(of: view, size: CGSize(width: 240, height: 100)) { root in
            let first = Self.snapshotBytes(of: root)
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.25))
            let second = Self.snapshotBytes(of: root)
            #expect(first.inkedPixels > 0, "Expected skeleton block to render visible pixels.")
            #expect(first.bytes == second.bytes, "Expected static skeleton fill with zero shimmer under Reduce Motion.")
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private static func makeSurfaceView(_ surface: SkeletonSurface) -> some View {
        switch surface {
        case .listRow:
            GalleryListSkeleton(displayMode: .row)
        case .listGrid:
            GalleryListSkeleton(displayMode: .grid)
        case .home:
            HomeSkeletonView()
        case .galleryDetailWarm:
            GalleryDetailBodySkeletonView()
        case .galleryDetailCold:
            VStack(spacing: 30) {
                GalleryHeaderSkeletonView()
                GalleryDetailBodySkeletonView(suppressesAccessibilityContainer: true)
            }
        case .archives:
            ArchivesSkeletonView()
        case .torrents:
            TorrentsSkeletonView()
        case .folderManager:
            FolderManagerSkeletonView()
        case .myTags:
            MyTagsSkeletonView()
        case .ehSetting:
            EhSettingSkeletonView()
        case .appActivityLogs:
            AppActivityLogsSkeletonView()
        }
    }

    private static func detailCellSkeletonHeight(
        width: CGFloat,
        dynamicTypeSize: DynamicTypeSize
    ) throws -> CGFloat {
        let cell = SkeletonContainer {
            GalleryDetailCellSkeleton()
        }
        .frame(width: width)
        .fixedSize(horizontal: false, vertical: true)
        .environment(\.locale, Locale(identifier: "en_US"))
        .environment(\.dynamicTypeSize, dynamicTypeSize)
        .environment(\.skeletonAnimationDisabled, true)

        return try AccessibilityElements.read(of: cell, size: CGSize(width: width, height: 1_400)) { elements, root in
            let container = try #require(
                elements.first(where: { $0 !== root && $0.accessibilityLabel == Self.loadingLabel }),
                "Missing Loading container for GalleryDetailCellSkeleton."
            )
            return container.accessibilityFrame.height
        }
    }

    private static func gridSkeletonContainerHeight(
        width: CGFloat,
        dynamicTypeSize: DynamicTypeSize,
        keepsTwoColumns: Bool
    ) throws -> CGFloat {
        try withIsolatedStorage(named: "GridSkeletonHeight-\(dynamicTypeSize)-\(keepsTwoColumns)") {
            let skeleton = GalleryListSkeleton(displayMode: .grid, rowCount: 8, minimumGridRows: 3)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.dynamicTypeSize, dynamicTypeSize)
                .environment(\.galleryGridKeepsTwoColumns, keepsTwoColumns)
                .environment(\.skeletonAnimationDisabled, true)

            return try AccessibilityElements.read(
                of: skeleton,
                size: CGSize(width: width, height: 844)
            ) { elements, root in
                let container = try #require(
                    elements.first(where: { $0 !== root && $0.accessibilityLabel == Self.loadingLabel }),
                    "Missing Loading container for GalleryListSkeleton(.grid)."
                )
                return container.accessibilityFrame.height
            }
        }
    }

    private static func withIsolatedStorage<Result>(
        named prefix: String,
        _ body: () throws -> Result
    ) throws -> Result {
        try withIsolatedAppStorage(named: prefix) { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = .noop
            } operation: {
                try body()
            }
        }
    }

    private static func snapshotBytes(of root: UIView) -> (bytes: [UInt8], inkedPixels: Int) {
        let renderer = UIGraphicsImageRenderer(bounds: root.bounds)
        let image = renderer.image { _ in
            root.drawHierarchy(in: root.bounds, afterScreenUpdates: true)
        }
        guard let cgImage = image.cgImage,
              let data = cgImage.dataProvider?.data,
              let pointer = CFDataGetBytePtr(data)
        else {
            return ([], 0)
        }
        let length = CFDataGetLength(data)
        let bytes = Array(UnsafeBufferPointer(start: pointer, count: length))
        let bytesPerPixel = max(1, cgImage.bitsPerPixel / 8)
        var inked = 0
        for offset in stride(from: bytesPerPixel - 1, to: length, by: bytesPerPixel) where bytes[offset] > 0 {
            inked += 1
        }
        return (bytes, inked)
    }
}
