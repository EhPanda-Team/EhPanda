import AnalyticsClient
import AppComponents
import AppModels
import ComposableArchitecture
import Foundation
@testable import GalleryFeature
import HapticsClient
import Testing
import TestingSupport

// @MainActor sits on members, never on this type: TCA's `TestStore.init` and `.state` are
// main-actor-isolated, so every store-driving case needs it. Annotating the type instead would
// make the suite's protocol conformances main-actor-isolated too (see 11-22-SUMMARY.md).
// Any case left unannotated is deliberately free to run off the main actor.
@Suite(.isolatedAppStorage)
struct CommentsReducerTests {
    @MainActor
    @Test
    func galleryFetchFailureReplacesLoadingToastWithoutFollowUpAction() async throws {
        let url = try #require(URL(string: "https://e-hentai.org/g/123/abcdef0123/"))
        var initialState = CommentsReducer.State(galleryURL: .mock)
        initialState.toast = .loading()
        let store = TestStore(
            initialState: initialState,
            reducer: CommentsReducer.init,
            withDependencies: { $0.analyticsClient = .noop }
        )

        await store.send(.fetchGalleryDone(url: url, result: .failure(.networkingFailed))) {
            $0.toast = .error()
        }
        await store.finish()
    }

    // Regression: editing a comment then opening a new one used to leak the edited text, because the
    // compose state was reset only on dismiss (which a swipe-down never triggers). The reset now
    // happens on present, so a fresh compose always starts empty regardless of how the sheet closed.
    @MainActor
    @Test
    func presentingPostCommentResetsStaleComposeState() async {
        let store = TestStore(
            initialState: CommentsReducer.State(galleryURL: .mock),
            reducer: CommentsReducer.init
        ) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        // Editing carries the prefill through the present action.
        await store.send(.presentPostComment(commentID: "42", content: "existing text")) {
            $0.commentContent = "existing text"
            $0.destination = .postComment("42")
        }

        // Presenting also focuses the editor once the sheet has animated in — the reducer-side
        // replacement for the editor's former `onAppear`.
        await store.receive(\.setPostCommentFocused, timeout: .seconds(2)) {
            $0.postCommentFocused = true
        }

        // Dismissing (Cancel or swipe-down) intentionally leaves the compose state untouched.
        await store.send(.destination(.dismiss)) {
            $0.destination = nil
        }

        // Opening a new comment clears the stale text and focus on present.
        await store.send(.presentPostComment(commentID: "")) {
            $0.commentContent = ""
            $0.postCommentFocused = false
            $0.destination = .postComment("")
        }
        await store.receive(\.setPostCommentFocused, timeout: .seconds(2)) {
            $0.postCommentFocused = true
        }
    }

    // Edit opens the editor with the comment's source from the site, BBCode included, so saving keeps the formatting.
    @MainActor
    @Test
    func editingOpensTheEditorWithTheSitesSource() async {
        var state = CommentsReducer.State(galleryURL: .mock)
        state.toast = .loading()
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }
        let source = "[b]bold text[/b] and [url=https://example.com]a link[/url]"

        await store.send(.fetchEditableCommentDone(commentID: "42", result: .success(source))) {
            $0.toast = nil
        }
        await store.receive(\.presentPostComment) {
            $0.commentContent = source
            $0.destination = .postComment("42")
        }
        await store.receive(\.setPostCommentFocused, timeout: .seconds(2)) {
            $0.postCommentFocused = true
        }
    }

    // Without the source the editor stays shut: the rendered text has lost the BBCode, and saving it would strip the
    // comment's formatting.
    @MainActor
    @Test
    func editingWithoutTheSourceKeepsTheEditorShut() async {
        var state = CommentsReducer.State(galleryURL: .mock)
        state.toast = .loading()
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.fetchEditableCommentDone(commentID: "42", result: .failure(.networkingFailed))) {
            $0.toast = .error()
        }
    }

    // The editor's Post closes the editor from the reducer, after the request, rather than from the view (P-8):
    // with the bundled filter list, an ordinary comment posts and closes exactly as before.
    @MainActor
    @Test
    func postClosesTheEditorAfterSending() async throws {
        let galleryURL = try #require(URL(string: "ehpanda-test://e-hentai.org/g/42/abc123/"))
        var initialState = CommentsReducer.State(galleryURL: galleryURL)
        initialState.destination = .postComment("")
        initialState.commentContent = "Thanks for the upload!"
        let store = TestStore(initialState: initialState, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.postTapped)
        await store.receive(\.postComment)
        await store.receive(\.destination.dismiss) {
            $0.destination = nil
        }
        await store.receive(\.performCommentActionDone, timeout: .seconds(10))
        #expect(store.state.commentContent == "Thanks for the upload!")
    }

    // The moderation delegate presents the Report form as the screen's destination (18.1 D-01), on ExHentai as on
    // E-Hentai; the form's own dismiss (Done after sending) clears it.
    @MainActor
    @Test
    func theReportFormIsTheScreensDestinationAndItsDismissClearsIt() async throws {
        let galleryURL = try #require(URL(string: "https://exhentai.org/g/42/abc123/"))
        let comment = GalleryComment(
            votedUp: false, votedDown: false, votable: true, editable: false,
            author: "someone", authorMemberID: "12", contents: [], commentID: "1",
            commentDate: Date(timeIntervalSince1970: 0)
        )
        var form = try #require(ReportFormReducer.State(comment: comment, galleryURL: galleryURL))
        form.phase = .sent
        let initialState = CommentsReducer.State(galleryURL: galleryURL)
        let store = TestStore(initialState: initialState, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.moderation(.delegate(.openReportForm(form)))) {
            $0.destination = .reportForm(form)
        }
        // Presenting asks the form to load; a form that is already sent reads nothing.
        await store.receive(\.destination.presented.reportForm.task)
        #expect(form.site == "ExHentai")
        await store.send(.destination(.presented(.reportForm(.primaryTapped))))
        await store.receive(\.destination.dismiss) {
            $0.destination = nil
        }
    }
}
