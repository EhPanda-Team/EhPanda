import CoreGraphics

enum FilterRulesViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "filter-rules-filled",
                heights: .screen,
                factory: .init(make: { SettingsScenarios.filterRules(filled: true) })
            ),
            SnapshotState(
                id: "filter-rules-empty",
                heights: .screen,
                factory: .init(make: { SettingsScenarios.filterRules(filled: false) })
            )
        ]
    }
}
