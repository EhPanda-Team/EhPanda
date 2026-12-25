import CoreGraphics

enum FeedbackViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "settings-pages-feedback-details-confirmation",
                heights: .screen,
                factory: .init(
                    make: { FeedbackScenarios.feedback(.detailsConfirmation) },
                    interact: FeedbackScenarios.presentHeldDialog
                )
            ),
            SnapshotState(
                id: "settings-pages-feedback-discard-confirmation",
                heights: .screen,
                factory: .init(
                    make: { FeedbackScenarios.feedback(.discardConfirmation) },
                    interact: FeedbackScenarios.presentHeldDialog
                )
            ),
            SnapshotState(
                id: "settings-pages-feedback-empty",
                heights: .screen,
                factory: .init(make: { FeedbackScenarios.feedback(.empty) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-filled",
                heights: .screen,
                factory: .init(make: { FeedbackScenarios.feedback(.filled) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-note",
                heights: .screen,
                factory: .init(make: { FeedbackScenarios.feedback(.note) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-offline",
                heights: .screen,
                factory: .init(make: { FeedbackScenarios.feedback(.offline) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-refused",
                heights: .screen,
                factory: .init(make: { FeedbackScenarios.feedback(.refused) })
            ),
            SnapshotState(
                id: "settings-pages-feedback-sending",
                heights: .screen,
                factory: .init(
                    make: { FeedbackScenarios.feedback(.sending) },
                    still: GalleryScenarios.holdStill
                )
            )
        ]
    }
}
