import CoreGraphics

/// The snapshot states of `ImageSearchView` (29-05).
enum ImageSearchViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "image-search-initial",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1746),
                        landscape: .init(xSmall: 542, large: 558, accessibility5: 1008)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1313),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 1313)
                    )
                ),
                factory: .init(make: { LibraryScenarios.imageSearch(.initial) })
            ),
            SnapshotState(
                id: "image-search-selected",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1896),
                        landscape: .init(xSmall: 659, large: 678, accessibility5: 1158)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1463),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 1463)
                    )
                ),
                factory: .init(make: { LibraryScenarios.imageSearch(.selected) })
            ),
            SnapshotState(
                id: "image-search-uploading",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 2096),
                        landscape: .init(xSmall: 696, large: 718, accessibility5: 1300)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1604),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 1604)
                    )
                ),
                factory: .init(make: { LibraryScenarios.imageSearch(.uploading) })
            ),
            SnapshotState(
                id: "image-search-error-exact-refused",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 1010, large: 1083, accessibility5: 3504),
                        landscape: .init(xSmall: 856, large: 894, accessibility5: 1942)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2600),
                        landscape: .init(xSmall: 916, large: 980, accessibility5: 2600)
                    )
                ),
                factory: .init(make: { LibraryScenarios.imageSearch(.errorExactRefused) })
            ),
            SnapshotState(
                id: "image-search-error-rate-limited",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 939, accessibility5: 2636),
                        landscape: .init(xSmall: 764, large: 810, accessibility5: 1616)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1967),
                        landscape: .init(xSmall: 834, large: 855, accessibility5: 1967)
                    )
                ),
                factory: .init(make: { LibraryScenarios.imageSearch(.errorRateLimited) })
            )
        ]
    }
}
