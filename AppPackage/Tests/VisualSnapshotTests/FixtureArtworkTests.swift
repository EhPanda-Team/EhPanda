import AppComponents
import AppFeature
import CustomDump
import Foundation
import SwiftUI
import UIKit
@testable import VisualSnapshotSupport
import XCTest

/// Each window a case shows is put away in a teardown block, not in `defer`: putting a window away frees UIKit's
/// gesture recognizers, whose own thrown and caught error XCTest would otherwise report in place of the case's
/// (``BrowsingStepTests/testAStoppedCaretReadsTheSameOverTwoBlinks()``).
/// A case that shows one window after another also puts each away as its pass ends, so only a failure leaves a
/// window to the teardown block.
final class FixtureArtworkTests: XCTestCase {
    override func setUp() {
        super.setUp()
        UITestAutomation.prepareIfNeeded()
    }

    @MainActor
    func testExportRendersEveryRequestedArtworkAtItsPixelSize() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "phase17-artwork-export-\(UUID().uuidString)", directoryHint: .isDirectory)
        let covers = PublicVisualFixtures.homeGalleries + PublicVisualFixtures.homeCarouselNeighbors
            + PublicVisualFixtures.downloadGalleries
        var sizes = Dictionary(uniqueKeysWithValues: covers.map({
            ($0.coverPath, CGSize(width: 218, height: 300))
        }))
        for page in 1...PublicVisualFixtures.readerPageMarkers.count {
            sizes["assets/reader/\(page).png"] = CGSize(width: 1260, height: 1733)
            sizes["assets/previews/\(page).png"] = CGSize(width: 80, height: 110)
        }
        let result = try PublicVisualFixtures.export(to: directory, artworkPixelSizes: sizes)
        for (path, size) in sizes {
            let imageURLPath = directory.appending(path: path).path(percentEncoded: false)
            let image = try XCTUnwrap(UIImage(contentsOfFile: imageURLPath)?.cgImage)
            XCTAssertEqual(CGSize(width: image.width, height: image.height), size, path)
        }
        let repeated = directory.appending(path: "repeat", directoryHint: .isDirectory)
        XCTAssertEqual(try PublicVisualFixtures.export(to: repeated, artworkPixelSizes: sizes).aggregateDigest,
                       result.aggregateDigest)
    }

    @MainActor
    func testExportRejectsUnknownOrNonIntegralArtworkSizesBeforeWriting() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "phase17-invalid-artwork-\(UUID().uuidString)", directoryHint: .isDirectory)
        let path = try XCTUnwrap(PublicVisualFixtures.downloadGalleries.last).coverPath
        for size in [CGSize.zero, CGSize(width: 218.5, height: 300), CGSize(width: 218, height: -1)] {
            XCTAssertThrowsError(try PublicVisualFixtures.export(to: directory, artworkPixelSizes: [path: size])) {
                XCTAssertEqual($0 as? PublicFixtureError, .invalidArtworkPixelSize(path))
            }
            XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)))
        }
        XCTAssertThrowsError(try PublicVisualFixtures.export(
            to: directory, artworkPixelSizes: ["metadata/home.json": CGSize(width: 218, height: 300)]
        )) {
            XCTAssertEqual($0 as? PublicFixtureError, .missingAsset("metadata/home.json"))
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)))
    }

    @MainActor
    func testProductionClipExtentIncludesContinuousCurveAtBothNativeScales() throws {
        for displayScale: CGFloat in [2, 3] {
            for style: GalleryCoverStyle in [.compact, .standard, .hero] {
                for metric: CGFloat in [1, 1.25] {
                    let size = style.size(scale: metric, displayScale: displayScale)
                    expectNoDifference(
                        try FixtureArtwork.coverCornerExtentPixels(size: size, displayScale: displayScale),
                        displayScale == 2 ? 16 : 23
                    )
                }
            }
        }
    }

    @MainActor
    func testArtworkPixelComparisonExcludesOnlyTheFourCornerSquares() throws {
        let width = 40
        let height = 36
        let sourceBytes = Data(repeating: 255, count: width * height * 4)
        let source = try XCTUnwrap(CapturedRaster(width: width, height: height, pixels: sourceBytes)
            .comparisonImage(scale: 1).cgImage)
        var changed = sourceBytes
        for pixel in [0, width - 1, width * (height - 1), width * height - 1] {
            changed[pixel * 4] = 0
        }
        let corners = try XCTUnwrap(CapturedRaster(width: width, height: height, pixels: changed)
            .comparisonImage(scale: 1).cgImage)
        let masked = try FixtureArtwork.comparePixels(source: source, captured: corners, cornerExtentPixels: 3)
        expectNoDifference(masked.comparedPixels, 1404)
        expectNoDifference(masked.differingPixels, 0)

        changed[3 * 4] = 254
        let oneByte = try XCTUnwrap(CapturedRaster(width: width, height: height, pixels: changed)
            .comparisonImage(scale: 1).cgImage)
        let failure = try FixtureArtwork.comparePixels(source: source, captured: oneByte, cornerExtentPixels: 3)
        expectNoDifference(failure.differingPixels, 1)
        expectNoDifference(failure.maximumChannelDifference, 1)
        expectNoDifference(failure.firstDifference, CGPoint(x: 3, y: 0))
        let unmasked = try FixtureArtwork.comparePixels(source: source, captured: corners, cornerExtentPixels: 0)
        expectNoDifference(unmasked.comparedPixels, 1440)
        expectNoDifference(unmasked.differingPixels, 4)
    }

    @MainActor
    func testArtworkPixelComparisonDetectsShiftWithoutDimensionChanges() throws {
        let width = 80
        let height = 72
        let pixels: [UInt8] = (0..<width * height).flatMap({ pixel in
            [UInt8(pixel % width), UInt8(pixel / width), 0, 255]
        })
        let shifted: [UInt8] = (0..<width * height).flatMap({ pixel in
            [UInt8((pixel % width + 1) % width), UInt8(pixel / width), 0, 255]
        })
        let source = try XCTUnwrap(CapturedRaster(width: width, height: height, pixels: Data(pixels))
            .comparisonImage(scale: 1).cgImage)
        let captured = try XCTUnwrap(CapturedRaster(width: width, height: height, pixels: Data(shifted))
            .comparisonImage(scale: 1).cgImage)
        let cornerExtent = try FixtureArtwork.coverCornerExtentPixels(
            size: CGSize(width: CGFloat(width) / 3, height: CGFloat(height) / 3), displayScale: 3
        )
        let result = try FixtureArtwork.comparePixels(
            source: source, captured: captured, cornerExtentPixels: cornerExtent
        )
        expectNoDifference(result.differingPixels, result.comparedPixels)
        expectNoDifference(result.comparedPixels, 3644)
    }

    /// Each Home cover is exported at the size of the style Home draws its section with, not at the size its
    /// position in the fixture list would give it.
    @MainActor
    func testHomeCoversAreExportedAtTheStyleOfTheirSection() {
        let homeGalleries = PublicVisualFixtures.homeGalleries
        let phone = CGSize(width: 420, height: 912)
        let tablet = CGSize(width: 834, height: 1194)
        struct Layout {
            let sizeClass: UIUserInterfaceSizeClass
            let viewport: CGSize
            let styles: [GalleryCoverStyle]
            let frontPageCap: CGFloat?
        }
        let layouts = [
            Layout(sizeClass: .compact, viewport: phone, styles: [.homeCompact, .homeCompact, .homeRanking],
                   frontPageCap: 165),
            Layout(sizeClass: .regular, viewport: CGSize(width: 600, height: 500),
                   styles: [.homeCompact, .homeFrontPage, .homeRanking], frontPageCap: 165),
            Layout(sizeClass: .regular, viewport: tablet, styles: [.homeSlideshow, .homeFrontPage, .homeRanking],
                   frontPageCap: nil)
        ]
        for displayScale: CGFloat in [2, 3] {
            for layout in layouts {
                let (sizeClass, viewport, styles, frontPageCap) =
                    (layout.sizeClass, layout.viewport, layout.styles, layout.frontPageCap)
                let traits = UITraitCollection {
                    $0.preferredContentSizeCategory = .large
                    $0.horizontalSizeClass = sizeClass
                }
                let artwork = FixtureArtwork(
                    traits: traits, displayScale: displayScale, viewport: viewport, readerPagePixelWidth: 1
                )
                func pixels(_ style: GalleryCoverStyle, _ maximumHeight: CGFloat? = nil) -> CGSize {
                    let size = FixtureArtwork.coverPointSize(
                        style, traits: traits, displayScale: displayScale, maximumHeight: maximumHeight
                    )
                    return CGSize(width: size.width * displayScale, height: size.height * displayScale)
                }
                struct Section {
                    let name: String
                    let galleries: [PublicGalleryFixture]
                    let expected: CGSize
                }
                let sections = [
                    Section(name: "slideshow", galleries: Array(HomeScreen.slideshow(homeGalleries)),
                            expected: pixels(styles[0])),
                    Section(name: "neighbors", galleries: PublicVisualFixtures.homeCarouselNeighbors,
                            expected: pixels(styles[0])),
                    Section(name: "front page", galleries: Array(HomeScreen.frontPage(homeGalleries)),
                            expected: pixels(styles[1], frontPageCap)),
                    Section(name: "toplist", galleries: Array(HomeScreen.toplist(homeGalleries)),
                            expected: pixels(styles[2]))
                ]
                for section in sections {
                    XCTAssertFalse(section.galleries.isEmpty, section.name)
                    for gallery in section.galleries {
                        expectNoDifference(
                            artwork.pixelSizes[gallery.coverPath], section.expected,
                            "\(section.name) at \(displayScale)x, \(sizeClass.rawValue)"
                        )
                    }
                }
            }
        }
    }

    @MainActor
    func testCoverSizesUseIntegralPixelsAcrossAllCategoriesAndNativeScales() {
        let styles: [GalleryCoverStyle] = [.compact, .standard, .hero]
        for category in Self.contentSizes {
            let traits = UITraitCollection(preferredContentSizeCategory: category)
            let metric = UIFontMetrics(forTextStyle: .headline).scaledValue(for: 1, compatibleWith: traits)
            for displayScale: CGFloat in [2, 3] {
                for style in styles {
                    for maximumHeight: CGFloat? in [nil, 91.5, 56.25, 0] {
                        let size = style.size(
                            scale: metric, displayScale: displayScale, maximumHeight: maximumHeight
                        )
                        let width = size.width * displayScale
                        let height = size.height * displayScale
                        expectNoDifference(width, width.rounded())
                        expectNoDifference(height, height.rounded())
                        XCTAssertLessThanOrEqual(abs(width - height * 0.707), 0.5)
                        let nominal = style.baseHeight * min(max(metric, 1), 1.25)
                        XCTAssertLessThanOrEqual(abs(height - min(nominal, maximumHeight ?? nominal) * displayScale),
                                                0.5)
                    }
                }
            }
        }
        expectNoDifference(GalleryCoverStyle.compact.size(scale: 1.25, displayScale: 3),
                           CGSize(width: 239.0 / 3, height: 338.0 / 3))
    }

    @MainActor
    func testExportMetricsMatchProductionCoverMetricsAtEveryContentSize() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }))
        let previousKeyWindow = scene.windows.first(where: \.isKeyWindow)
        for category in Self.contentSizes {
            var measured: [CGSize]?
            let window = UIWindow(windowScene: scene)
            window.traitOverrides.preferredContentSizeCategory = category
            window.rootViewController = UIHostingController(rootView: CoverMetricsProbe {
                measured = $0
            })
            window.makeKeyAndVisible()
            let putAway: @MainActor @Sendable () -> Void = {
                window.isHidden = true
                window.rootViewController = nil
                previousKeyWindow?.makeKey()
            }
            addTeardownBlock { @MainActor in putAway() }
            let clock = ContinuousClock()
            let deadline = clock.now.advanced(by: .seconds(3))
            while measured == nil && clock.now < deadline {
                window.layoutIfNeeded()
                try await clock.sleep(for: .milliseconds(20))
            }
            let traits = UITraitCollection(preferredContentSizeCategory: category)
            let styles: [GalleryCoverStyle] = [.compact, .standard, .hero]
            XCTAssertEqual(try XCTUnwrap(measured), styles.map({
                FixtureArtwork.coverPointSize($0, traits: traits, displayScale: scene.screen.scale)
            }), category.rawValue)
            putAway()
        }
    }

    private static let contentSizes: [UIContentSizeCategory] = [
        .extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge,
        .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge,
        .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge
    ]
}

private struct CoverMetricsProbe: View {
    @GalleryCoverMetrics(.compact) private var compact
    @GalleryCoverMetrics(.standard) private var standard
    @GalleryCoverMetrics(.hero) private var hero
    let report: ([CGSize]) -> Void

    var body: some View {
        Color.clear.onChange(of: [compact, standard, hero], initial: true) { _, sizes in
            report(sizes)
        }
    }
}
