import AppModels
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Foundation
import ImageLimitClient
import ImageLimitFeature
@testable import SettingFeature
import Sharing
import SwiftUI
import Testing
import UIKit

@MainActor
@Suite(.accessibilityRuntime)
struct AccountImageLimitAccessibilityTests {
    @Test
    func signedOutOmitsImageLimitSectionCompletely() throws {
        let elements = try Self.hostedAccountElements(
            didLogin: false,
            loadState: .idle
        )
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitSection, in: elements) == nil)
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitUsageRow, in: elements) == nil)
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitPurchaseButton, in: elements) == nil)
    }

    @Test
    func overLimitExposesRealNumbersNonColorLabelAndProgressValue() throws {
        let offer = ImageLimitPurchaseOffer(
            kind: .resetLimit,
            costGP: 5_120,
            formFieldName: "reset_imagelimit",
            formFieldValue: "Reset Quota"
        )
        let status = ImageLimitStatus(
            mode: .accountBased(used: 5_120, limit: 5_000, resetOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 25_000, credits: 12_000, creditsPerThousandGP: 200)
        )
        let elements = try Self.hostedAccountElements(
            didLogin: true,
            loadState: .loaded(status)
        )
        let usageRow = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitUsageRow, in: elements)
        )
        let value = usageRow.accessibilityValue ?? ""
        #expect(value.contains("5,120"))
        #expect(value.contains("5,000"))
        #expect(value.contains("Limit Reached"))
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitGalleryPointsRow, in: elements) != nil)
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitCreditsRow, in: elements) != nil)
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitPurchaseButton, in: elements) != nil)
    }

    @Test
    func ipBasedAndUnlimitedModesOmitQuotaNumbers() throws {
        let unrestricted = ImageLimitStatus(
            mode: .ipBased(isRestricted: false, unlockOffer: nil),
            balances: ImageLimitBalances(galleryPoints: 1_000, credits: 500)
        )
        let unrestrictedElements = try Self.hostedAccountElements(didLogin: true, loadState: .loaded(unrestricted))
        let unrestrictedRow = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitUsageRow, in: unrestrictedElements)
        )
        #expect(unrestrictedRow.accessibilityValue == "Unrestricted")

        let unlimited = ImageLimitStatus(
            mode: .unlimited,
            balances: ImageLimitBalances(galleryPoints: 1_000, credits: 500)
        )
        let unlimitedElements = try Self.hostedAccountElements(didLogin: true, loadState: .loaded(unlimited))
        let unlimitedRow = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitUsageRow, in: unlimitedElements)
        )
        #expect(unlimitedRow.accessibilityValue == "No Limit")
        let purchaseButton = Self.element(
            withIdentifier: AccessibilityIdentifiers.imageLimitPurchaseButton,
            in: unlimitedElements
        )
        #expect(purchaseButton == nil)
    }

    @Test
    func insufficientFundsDisablesButtonAndFetchFailureShowsRetryWithoutZeros() throws {
        let offer = ImageLimitPurchaseOffer(
            kind: .unlock24Hours,
            costGP: 5_000,
            formFieldName: "reset_imagelimit",
            formFieldValue: "24-Hour Unlock"
        )
        let shortStatus = ImageLimitStatus(
            mode: .ipBased(isRestricted: true, unlockOffer: offer),
            balances: ImageLimitBalances(galleryPoints: 500, credits: 0, creditsPerThousandGP: 200)
        )
        let shortElements = try Self.hostedAccountElements(didLogin: true, loadState: .loaded(shortStatus))
        let button = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitPurchaseButton, in: shortElements)
        )
        #expect(button.accessibilityTraits.contains(.notEnabled))
        #expect(
            Self.element(
                withIdentifier: AccessibilityIdentifiers.imageLimitInsufficientFundsReason,
                in: shortElements
            ) != nil
        )

        let failedElements = try Self.hostedAccountElements(didLogin: true, loadState: .failed(.networkingFailed))
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitRetryButton, in: failedElements) != nil)
        #expect(Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitUsageRow, in: failedElements) == nil)
    }

    @Test
    func accessibility5DynamicTypeLaysOutCleanly() throws {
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
        let elements = try withIsolatedAppStorage(named: "AccountImageLimitAX5") { defaults in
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
                .environment(\.dynamicTypeSize, .accessibility5)
                .environment(\.locale, Locale(identifier: "en_US"))
                return try AccessibilityElements.read(of: view, size: HostedView.sceneSize()) { $0 }
            }
        }

        let usageRow = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitUsageRow, in: elements)
        )
        let gpRow = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitGalleryPointsRow, in: elements)
        )
        let button = try #require(
            Self.element(withIdentifier: AccessibilityIdentifiers.imageLimitPurchaseButton, in: elements)
        )
        #expect(usageRow.accessibilityFrame.height > 0)
        #expect(gpRow.accessibilityFrame.height > 0)
        #expect(button.accessibilityFrame.height > 0)
    }

    private static func hostedAccountElements(
        didLogin: Bool,
        loadState: ImageLimitReducer.LoadState
    ) throws -> [NSObject] {
        let cookieClient: CookieClient = didLogin
            ? .testing(memberID: "member-1", passHash: "0123456789abcdef0123456789abcdef")
            : .testing()
        return try withIsolatedAppStorage(named: "AccountImageLimitAccessibilityTests") { defaults in
            try withDependencies {
                $0.context = .preview
                $0.defaultAppStorage = defaults
                $0.defaultInMemoryStorage = InMemoryStorage()
                $0.cookieClient = cookieClient
                $0.imageLimitClient = .noop
            } operation: {
                var state = AccountSettingReducer.State()
                state.imageLimit = ImageLimitReducer.State(loadState: loadState)
                let store = Store(initialState: state, reducer: AccountSettingReducer.init)
                let view = NavigationStack {
                    AccountSettingView(store: store)
                }
                .environment(\.locale, Locale(identifier: "en_US"))
                return try AccessibilityElements.read(of: view, size: HostedView.sceneSize()) { $0 }
            }
        }
    }

    private static func element(withIdentifier identifier: String, in elements: [NSObject]) -> NSObject? {
        elements.first(where: { AccessibilityElements.identifier(of: $0) == identifier })
    }
}
