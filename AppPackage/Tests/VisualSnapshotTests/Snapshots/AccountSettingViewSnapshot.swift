import AppTools
import AutomationIdentifiers
import CoreGraphics
import Foundation
@testable import SettingFeature

/// The snapshot states of `AccountSettingView` (19-18).
enum AccountSettingViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "settings-account-signed-in",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1055, large: 1100, accessibility5: 2950),
                        landscape: .init(xSmall: 980, large: 1025, accessibility5: 2180)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2171),
                        landscape: .init(xSmall: 1012, large: 1058, accessibility5: 2048)
                    )
                ),
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.normal) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-over-limit",
                heights: .screen,
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.overLimit) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-ip-restricted",
                heights: .screen,
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.ipRestricted) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-error",
                heights: .screen,
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.error) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-confirmation",
                heights: .screen,
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.confirmation) },
                    interact: { window in
                        try await RevealStep.reveal(
                            .identifier(AccessibilityIdentifiers.imageLimitPurchaseButton)
                        )(window)
                        try await RevealStep.awaitDialogPlatter()(window)
                    }
                )
            ),
            // The cookies are the state: where they are below the fold, the page is scrolled to them. The page is
            // stepped through first: launches had built different rows below them and drew the page differently.
            SnapshotState(
                id: "settings-account-invalid-cookies",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1055, large: 1100, accessibility5: 2703),
                        landscape: .init(xSmall: 980, large: 1025, accessibility5: 2057)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2048),
                        landscape: .init(xSmall: 1012, large: 1058, accessibility5: 2048)
                    )
                ),
                factory: .init(
                    cookies: SettingsScenarios.withheldCookies,
                    make: { SettingsScenarios.account(confirmingLogout: false) },
                    interact: RevealStep.reveal(.label(Defaults.Cookie.ipbMemberId), measuringPage: true)
                )
            ),
            SnapshotState(
                id: "settings-account-signed-out",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 920, large: 943, accessibility5: 2245),
                        landscape: .init(xSmall: 845, large: 868, accessibility5: 1715)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1767),
                        landscape: .init(xSmall: 876, large: 900, accessibility5: 1767)
                    )
                ),
                factory: .init(signedIn: false, make: { SettingsScenarios.account(confirmingLogout: false) })
            ),
            SnapshotState(
                id: "settings-account-logout-confirmation",
                heights: .viewport(
                    reason: "19-26, owner, 2026-11-27: 「alert 組件不需要測量，所以只確認到存在 alert 就足夠」"
                ),
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.account(confirmingLogout: true) },
                    interact: { window in
                        try await RevealStep.reveal(.label(String(localized: .logout)))(window)
                        try await RevealStep.awaitDialogPlatter()(window)
                    }
                )
            )
        ]
    }
}
