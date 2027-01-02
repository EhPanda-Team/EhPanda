import AnalyticsClient
import AppModels
import ComposableArchitecture
import CookieClient
import CoreGraphics
import DownloadClient
import Foundation
import GalleryClient
@testable import GalleryFeature
import HapticsClient
import SwiftUI
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct GalleryRTLAndLayoutTests {
    // MARK: - U1: Interactive Rating RTL & Dynamic Width

    @Test
    func ratingValueMirrorsAcrossLTRAndRTLAtStandardWidth() {
        let width: CGFloat = 155

        #expect(GalleryReducer.ratingValue(locationX: 5, width: width, layoutDirection: .leftToRight) == 1)
        #expect(GalleryReducer.ratingValue(locationX: 77, width: width, layoutDirection: .leftToRight) == 5)
        #expect(GalleryReducer.ratingValue(locationX: 150, width: width, layoutDirection: .leftToRight) == 10)

        // In RTL, the leading edge (1st half-star) sits on the physical right and 5.0 stars sit on the physical left.
        #expect(GalleryReducer.ratingValue(locationX: 150, width: width, layoutDirection: .rightToLeft) == 1)
        #expect(GalleryReducer.ratingValue(locationX: 77, width: width, layoutDirection: .rightToLeft) == 6)
        #expect(GalleryReducer.ratingValue(locationX: 5, width: width, layoutDirection: .rightToLeft) == 10)
    }

    @Test
    func ratingValueScalesProportionallyAtEnlargedAX5Width() {
        let ax5Width: CGFloat = 310

        #expect(GalleryReducer.ratingValue(locationX: 15, width: ax5Width, layoutDirection: .leftToRight) == 1)
        #expect(GalleryReducer.ratingValue(locationX: 154, width: ax5Width, layoutDirection: .leftToRight) == 5)
        #expect(GalleryReducer.ratingValue(locationX: 300, width: ax5Width, layoutDirection: .leftToRight) == 10)

        #expect(GalleryReducer.ratingValue(locationX: 300, width: ax5Width, layoutDirection: .rightToLeft) == 1)
        #expect(GalleryReducer.ratingValue(locationX: 154, width: ax5Width, layoutDirection: .rightToLeft) == 6)
        #expect(GalleryReducer.ratingValue(locationX: 15, width: ax5Width, layoutDirection: .rightToLeft) == 10)
    }

    @Test
    func ratingValueClampsOutOfBoundsCoordinatesAndNonPositiveWidth() {
        let width: CGFloat = 155

        #expect(GalleryReducer.ratingValue(locationX: -20, width: width, layoutDirection: .leftToRight) == 1)
        #expect(GalleryReducer.ratingValue(locationX: 200, width: width, layoutDirection: .leftToRight) == 10)
        #expect(GalleryReducer.ratingValue(locationX: -20, width: width, layoutDirection: .rightToLeft) == 10)
        #expect(GalleryReducer.ratingValue(locationX: 200, width: width, layoutDirection: .rightToLeft) == 1)

        #expect(GalleryReducer.ratingValue(locationX: 50, width: 0, layoutDirection: .leftToRight) == 1)
        #expect(GalleryReducer.ratingValue(locationX: 50, width: -10, layoutDirection: .rightToLeft) == 1)
    }

    @MainActor
    @Test
    func ratingDragAndConfirmUpdatesAndDismissesUserRatingInTestStore() async {
        var state = GalleryReducer.State(gallery: .preview)
        state.showsUserRating = true

        let store = TestStore(initialState: state, reducer: GalleryReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.downloadClient = .noop
            $0.galleryClient = .noop
            $0.hapticsClient = .noop
        }

        let previewRating = GalleryReducer.ratingValue(locationX: 5, width: 155, layoutDirection: .rightToLeft)
        let confirmedRating = GalleryReducer.ratingValue(locationX: 150, width: 155, layoutDirection: .rightToLeft)
        #expect(previewRating == 10)
        #expect(confirmedRating == 1)

        await store.send(.updateRating(previewRating)) {
            $0.userRating = 10
        }
        await store.send(.confirmRating(confirmedRating)) {
            $0.userRating = 1
        }
        await store.receive(\.rateGallery)
        await store.receive(\.confirmRatingDone, timeout: .seconds(5)) {
            $0.showsUserRating = false
        }
        await store.finish()
    }

    // MARK: - U2, B1-B3, T1, T2, T4, T6 Source Guards

    @Test
    func macHeroHeaderAvoidsTrackingAndUsesLocalizedStatsRailAndAdaptiveNamespaces() throws {
        let galleryDir = try galleryFeatureSourceDirectory()
        let heroHeader = try String(
            contentsOf: galleryDir.appending(path: "GalleryView+MacHeroHeader.swift"),
            encoding: .utf8
        )

        let subviews = try String(
            contentsOf: galleryDir.appending(path: "GalleryView+Subviews.swift"),
            encoding: .utf8
        )

        #expect(!heroHeader.contains(".tracking("))
        #expect(!heroHeader.contains(#""\(ratingText) (\(ratingsLabel))""#))
        #expect(heroHeader.contains(".galleryRatingWithCount(ratingText, ratingsLabel)"))
        #expect(heroHeader.contains(".formatted(locale: locale)"))
        #expect(heroHeader.contains("NamespaceColumnLayout"))
        #expect(subviews.contains("NamespaceColumnLayout("))
        #expect(subviews.contains("maxWidth: 112"))
    }

    @Test
    func galleryInfoIsolatesTechnicalValuesAndFormatsNumbersWithLocale() throws {
        let galleryDir = try galleryFeatureSourceDirectory()
        let infoView = try String(
            contentsOf: galleryDir.appending(path: "GalleryInfo/GalleryInfoView.swift"),
            encoding: .utf8
        )

        #expect(infoView.contains("Info(title: .metadataId, value: galleryDetail.gid, isolatesLTR: true)"))
        #expect(infoView.contains("Info(title: .metadataToken, value: gallery.token, isolatesLTR: true)"))
        let ltrIsolationCount = infoView.components(separatedBy: "isolatesLTR: true").count - 1
        #expect(ltrIsolationCount >= 7)
        #expect(infoView.contains("effectiveLayoutDirection(for: info)"))
        #expect(infoView.contains(".formatted(.number.locale(locale)"))
    }

    @Test
    func inspectorDescriptionAndArchivesAvoidFixedClippingHeights() throws {
        let galleryDir = try galleryFeatureSourceDirectory()

        let inspector = try String(
            contentsOf: galleryDir.appending(path: "GalleryInspector.swift"),
            encoding: .utf8
        )
        #expect(!inspector.contains(".frame(height: 28)"))
        #expect(!inspector.contains(".frame(height: 32)"))
        #expect(!inspector.contains(".frame(height: 52)"))
        #expect(inspector.contains("minHeight: 52"))
        #expect(inspector.contains("minHeight: 32"))
        #expect(inspector.contains("minHeight: 28"))
        #expect(inspector.contains("ViewThatFits(in: .horizontal)"))

        let subviews = try String(
            contentsOf: galleryDir.appending(path: "GalleryView+Subviews.swift"),
            encoding: .utf8
        )
        #expect(subviews.contains("strip.frame(minHeight: rowHeight)"))
        #expect(!subviews.contains("dynamicTypeSize <= .large ? rowHeight : nil"))

        let archives = try String(
            contentsOf: galleryDir.appending(path: "Archives/ArchivesView.swift"),
            encoding: .utf8
        )
        let footerRange = try #require(archives.range(of: "private struct MacDownloadFooterButton"))
        let styleRange = try #require(
            archives.range(
                of: "private struct MacArchiveDownloadButtonStyle",
                range: footerRange.upperBound..<archives.endIndex
            )
        )
        let footerSection = String(archives[footerRange.lowerBound..<styleRange.lowerBound])
        #expect(!footerSection.contains(".frame(height: 30)"))
        #expect(footerSection.contains("minHeight: 30"))
    }

    private func galleryFeatureSourceDirectory(filePath: String = #filePath) throws -> URL {
        let packageRoot = URL(filePath: filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return packageRoot.appending(path: "Sources/GalleryFeature")
    }
}
