import VisualSnapshotSupport
import XCTest

final class FeedbackSnapshotTests: SnapshotMatrixCase {
    @MainActor func testAboutFeedback() async throws {
        try await capture(scenario: "settings-pages-about-feedback")
    }

    @MainActor func testDetailsConfirmation() async throws {
        try await capture(scenario: "settings-pages-feedback-details-confirmation")
    }

    @MainActor func testDiscardConfirmation() async throws {
        try await capture(scenario: "settings-pages-feedback-discard-confirmation")
    }

    @MainActor func testEmpty() async throws {
        try await capture(scenario: "settings-pages-feedback-empty")
    }

    @MainActor func testFilled() async throws {
        try await capture(scenario: "settings-pages-feedback-filled")
    }

    @MainActor func testNote() async throws {
        try await capture(scenario: "settings-pages-feedback-note")
    }

    @MainActor func testOffline() async throws {
        try await capture(scenario: "settings-pages-feedback-offline")
    }

    @MainActor func testRefused() async throws {
        try await capture(scenario: "settings-pages-feedback-refused")
    }

    @MainActor func testSending() async throws {
        try await capture(scenario: "settings-pages-feedback-sending")
    }
}
