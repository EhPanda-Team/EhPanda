import Foundation
@testable import GalleryFeature

/// The snapshot states of `PostCommentView` (19-18).
enum PostCommentViewSnapshot: SnapshotProvider {
    @MainActor
    static var states: [SnapshotState] {
        [
            SnapshotState(
                id: "comments-posting-warning",
                heights: .viewport(
                    reason: "19-26, owner, 2026-11-27: 「alert 組件不需要測量，所以只確認到存在 alert 就足夠」"
                ),
                factory: .init(
                    make: { try GalleryScenarios.comments(.postingWarning) },
                    still: GalleryScenarios.holdStillOverKeyboard,
                    interact: { window in
                        try await RevealStep.reveal(.label(String(localized: .accessibilityComment)))(window)
                        try await RevealStep.awaitDialogPlatter()(window)
                        try await BrowsingScenarios.waitForRest(window)
                        try await BrowsingScenarios.stopCaretBlink(in: window)
                        try await GalleryScenarios.holdStill(window)
                    }
                )
            )
        ]
    }
}
