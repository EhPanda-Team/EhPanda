import CoreGraphics
@testable import SettingFeature

/// The snapshot states of `LaboratorySettingView` (19-18).
enum LaboratorySettingViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "settings-pages-laboratory",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1817),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 941)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
                factory: .init(make: { SettingsScenarios.settings([.laboratory(.init())]) })
            )
        ]
    }
}
