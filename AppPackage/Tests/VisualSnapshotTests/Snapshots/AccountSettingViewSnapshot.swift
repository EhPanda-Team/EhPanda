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
                        portrait: .init(xSmall: 1316, large: 1378, accessibility5: 3824),
                        landscape: .init(xSmall: 1241, large: 1303, accessibility5: 2868)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1274, large: 1336, accessibility5: 2860),
                        landscape: .init(xSmall: 1274, large: 1336, accessibility5: 2737)
                    )
                ),
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.normal) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-over-limit",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1340, large: 1404, accessibility5: 3937),
                        landscape: .init(xSmall: 1265, large: 1329, accessibility5: 2935)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1297, large: 1363, accessibility5: 2927),
                        landscape: .init(xSmall: 1297, large: 1363, accessibility5: 2804)
                    )
                ),
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.overLimit) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-ip-restricted",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1340, large: 1406, accessibility5: 4430),
                        landscape: .init(xSmall: 1251, large: 1315, accessibility5: 3038)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1281, large: 1346, accessibility5: 3030),
                        landscape: .init(xSmall: 1275, large: 1338, accessibility5: 2807)
                    )
                ),
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.ipRestricted) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-error",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1184, large: 1256, accessibility5: 3587),
                        landscape: .init(xSmall: 1109, large: 1164, accessibility5: 2507)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2499),
                        landscape: .init(xSmall: 1141, large: 1197, accessibility5: 2314)
                    )
                ),
                factory: .init(
                    cookies: SettingsScenarios.memberCookies,
                    make: { SettingsScenarios.accountImageLimit(.error) }
                )
            ),
            SnapshotState(
                id: "settings-account-image-limit-confirmation",
                heights: .viewport(
                    reason: "19-26, owner, 2026-11-27: 「alert 組件不需要測量，所以只確認到存在 alert 就足夠」"
                ),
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
                        portrait: .init(xSmall: 1257, large: 1315, accessibility5: 3467),
                        landscape: .init(xSmall: 1182, large: 1240, accessibility5: 2573)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1215, large: 1273, accessibility5: 2564),
                        landscape: .init(xSmall: 1215, large: 1273, accessibility5: 2564)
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
