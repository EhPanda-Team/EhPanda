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

    @MainActor
    @Test
    func editingAndCancelingManageInlineComposerState() async {
        var state = CommentsReducer.State(galleryURL: .mock)
        state.toast = .loading()
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.fetchEditableCommentDone(commentID: "42", result: .success("existing text"))) {
            $0.toast = nil
            $0.editingCommentID = "42"
            $0.commentContent = "existing text"
            $0.postCommentFocused = true
        }

        await store.send(.cancelEditing) {
            $0.editingCommentID = nil
            $0.commentContent = ""
        }
    }

    // Edit populates the inline composer with the comment's source from the site, BBCode included.
    @MainActor
    @Test
    func editingPopulatesTheInlineComposerWithTheSitesSource() async {
        var state = CommentsReducer.State(galleryURL: .mock)
        state.toast = .loading()
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }
        let source = "[b]bold text[/b] and [url=https://example.com]a link[/url]"

        await store.send(.fetchEditableCommentDone(commentID: "42", result: .success(source))) {
            $0.toast = nil
            $0.editingCommentID = "42"
            $0.commentContent = source
            $0.postCommentFocused = true
        }
    }

    // Without the source the inline composer stays empty: the rendered text has lost the BBCode.
    @MainActor
    @Test
    func editingWithoutTheSourceKeepsTheComposerEmpty() async {
        var state = CommentsReducer.State(galleryURL: .mock)
        state.toast = .loading()
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.fetchEditableCommentDone(commentID: "42", result: .failure(.networkingFailed))) {
            $0.toast = .error()
        }
        #expect(store.state.editingCommentID == nil)
        #expect(store.state.commentContent.isEmpty)
        #expect(!store.state.postCommentFocused)
    }

    @MainActor
    @Test
    func postingSuccessClearsDraftEditingIDAndFocus() async throws {
        let galleryURL = try #require(URL(string: "ehpanda-test://e-hentai.org/g/42/abc123/"))
        var initialState = CommentsReducer.State(gid: "42", galleryURL: galleryURL)
        initialState.commentContent = "Thanks for the upload!"
        initialState.editingCommentID = "7"
        initialState.postCommentFocused = true
        initialState.isPostingComment = true
        let store = TestStore(initialState: initialState, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.performCommentActionDone(.success(()))) {
            $0.isPostingComment = false
            $0.commentContent = ""
            $0.editingCommentID = nil
            $0.postCommentFocused = false
        }
        await store.receive(\.delegate, .performedCommentAction("42"))
    }

    @MainActor
    @Test
    func postingFailureKeepsDraftAndEditingIDForRetry() async throws {
        let galleryURL = try #require(URL(string: "ehpanda-test://e-hentai.org/g/42/abc123/"))
        var initialState = CommentsReducer.State(galleryURL: galleryURL)
        initialState.commentContent = "Thanks for the upload!"
        initialState.editingCommentID = "7"
        let store = TestStore(initialState: initialState, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.postTapped)
        await store.receive(\.postComment) {
            $0.isPostingComment = true
        }
        await store.receive(\.performCommentActionDone, timeout: .seconds(10)) {
            $0.isPostingComment = false
            $0.toast = .error()
        }
        #expect(store.state.commentContent == "Thanks for the upload!")
        #expect(store.state.editingCommentID == "7")
    }

    @MainActor
    @Test
    func blankDraftIsNotPosted() async {
        var initialState = CommentsReducer.State(galleryURL: .mock)
        initialState.commentContent = "   \n  "
        let store = TestStore(initialState: initialState, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.postTapped)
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
