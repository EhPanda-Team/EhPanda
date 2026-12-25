import AppModels
import CoreGraphics

/// The snapshot states of `HomeView` (19-18).
enum HomeViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "home-populated",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1704, large: 1743, accessibility5: 3925),
                        landscape: .init(xSmall: 1648, large: 1712, accessibility5: 3299)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1800, large: 1846, accessibility5: 3494),
                        landscape: .init(xSmall: 1792, large: 1844, accessibility5: 3494)
                    )
                ),
                factory: .init(make: { TracerScenarios.home() }, prepare: TracerScenarios.cacheHomeArtwork)
            ),
            SnapshotState(
                id: "home-loading",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 934, accessibility5: 2272),
                        landscape: .init(xSmall: 1259, large: 1302, accessibility5: 2721)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1273, large: 1298, accessibility5: 2624),
                        landscape: .init(xSmall: 856, large: 888, accessibility5: 1818)
                    )
                ),
                factory: .init(
                    make: { BrowsingScenarios.home(loading: .loading) }, still: BrowsingScenarios.freezeIndicators
                )
            ),
            SnapshotState(
                id: "home-error",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 934, accessibility5: 2272),
                        landscape: .init(xSmall: 1259, large: 1302, accessibility5: 2721)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1273, large: 1298, accessibility5: 2624),
                        landscape: .init(xSmall: 856, large: 888, accessibility5: 1818)
                    )
                ),
                factory: .init(make: { BrowsingScenarios.home(loading: .failed(.networkingFailed)) })
            ),
            SnapshotState(
                id: "home-filtered-empty",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1721),
                        landscape: .init(xSmall: 515, large: 564, accessibility5: 1361)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1264),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 1206)
                    )
                ),
                factory: .init(make: { BrowsingScenarios.homeFilteredEmpty() })
            )
        ]
    }
}
