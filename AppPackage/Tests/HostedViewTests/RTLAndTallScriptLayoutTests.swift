import AnalyticsClient
import AppComponents
import AppLaunchAutomationClient
import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
@testable import DateSeekFeature
import Foundation
@testable import GalleryFeature
import GalleryListComponents
import HapticsClient
import ImageLimitClient
import ImageLimitFeature
import Resources
@testable import SettingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct RTLAndTallScriptLayoutTests {
    private static let phoneWidth: CGFloat = 390
    nonisolated private static let rtlLocales = ["ar", "he", "ur"]

    struct TallScriptFixture: Sendable, CustomTestStringConvertible {
        let localeIdentifier: String
        let sampleTitle: String
        let layoutDirection: LayoutDirection

        var testDescription: String { localeIdentifier }
    }

    struct DateSeekCase: Sendable, CustomTestStringConvertible {
        let direction: LayoutDirection
        let localeIdentifier: String

        var testDescription: String { "\(localeIdentifier)-\(direction)" }
    }

    nonisolated private static let dateSeekCases: [DateSeekCase] = [
        DateSeekCase(direction: .leftToRight, localeIdentifier: "en_US"),
        DateSeekCase(direction: .rightToLeft, localeIdentifier: "ar_SA"),
        DateSeekCase(direction: .leftToRight, localeIdentifier: "de_DE")
    ]

    nonisolated private static let tallScriptFixtures: [TallScriptFixture] = [
        TallScriptFixture(
            localeIdentifier: "ur",
            sampleTitle: "طویل اردو زمرہ کا نام",
            layoutDirection: .rightToLeft
        ),
        TallScriptFixture(
            localeIdentifier: "ml",
            sampleTitle: "മലയാളം നീണ്ട വിഭാഗം",
            layoutDirection: .leftToRight
        ),
        TallScriptFixture(
            localeIdentifier: "th",
            sampleTitle: "หมวดหมู่ภาษาไทยที่ยาวมาก",
            layoutDirection: .leftToRight
        ),
        TallScriptFixture(
            localeIdentifier: "de",
            sampleTitle: "Nichtjugendfreie Übersetzung",
            layoutDirection: .leftToRight
        ),
        TallScriptFixture(
            localeIdentifier: "ru",
            sampleTitle: "Очень длинная категория",
            layoutDirection: .leftToRight
        ),
        TallScriptFixture(
            localeIdentifier: "el",
            sampleTitle: "Πολύ μεγάλη κατηγορία",
            layoutDirection: .leftToRight
        )
    ]

    // MARK: - RTL Trio: ActionSection, DownloadBadgeLabel, AccountImageLimitSection

    @Test(arguments: rtlLocales, [DynamicTypeSize.large, .accessibility5])
    func actionSectionRendersRatingViewWithinBoundsInRTL(
        localeIdentifier: String,
        size: DynamicTypeSize
    ) throws {
        let viewport = CGSize(width: Self.phoneWidth, height: 400)
        try withIsolatedAppStorage(named: "RTLActionSection-\(localeIdentifier)-\(size)") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.appLaunchAutomationClient.current = { nil }
                $0.cookieClient = .noop
            } operation: {
                let view = ActionSection(
                    galleryDetail: Self.sampleDetail(),
                    userRating: 7,
                    showUserRating: true,
                    showUserRatingAction: {},
                    updateRatingAction: { _ in },
                    confirmRatingAction: { _ in },
                    findSimilarAction: {}
                )
                .frame(width: Self.phoneWidth)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: localeIdentifier))
                .environment(\.dynamicTypeSize, size)

                try AccessibilityElements.read(of: view, size: viewport) { elements, root in
                    let rating = try #require(
                        elements.first(where: {
                            $0 !== root
                                && $0.isAccessibilityElement
                                && !($0.accessibilityValue ?? "").isEmpty
                        })
                    )
                    Self.expectFrameInsideContainer(rating.accessibilityFrame, width: Self.phoneWidth)
                }
            }
        }
    }

    @Test
    func actionSectionButtonsMirrorBetweenLTRAndRTLAtLargeAndStackAtAX5() throws {
        let viewport = CGSize(width: Self.phoneWidth, height: 400)
        let ltrFrames = try Self.actionButtonFrames(
            direction: .leftToRight,
            localeIdentifier: "en_US",
            size: .large,
            viewport: viewport
        )
        let rtlFrames = try Self.actionButtonFrames(
            direction: .rightToLeft,
            localeIdentifier: "ar",
            size: .large,
            viewport: viewport
        )
        #expect(ltrFrames.count == 2)
        #expect(rtlFrames.count == 2)
        if let ltrFirst = ltrFrames.first, let rtlFirst = rtlFrames.first {
            #expect(rtlFirst.minX > ltrFirst.minX)
        }

        let ax5RTLFrames = try Self.actionButtonFrames(
            direction: .rightToLeft,
            localeIdentifier: "ar",
            size: .accessibility5,
            viewport: viewport
        )
        #expect(ax5RTLFrames.count == 2)
        if ax5RTLFrames.count == 2 {
            #expect(ax5RTLFrames[1].minY >= ax5RTLFrames[0].maxY - 1)
            Self.expectFrameInsideContainer(ax5RTLFrames[0], width: Self.phoneWidth)
            Self.expectFrameInsideContainer(ax5RTLFrames[1], width: Self.phoneWidth)
        }
    }

    @Test(arguments: rtlLocales, [DynamicTypeSize.large, .accessibility5])
    func downloadBadgeLabelRendersNonClippedRatioInRTL(
        localeIdentifier: String,
        size: DynamicTypeSize
    ) throws {
        let viewport = CGSize(width: Self.phoneWidth, height: 200)
        let badge = DownloadBadge(
            status: .active,
            progress: .init(completedPageCount: 47, pageCount: 114)
        )
        let view = HStack {
            DownloadBadgeLabel(badge: badge)
            Spacer(minLength: 0)
        }
        .frame(width: Self.phoneWidth)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: localeIdentifier))
        .environment(\.dynamicTypeSize, size)

        try AccessibilityElements.read(of: view, size: viewport) { elements, root in
            let badgeElement = try #require(
                elements.first(where: { $0 !== root && $0.isAccessibilityElement })
            )
            Self.expectFrameInsideContainer(badgeElement.accessibilityFrame, width: Self.phoneWidth)
            // In RTL, the leading-aligned badge sits near the physical right edge.
            #expect(badgeElement.accessibilityFrame.maxX > Self.phoneWidth / 2)
        }
    }

    @Test(arguments: rtlLocales, [DynamicTypeSize.large, .accessibility5])
    func accountImageLimitSectionRendersCleanlyInRTL(
        localeIdentifier: String,
        size: DynamicTypeSize
    ) throws {
        let sceneSize = try HostedView.sceneSize()
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 4_200,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let status = ImageLimitStatus(
            mode: .accountBased(used: 4_200, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 120_000, credits: 45_000, creditsPerThousandGP: 200)
        )
        try withIsolatedAppStorage(named: "RTLImageLimit-\(localeIdentifier)-\(size)") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.imageLimitClient = .noop
            } operation: {
                let store = Store(
                    initialState: ImageLimitReducer.State(loadState: .loaded(status)),
                    reducer: ImageLimitReducer.init
                )
                let view = Form {
                    AccountImageLimitSection(store: store, host: .ehentai)
                }
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: localeIdentifier))
                .environment(\.dynamicTypeSize, size)

                try AccessibilityElements.read(of: view, size: sceneSize) { elements in
                    let identifiers = [
                        AccessibilityIdentifiers.imageLimitUsageRow,
                        AccessibilityIdentifiers.imageLimitGalleryPointsRow,
                        AccessibilityIdentifiers.imageLimitCreditsRow,
                        AccessibilityIdentifiers.imageLimitPurchaseButton
                    ]
                    for identifier in identifiers {
                        let element = try #require(
                            elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier })
                        )
                        Self.expectFrameInsideContainer(element.accessibilityFrame, width: sceneSize.width)
                    }
                }
            }
        }
    }

    // MARK: - RTL Trio: GeneralSettingView & GalleryInfoView

    @Test(arguments: rtlLocales, [DynamicTypeSize.large, .accessibility5])
    func generalSettingViewRendersRowsWithoutHorizontalOverflowInRTL(
        localeIdentifier: String,
        size: DynamicTypeSize
    ) throws {
        let sceneSize = try HostedView.sceneSize()
        try withIsolatedAppStorage(named: "RTLGeneralSetting-\(localeIdentifier)-\(size)") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.analyticsClient = .noop
            } operation: {
                let store = Store(
                    initialState: GeneralSettingReducer.State(),
                    reducer: GeneralSettingReducer.init
                )
                let view = NavigationStack {
                    GeneralSettingView(store: store, tagTranslatorLoadingState: .idle)
                }
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: localeIdentifier))
                .environment(\.dynamicTypeSize, size)

                try AccessibilityElements.read(of: view, size: sceneSize) { elements, root in
                    let exposed = elements.filter({ $0 !== root && $0.isAccessibilityElement })
                    #expect(exposed.count >= 6)
                    if size == .large {
                        #expect(elements.contains(where: {
                            AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.settingAnalyticsLevel
                        }))
                        #expect(elements.contains(where: {
                            AccessibilityElements.identifier(of: $0) == AccessibilityIdentifiers.settingPrivacyPolicy
                        }))
                    }
                    for element in exposed where element.accessibilityFrame.height > 0 {
                        Self.expectFrameInsideContainer(element.accessibilityFrame, width: sceneSize.width)
                    }
                }
            }
        }
    }

    @Test(arguments: rtlLocales, [DynamicTypeSize.large, .accessibility5])
    func galleryInfoViewRendersTechnicalRowsCleanlyInRTL(
        localeIdentifier: String,
        size: DynamicTypeSize
    ) throws {
        let sceneSize = try HostedView.sceneSize()
        let gallery = Self.sampleGallery()
        let detail = Self.sampleDetail()
        try withIsolatedAppStorage(named: "RTLGalleryInfo-\(localeIdentifier)-\(size)") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
            } operation: {
                let store = Store(
                    initialState: GalleryInfoReducer.State(gallery: gallery, galleryDetail: detail),
                    reducer: GalleryInfoReducer.init
                )
                let view = NavigationStack {
                    GalleryInfoView(store: store, gallery: gallery, galleryDetail: detail)
                }
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: localeIdentifier))
                .environment(\.dynamicTypeSize, size)

                try AccessibilityElements.read(of: view, size: sceneSize) { elements, root in
                    #expect(elements.contains(where: { $0.accessibilityValue == detail.gid }))
                    #expect(elements.contains(where: { $0.accessibilityValue == gallery.token }))
                    let exposed = elements.filter({ $0 !== root && $0.isAccessibilityElement })
                    for element in exposed where element.accessibilityFrame.height > 0 {
                        Self.expectFrameInsideContainer(element.accessibilityFrame, width: sceneSize.width)
                    }
                }
            }
        }
    }

    // MARK: - Tall-Script & Longest-Text Stress

    @Test(arguments: tallScriptFixtures, [DynamicTypeSize.large, .accessibility5])
    func categoryLabelClearsTallScriptsAndLongTextWithoutVerticalClipping(
        fixture: TallScriptFixture,
        size: DynamicTypeSize
    ) throws {
        let containerWidth: CGFloat = 140
        let viewport = CGSize(width: containerWidth + 40, height: 400)
        let view = CategoryLabel(
            text: LocalizedStringResource(stringLiteral: fixture.sampleTitle),
            color: .blue,
            textStyle: .footnote
        )
        .frame(width: containerWidth)
        .environment(\.layoutDirection, fixture.layoutDirection)
        .environment(\.locale, Locale(identifier: fixture.localeIdentifier))
        .environment(\.dynamicTypeSize, size)

        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        let baseDescriptor = UIFontDescriptor.preferredFontDescriptor(
            withTextStyle: .footnote,
            compatibleWith: traits
        )
        let boldDescriptor = baseDescriptor.withSymbolicTraits(.traitBold) ?? baseDescriptor
        let font = UIFont(descriptor: boldDescriptor, size: 0)

        try AccessibilityElements.read(of: view, size: viewport) { elements, root in
            let labelElement = try #require(
                elements.first(where: { $0 !== root && $0.isAccessibilityElement })
            )
            #expect(labelElement.accessibilityFrame.width > 0)
            #expect(labelElement.accessibilityFrame.width <= containerWidth + 1)
            #expect(labelElement.accessibilityFrame.height >= floor(font.lineHeight))
        }
    }

    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func categoryViewMirrorsAndFitsAllTenCellsAcrossLTRAndRTL(size: DynamicTypeSize) throws {
        let width: CGFloat = 375
        let ltrFrames = try Self.categoryCellFrames(
            direction: .leftToRight,
            localeIdentifier: "de",
            width: width,
            size: size
        )
        let rtlFrames = try Self.categoryCellFrames(
            direction: .rightToLeft,
            localeIdentifier: "ur",
            width: width,
            size: size
        )

        #expect(ltrFrames.count == 10)
        #expect(rtlFrames.count == 10)
        for frame in ltrFrames + rtlFrames {
            Self.expectFrameInsideContainer(frame, width: width)
        }
        if size.isAccessibilitySize {
            #expect(ltrFrames[1].minY >= ltrFrames[0].maxY - 1)
            #expect(rtlFrames[1].minY >= rtlFrames[0].maxY - 1)
        } else if let ltrFirst = ltrFrames.first, let rtlFirst = rtlFrames.first {
            #expect(rtlFirst.minX > ltrFirst.minX)
        }
    }

    @Test(arguments: tallScriptFixtures + [
        TallScriptFixture(localeIdentifier: "ar", sampleTitle: "", layoutDirection: .rightToLeft),
        TallScriptFixture(localeIdentifier: "he", sampleTitle: "", layoutDirection: .rightToLeft)
    ], [DynamicTypeSize.large, .accessibility5])
    func descriptionSectionClearsTallScriptsAndWrappedHeaders(
        fixture: TallScriptFixture,
        size: DynamicTypeSize
    ) throws {
        let viewport = CGSize(width: Self.phoneWidth, height: 400)
        let view = DescriptionSection(
            gallery: Self.sampleGallery(),
            galleryDetail: Self.sampleDetail(),
            navigateGalleryInfoAction: {}
        )
        .frame(width: Self.phoneWidth)
        .environment(\.layoutDirection, fixture.layoutDirection)
        .environment(\.locale, Locale(identifier: fixture.localeIdentifier))
        .environment(\.dynamicTypeSize, size)

        try HostedView.withRoot(of: view, size: viewport) { root in
            let scrollView = try #require(Self.scrollViews(in: root).first)
            #expect(scrollView.bounds.height >= 60)
            #expect(scrollView.contentSize.height <= scrollView.bounds.height + 1)

            let columns = AccessibilityElements.elements(under: root).filter({
                $0 !== root && $0.isAccessibilityElement && $0.accessibilityFrame.height > 0
            })
            #expect(columns.count >= 5)
            for column in columns {
                #expect(column.accessibilityFrame.height > 0)
                #expect(column.accessibilityFrame.width > 0)
            }
        }
    }

    @Test(arguments: dateSeekCases, [DynamicTypeSize.large, .accessibility5])
    func dateSeekPickerViewRendersSeekButtonsWithoutOverflow(
        config: DateSeekCase,
        size: DynamicTypeSize
    ) throws {
        let sceneSize = try HostedView.sceneSize()
        let olderURL = try #require(URL(string: "https://e-hentai.org/?next=2668517"))
        let newerURL = try #require(URL(string: "https://e-hentai.org/?prev=2563984"))
        let minDate = Date(timeIntervalSince1970: 1_200_000_000)
        let midDate = Date(timeIntervalSince1970: 1_500_000_000)
        let maxDate = Date(timeIntervalSince1970: 1_700_000_000)
        let navigation = DateSeekNavigation(
            directions: .both(newer: newerURL, older: olderURL),
            minimumDate: minDate,
            maximumDate: maxDate
        )

        var olderResource = LocalizedStringResource.seekOlder
        olderResource.locale = Locale(identifier: config.localeIdentifier)
        var newerResource = LocalizedStringResource.seekNewer
        newerResource.locale = Locale(identifier: config.localeIdentifier)
        let olderLabel = String(localized: olderResource)
        let newerLabel = String(localized: newerResource)

        let view = DateSeekPickerView(
            selectedDate: .constant(midDate),
            navigation: navigation,
            seekAction: { _ in }
        )
        .environment(\.layoutDirection, config.direction)
        .environment(\.locale, Locale(identifier: config.localeIdentifier))
        .environment(\.dynamicTypeSize, size)

        try AccessibilityElements.read(of: view, size: sceneSize) { elements in
            let olderButton = try #require(
                elements.first(where: {
                    $0.accessibilityTraits.contains(.button) && $0.accessibilityLabel == olderLabel
                })
            )
            let newerButton = try #require(
                elements.first(where: {
                    $0.accessibilityTraits.contains(.button) && $0.accessibilityLabel == newerLabel
                })
            )
            Self.expectFrameInsideContainer(olderButton.accessibilityFrame, width: sceneSize.width)
            Self.expectFrameInsideContainer(newerButton.accessibilityFrame, width: sceneSize.width)
            #expect(!olderButton.accessibilityFrame.intersects(newerButton.accessibilityFrame))
        }
    }

    // MARK: - Helpers

    private static func expectFrameInsideContainer(_ frame: CGRect, width: CGFloat) {
        #expect(frame.width > 0)
        #expect(frame.height > 0)
        #expect(frame.minX >= -1)
        #expect(frame.maxX <= width + 1)
    }

    private static func actionButtonFrames(
        direction: LayoutDirection,
        localeIdentifier: String,
        size: DynamicTypeSize,
        viewport: CGSize
    ) throws -> [CGRect] {
        try withIsolatedAppStorage(named: "RTLActionMirror-\(direction)-\(size)") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.appLaunchAutomationClient.current = { nil }
                $0.cookieClient = .noop
            } operation: {
                let view = ActionSection(
                    galleryDetail: Self.sampleDetail(),
                    userRating: 0,
                    showUserRating: false,
                    showUserRatingAction: {},
                    updateRatingAction: { _ in },
                    confirmRatingAction: { _ in },
                    findSimilarAction: {}
                )
                .frame(width: viewport.width)
                .environment(\.layoutDirection, direction)
                .environment(\.locale, Locale(identifier: localeIdentifier))
                .environment(\.dynamicTypeSize, size)

                return try AccessibilityElements.read(of: view, size: viewport) { elements, root in
                    elements
                        .filter({
                            $0 !== root
                                && $0.isAccessibilityElement
                                && $0.accessibilityTraits.contains(.button)
                        })
                        .map(\.accessibilityFrame)
                }
            }
        }
    }

    private static func categoryCellFrames(
        direction: LayoutDirection,
        localeIdentifier: String,
        width: CGFloat,
        size: DynamicTypeSize
    ) throws -> [CGRect] {
        let viewport = CGSize(width: width, height: 1_200)
        return try withIsolatedAppStorage(named: "RTLCategoryView-\(localeIdentifier)-\(size)") { defaults in
            try withDependencies {
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.hapticsClient = .noop
            } operation: {
                let bindings = (0..<10).map({ _ in Binding.constant(false) })
                let view = VStack {
                    CategoryView(bindings: bindings)
                }
                .padding(.horizontal)
                .frame(width: width)
                .environment(\.layoutDirection, direction)
                .environment(\.locale, Locale(identifier: localeIdentifier))
                .environment(\.dynamicTypeSize, size)

                return try AccessibilityElements.read(of: view, size: viewport) { elements, root in
                    elements
                        .filter({
                            $0 !== root
                                && $0.isAccessibilityElement
                                && $0.accessibilityTraits.contains(.button)
                        })
                        .map(\.accessibilityFrame)
                }
            }
        }
    }

    private static func scrollViews(in view: UIView) -> [UIScrollView] {
        ((view as? UIScrollView).map({ [$0] }) ?? []) + view.subviews.flatMap(scrollViews(in:))
    }

    private static func sampleGallery() -> Gallery {
        Gallery(
            gid: "4217037",
            token: "abcdef1234",
            title: "Sample Gallery Title",
            rating: 4.5,
            tags: [],
            category: .doujinshi,
            uploader: "Anonymous",
            pageCount: 114,
            postedDate: Date(timeIntervalSince1970: 1_700_000_000),
            coverURL: URL(string: "https://e-hentai.org/cover/4217037.jpg"),
            galleryURL: URL(string: "https://e-hentai.org/g/4217037/abcdef1234/")
        )
    }

    private static func sampleDetail() -> GalleryDetail {
        GalleryDetail(
            gid: "4217037",
            title: "Sample Gallery Title",
            jpnTitle: "サンプルギャラリー",
            isFavorited: true,
            visibility: .yes,
            rating: 4.5,
            userRating: 3.5,
            ratingCount: 1_919,
            category: .doujinshi,
            language: .japanese,
            uploader: "Anonymous",
            postedDate: Date(timeIntervalSince1970: 1_700_000_000),
            coverURL: URL(string: "https://e-hentai.org/cover/4217037.jpg"),
            archiveURL: URL(string: "https://e-hentai.org/archiver.php?gid=4217037&token=abcdef1234"),
            parentURL: URL(string: "https://e-hentai.org/g/4217000/1234567890/"),
            favoritedCount: 514,
            pageCount: 114,
            sizeCount: 514,
            sizeType: "MB",
            torrentCount: 101
        )
    }
}
