import CoreGraphics

/// The snapshot states of `ImageSearchView` (29-05).
enum ImageSearchViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "image-search-initial",
                heights: .screen,
                factory: .init(make: { LibraryScenarios.imageSearch(.initial) })
            ),
            SnapshotState(
                id: "image-search-selected",
                heights: .screen,
                factory: .init(make: { LibraryScenarios.imageSearch(.selected) })
            ),
            SnapshotState(
                id: "image-search-uploading",
                heights: .screen,
                factory: .init(make: { LibraryScenarios.imageSearch(.uploading) })
            ),
            SnapshotState(
                id: "image-search-error-exact-refused",
                heights: .screen,
                factory: .init(make: { LibraryScenarios.imageSearch(.errorExactRefused) })
            ),
            SnapshotState(
                id: "image-search-error-rate-limited",
                heights: .screen,
                factory: .init(make: { LibraryScenarios.imageSearch(.errorRateLimited) })
            )
        ]
    }
}
