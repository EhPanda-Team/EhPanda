import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Foundation
import ImageLimitClient
@testable import ImageLimitFeature
@testable import ReadingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct ReaderImageLimitAccessibilityTests {
    private static let gallery = Gallery(
        gid: "42",
        token: "abc123",
        title: "Reader Limit Fixture",
        rating: 4.5,
        tags: [],
        category: .doujinshi,
        pageCount: 24,
        postedDate: Date(timeIntervalSince1970: 0),
        coverURL: nil,
        galleryURL: URL(string: "https://e-hentai.org/g/42/abc123/")
    )

    @Test
    func readerImageLimitViewRendersAllFiveStatesAndAX5Cleanly() throws {
        let resetOffer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let affordableStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: resetOffer),
            balances: ImageLimitBalances(galleryPoints: 25_000, credits: 1_000, creditsPerThousandGP: 200)
        )
        let shortStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: resetOffer),
            balances: ImageLimitBalances(galleryPoints: 500, credits: 0, creditsPerThousandGP: 200)
        )
        let unlimitedStatus = ImageLimitStatus(
            mode: .unlimited,
            balances: ImageLimitBalances(galleryPoints: 10_000, credits: 500)
        )

        // 1. Signed in, affordable (default + AX5).
        for dynamicType in [DynamicTypeSize.large, .accessibility5] {
            let elements = try Self.hostedReaderLimitElements(
                isSignedIn: true,
                loadState: .loaded(affordableStatus),
                dynamicTypeSize: dynamicType
            )
            let purchaseButton = try #require(
                Self.element(withIdentifier: AccessibilityIdentifiers.readerImageLimitPurchaseButton, in: elements)
            )
            #expect(!purchaseButton.accessibilityTraits.contains(.notEnabled))
            #expect(purchaseButton.accessibilityFrame.height > 0)
            #expect(
                Self.element(
                    withIdentifier: AccessibilityIdentifiers.readerImageLimitReloadButton,
                    in: elements
                ) != nil
            )
        }

        // 2. Signed in, checking mode.
        let checkingElements = try Self.hostedReaderLimitElements(isSignedIn: true, loadState: .loading)
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitReloadButton,
                in: checkingElements
            ) != nil
        )
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitPurchaseButton,
                in: checkingElements
            ) == nil
        )

        // 3. Signed in, insufficient funds.
        let shortElements = try Self.hostedReaderLimitElements(
            isSignedIn: true,
            loadState: .loaded(shortStatus)
        )
        let disabledPurchase = try #require(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitPurchaseButton,
                in: shortElements
            )
        )
        #expect(disabledPurchase.accessibilityTraits.contains(.notEnabled))
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.imageLimitInsufficientFundsReason,
                in: shortElements
            ) != nil
        )

        // 4. Signed in, unlimited/unavailable.
        let unlimitedElements = try Self.hostedReaderLimitElements(
            isSignedIn: true,
            loadState: .loaded(unlimitedStatus)
        )
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitPurchaseButton,
                in: unlimitedElements
            ) == nil
        )
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitReloadButton,
                in: unlimitedElements
            ) != nil
        )

        // 5. Signed out.
        let signedOutElements = try Self.hostedReaderLimitElements(isSignedIn: false, loadState: .idle)
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitPurchaseButton,
                in: signedOutElements
            ) == nil
        )
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.readerImageLimitReloadButton,
                in: signedOutElements
            ) != nil
        )
    }

    @Test
    func readerPagesAccessibilityExposesResetActionOnlyWhenEligible() throws {
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let affordableStatus = ImageLimitStatus(
            mode: .accountBased(used: 5_000, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 20_000, credits: 0, creditsPerThousandGP: 200)
        )

        let eligibleActions = try Self.readerAccessibilityActions(
            didLogin: true,
            loadState: .loaded(affordableStatus)
        )
        #expect(eligibleActions.contains("Reset Image Limit"))
        #expect(eligibleActions.contains("Reload page 4"))

        let signedOutActions = try Self.readerAccessibilityActions(
            didLogin: false,
            loadState: .loaded(affordableStatus)
        )
        #expect(!signedOutActions.contains("Reset Image Limit"))
        #expect(signedOutActions.contains("Reload page 4"))

        let unlimitedActions = try Self.readerAccessibilityActions(
            didLogin: true,
            loadState: .loaded(
                ImageLimitStatus(
                    mode: .unlimited,
                    balances: ImageLimitBalances(galleryPoints: 20_000, credits: 0)
                )
            )
        )
        #expect(!unlimitedActions.contains("Reset Image Limit"))
    }

    private static func hostedReaderLimitElements(
        isSignedIn: Bool,
        loadState: ImageLimitReducer.LoadState,
        dynamicTypeSize: DynamicTypeSize = .large
    ) throws -> [NSObject] {
        try withIsolatedAppStorage(named: "ReaderImageLimitAccessibilityTests") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.imageLimitClient = .noop
            } operation: {
                let store = Store(
                    initialState: ImageLimitReducer.State(loadState: loadState),
                    reducer: ImageLimitReducer.init
                )
                let view = ReaderImageLimitView(
                    pageNumber: 4,
                    isSignedIn: isSignedIn,
                    store: store,
                    onPurchaseTapped: {},
                    onReloadTapped: {}
                )
                .environment(\.dynamicTypeSize, dynamicTypeSize)
                .environment(\.locale, Locale(identifier: "en_US"))
                return try AccessibilityElements.read(of: view, size: HostedView.sceneSize()) { $0 }
            }
        }
    }

    private static func readerAccessibilityActions(
        didLogin: Bool,
        loadState: ImageLimitReducer.LoadState
    ) throws -> [String] {
        let cookieClient: CookieClient = didLogin
            ? .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef")
            : .testing()
        return try withIsolatedAppStorage(named: "ReaderPagesAccessibilityActions") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = cookieClient
                $0.imageLimitClient = .noop
            } operation: {
                var state = ReadingReducer.State(gallery: Self.gallery)
                state.readingProgress = 4
                state.imageURLLoadingStates[4] = .failed(.imageLimitReached)
                state.imageLimit = ImageLimitReducer.State(loadState: loadState)
                let store = Store(initialState: state, reducer: ReadingReducer.init)
                let view = Color.clear
                    .modifier(
                        ReaderPagesAccessibility(
                            store: store,
                            page: 4,
                            isLandscape: false,
                            isSignedIn: didLogin,
                            turnPage: { _ in }
                        )
                    )
                    .environment(\.locale, Locale(identifier: "en_US"))
                return try AccessibilityElements.read(of: view, size: HostedView.sceneSize()) { elements in
                    let pageElement = try #require(
                        Self.element(withIdentifier: AccessibilityIdentifiers.readingPages, in: elements)
                    )
                    let actions = try AccessibilityElements.voiceOverCustomActions(of: pageElement)
                    return actions.map(\.name)
                }
            }
        }
    }

    private static func element(withIdentifier identifier: String, in elements: [NSObject]) -> NSObject? {
        elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier })
    }
}
