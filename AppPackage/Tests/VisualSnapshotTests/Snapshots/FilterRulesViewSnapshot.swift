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
            ),
            SnapshotState(
                id: "filter-rule-editor-new-tag",
                heights: .screen,
                factory: editor(.newTag, interact: GalleryScenarios.type("other:visual"))
            ),
            SnapshotState(
                id: "filter-rule-editor-edit-keyword",
                heights: .screen,
                factory: .init(make: { SettingsScenarios.filterRuleEditor(.editKeyword) })
            ),
            SnapshotState(
                id: "filter-rule-editor-namespace",
                heights: .screen,
                factory: .init(make: { SettingsScenarios.filterRuleEditor(.namespace) })
            ),
            SnapshotState(
                id: "filter-rule-editor-uploader",
                heights: .screen,
                factory: editor(.uploader)
            ),
            SnapshotState(
                id: "filter-rule-editor-invalid-tag",
                heights: .screen,
                factory: editor(.invalidTag)
            ),
            SnapshotState(
                id: "filter-rule-editor-unknown-namespace",
                heights: .screen,
                factory: editor(.unknownNamespace)
            ),
            SnapshotState(
                id: "filter-rule-editor-duplicate",
                heights: .screen,
                factory: editor(.duplicate)
            )
        ]
    }

    @MainActor
    private static func editor(
        _ editorState: SettingsScenarios.FilterRuleEditorState, interact: ScenarioFactory.Interact? = nil
    ) -> ScenarioFactory {
        ScenarioFactory(
            make: { SettingsScenarios.filterRuleEditor(editorState) },
            still: GalleryScenarios.holdFocusWithoutKeyboard, interact: interact
        )
    }
}
