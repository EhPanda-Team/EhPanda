import AnalyticsClient
import AppComponents
import AppModels
import ComposableArchitecture
import CookieClient
import Foundation
@testable import GalleryFeature
import HapticsClient
import Testing
import TestingSupport

@Suite(.isolatedAppStorage)
struct CommentsEditParityTests {
    @Test
    func ownEditableCommentPopulatesEditActionAndLeavesModerationItemsEmpty() throws {
        let galleryURL = try #require(URL(string: "https://e-hentai.org/g/2758456/abcdef0123/"))
        let moderation = CommentModerationReducer.State(galleryURL: galleryURL)
        let ownComment = GalleryComment(
            votedUp: false, votedDown: false, votable: false, editable: true,
            score: "+42", author: "Me", authorMemberID: "1001",
            contents: [.init(type: .plainText, text: "My comment")],
            commentID: "77", commentDate: Date(timeIntervalSince1970: 0)
        )
        var didInvokeEdit = false

        let actions = moderation
            .actions(for: ownComment, on: .list, didLogin: true, displayName: "Me") { _ in }
            .voting(on: ownComment, didLogin: true) { _ in }
            .editing(isEditable: ownComment.editable) { didInvokeEdit = true }

        #expect(actions.items.isEmpty)
        #expect(!actions.isEmpty)
        #expect(actions.vote?.slots.map(\.isEnabled) == [false, false])
        #expect(actions.editAction != nil)
        actions.editAction?()
        #expect(didInvokeEdit)
    }

    @Test
    func nonEditableCommentLeavesEditActionNil() throws {
        let galleryURL = try #require(URL(string: "https://e-hentai.org/g/2758456/abcdef0123/"))
        let moderation = CommentModerationReducer.State(galleryURL: galleryURL)
        let otherComment = GalleryComment(
            votedUp: false, votedDown: false, votable: true, editable: false,
            score: "+27", author: "ArmyArmyFruit", authorMemberID: "2002",
            contents: [.init(type: .plainText, text: "Nice upload")],
            commentID: "88", commentDate: Date(timeIntervalSince1970: 0)
        )

        let actions = moderation
            .actions(for: otherComment, on: .list, didLogin: true, displayName: "Me") { _ in }
            .voting(on: otherComment, didLogin: true) { _ in }
            .editing(isEditable: otherComment.editable) {}

        #expect(actions.editAction == nil)
        #expect(actions.items == [.report, .block])
        #expect(CommentModerationActions.none.editing(isEditable: false, perform: {}).isEmpty)
    }

    @MainActor
    @Test
    func editFetchPopulatesInlineComposerAndCancelEditingClearsIt() async {
        var state = CommentsReducer.State(gid: "2758456", galleryURL: .mock)
        state.toast = .loading()
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.fetchEditableCommentDone(commentID: "77", result: .success("Updated BBCode"))) {
            $0.toast = nil
            $0.editingCommentID = "77"
            $0.commentContent = "Updated BBCode"
            $0.postCommentFocused = true
        }

        await store.send(.cancelEditing) {
            $0.editingCommentID = nil
            $0.commentContent = ""
        }
    }

    @MainActor
    @Test
    func editTappedWithoutSessionCookiesSetsErrorToast() async {
        let state = CommentsReducer.State(gid: "2758456", galleryURL: .mock)
        let store = TestStore(initialState: state, reducer: CommentsReducer.init) {
            $0.analyticsClient = .noop
            $0.cookieClient = .noop
            $0.hapticsClient = .noop
        }

        await store.send(.editTapped(commentID: "77")) {
            $0.toast = .error()
        }
    }
}
