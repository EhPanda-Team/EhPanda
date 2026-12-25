import CoreGraphics
@testable import SettingFeature

/// The snapshot states of `AboutView` (19-18).
enum AboutViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "settings-pages-about",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1799, large: 1893, accessibility5: 4321),
                        landscape: .init(xSmall: 1683, large: 1778, accessibility5: 3181)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1759, large: 1854, accessibility5: 3227),
                        landscape: .init(xSmall: 1759, large: 1854, accessibility5: 3165)
                    )
                ),
                factory: .init(make: { SettingsScenarios.settings([.about(SettingsScenarios.aboutState)]) })
            ),
            SnapshotState(
                id: "settings-pages-about-feedback",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1873, large: 1973, accessibility5: 4755),
                        landscape: .init(xSmall: 1743, large: 1841, accessibility5: 3415)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1805, large: 1917, accessibility5: 3462),
                        landscape: .init(xSmall: 1805, large: 1901, accessibility5: 3350)
                    )
                ),
                factory: .init(make: { FeedbackScenarios.about() })
            )
        ]
    }
}
