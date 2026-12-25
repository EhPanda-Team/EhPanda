import CoreGraphics

enum FeedbackViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "settings-pages-feedback-details-confirmation",
                heights: .viewport(
                    reason: "19-26, owner, 2026-11-27: 「alert 組件不需要測量，所以只確認到存在 alert 就足夠」"
                ),
                factory: .init(
                    make: { FeedbackScenarios.feedback(.detailsConfirmation) },
                    interact: FeedbackScenarios.presentHeldDialog
                )
            ),
            SnapshotState(
                id: "settings-pages-feedback-discard-confirmation",
                heights: .viewport(
                    reason: "19-26, owner, 2026-11-27: 「alert 組件不需要測量，所以只確認到存在 alert 就足夠」"
                ),
                factory: .init(
                    make: { FeedbackScenarios.feedback(.discardConfirmation) },
                    interact: FeedbackScenarios.presentHeldDialog
                )
            ),
            SnapshotState(
                id: "settings-pages-feedback-empty",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 2626),
                        landscape: .init(xSmall: 689, large: 731, accessibility5: 1840)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2044),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 2044)
                    )
                ),
                factory: .init(make: { FeedbackScenarios.feedback(.empty) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-filled",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 2626),
                        landscape: .init(xSmall: 689, large: 731, accessibility5: 1840)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2044),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 2044)
                    )
                ),
                factory: .init(make: { FeedbackScenarios.feedback(.filled) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-note",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 3565, large: 4044, accessibility5: 21032),
                        landscape: .init(xSmall: 3477, large: 3954, accessibility5: 11080)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 3508, large: 3986, accessibility5: 11285),
                        landscape: .init(xSmall: 3508, large: 3986, accessibility5: 11285)
                    )
                ),
                factory: .init(make: { FeedbackScenarios.feedback(.note) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-offline",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 929, large: 1008, accessibility5: 3547),
                        landscape: .init(xSmall: 821, large: 874, accessibility5: 2289)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2729),
                        landscape: .init(xSmall: 854, large: 925, accessibility5: 2729)
                    )
                ),
                factory: .init(make: { FeedbackScenarios.feedback(.offline) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-refused",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 929, large: 988, accessibility5: 3431),
                        landscape: .init(xSmall: 807, large: 876, accessibility5: 2289)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2613),
                        landscape: .init(xSmall: 854, large: 908, accessibility5: 2613)
                    )
                ),
                factory: .init(make: { FeedbackScenarios.feedback(.refused) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-sending",
                heights: .committed(
                    iphone: .init(
                        portrait: .init(xSmall: 912, large: 912, accessibility5: 2626),
                        landscape: .init(xSmall: 690, large: 731, accessibility5: 1840)
                    ),
                    ipad: .init(
                        portrait: .init(xSmall: 1210, large: 1210, accessibility5: 2044),
                        landscape: .init(xSmall: 834, large: 834, accessibility5: 2044)
                    )
                ),
                factory: .init(
                    make: { FeedbackScenarios.feedback(.sending) },
                    still: GalleryScenarios.holdStill
                )
            )
        ]
    }
}
