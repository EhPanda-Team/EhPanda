import CoreGraphics

enum FilterRulesViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "filter-rules-filled",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1728),
                        landscape: .init(xSmall: 443, large: 476, accessibility5: 1174)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1225),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 1075)
                    )
                ),
                factory: .init(make: { SettingsScenarios.filterRules(filled: true) })
            ),
            SnapshotState(
                id: "filter-rules-empty",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1194),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 765)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
                factory: .init(make: { SettingsScenarios.filterRules(filled: false) })
            ),
            SnapshotState(
                id: "filter-rule-editor-new-tag",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1575),
                        landscape: .init(xSmall: 557, large: 595, accessibility5: 1289)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1370),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 1370)
                    )
                ),
                factory: editor(.newTag, interact: GalleryScenarios.type("other:visual"))
            ),
            SnapshotState(
                id: "filter-rule-editor-edit-keyword",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 1031),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 741)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 884)
                    )
                ),
                factory: .init(make: { SettingsScenarios.filterRuleEditor(.editKeyword) })
            ),
            SnapshotState(
                id: "filter-rule-editor-namespace",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 912),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 529)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
                factory: .init(make: { SettingsScenarios.filterRuleEditor(.namespace) })
            ),
            SnapshotState(
                id: "filter-rule-editor-uploader",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 912),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 630)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
                factory: editor(.uploader)
            ),
            SnapshotState(
                id: "filter-rule-editor-invalid-tag",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 912),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 581)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
                factory: editor(.invalidTag)
            ),
            SnapshotState(
                id: "filter-rule-editor-unknown-namespace",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 912),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 581)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
                factory: editor(.unknownNamespace)
            ),
            SnapshotState(
                id: "filter-rule-editor-duplicate",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 912),
                        landscape: .init(xSmall: 420, large: 420, accessibility5: 530)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 1210),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 834)
                    )
                ),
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
