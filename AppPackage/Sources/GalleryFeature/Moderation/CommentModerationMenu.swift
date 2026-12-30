import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

/// One moderation item of a comment (UI-SPEC C-4, C-8).
enum CommentModerationItem: Hashable, Sendable {
    case report
    case block
    case unblock
    /// Collapses a revealed comment again; the Detail strip's card offers it here, having no room for a Hide pill.
    case hide
}

/// Where a comment is shown, which decides whether a revealed comment's Hide is a menu item.
enum CommentModerationSurface: Sendable {
    /// The comments list; a revealed comment has its own Hide pill (C-7).
    case list
    /// The Detail strip's card (C-8).
    case card
}

/// Where a comment's poster stands with the block list (owner decision: blocks match the member ID).
enum CommentBlockStatus: Sendable {
    /// The poster's member ID is blocked.
    case blocked
    /// The poster has a member ID that is not blocked, so Block can add it.
    case notBlocked
    /// The comment carries no member ID: there is nothing stable to block by, and it is never blocked.
    case noMemberID
}

/// The items of a comment's moderation menu, from one source for every entry point: the `…` `Menu` of the comments
/// list, the `.contextMenu` of a list cell or a Detail strip card, and the `accessibilityActions` of the cell's
/// combined element (C-4; a context menu alone is not a VoiceOver source here, research §5.5).
enum CommentModerationMenu {
    /// - The signed-in user's own comment has none (A-10); the vote row, which `CommentModerationActions.voting` adds,
    ///   is then the whole menu.
    /// - A collapsed comment (blocked, not revealed) has none: it shows only the collapsed row or card (C-6, C-8).
    /// - Otherwise Report then Block, or Report then Unblock when the author is blocked and the comment revealed.
    ///   Report is left out when the gallery has no report page, as there would be nowhere to go (lead decision).
    ///   Block is left out when the comment carries no member ID, as there is nothing stable to block by (lead
    /// decision, owner decision); such a comment is never blocked, so it never needs Unblock either.
    /// - A revealed card adds Hide as the third item (C-8).
    static func items(
        for surface: CommentModerationSurface,
        blockStatus: CommentBlockStatus, isRevealed: Bool, isOwn: Bool, hasReportTarget: Bool
    ) -> [CommentModerationItem] {
        let isBlocked = blockStatus == .blocked
        guard !isOwn, !isBlocked || isRevealed else { return [] }
        var items = [CommentModerationItem]()
        if hasReportTarget {
            items.append(.report)
        }
        switch blockStatus {
        case .blocked:
            items.append(.unblock)
        case .notBlocked:
            items.append(.block)
        case .noMemberID:
            break
        }
        if isBlocked, surface == .card {
            items.append(.hide)
        }
        return items
    }
}

/// A comment's moderation items with what their labels need, and where a chosen item goes.
struct CommentModerationActions {
    let items: [CommentModerationItem]
    /// The `{site}` of "Report on {site}"; present whenever `items` holds `.report`.
    let siteName: String?
    /// The commenter's name exactly as shown on the comment.
    let author: String
    let perform: (CommentModerationItem) -> Void
    /// The vote row, first in the menu; `nil` where voting is not offered at all.
    var vote: CommentVoteMenuState?
    var performVote: (CommentVoteDirection) -> Void = { _ in }
    /// Edit action for the signed-in user's own editable comment.
    var editAction: (() -> Void)?

    static var none: Self {
        Self(items: [], siteName: nil, author: "", perform: { _ in })
    }

    /// Whether there is nothing to show: no vote row, no edit action, and no moderation item, so no menu at all.
    var isEmpty: Bool {
        items.isEmpty && vote == nil && editAction == nil
    }

    /// These actions with the vote row for `comment` in front, and `perform` as what a chosen vote does.
    func voting(
        on comment: GalleryComment, didLogin: Bool, perform: @escaping (CommentVoteDirection) -> Void
    ) -> Self {
        var actions = self
        actions.vote = voteMenuState(for: comment, didLogin: didLogin)
        actions.performVote = perform
        return actions
    }

    /// These actions with an edit item when `isEditable` is true.
    func editing(isEditable: Bool, perform: @escaping () -> Void) -> Self {
        var actions = self
        actions.editAction = isEditable ? perform : nil
        return actions
    }
}

extension CommentModerationReducer.State {
    /// The moderation items `comment` offers on `surface`; `didLogin` and `displayName` decide whether it is the
    /// signed-in user's own (A-10).
    func actions(
        for comment: GalleryComment, on surface: CommentModerationSurface,
        didLogin: Bool, displayName: String?,
        perform: @escaping (CommentModerationItem) -> Void
    ) -> CommentModerationActions {
        let siteName = galleryURL.flatMap(CommentReportTarget.siteName(for:))
        let hasReportTarget = siteName != nil && galleryURL.flatMap(CommentReportTarget.reportURL(for:)) != nil
        let blockStatus: CommentBlockStatus = if isBlocked(comment) {
            .blocked
        } else if comment.authorMemberID?.isEmpty == false {
            .notBlocked
        } else {
            .noMemberID
        }
        let items = CommentModerationMenu.items(
            for: surface,
            blockStatus: blockStatus,
            isRevealed: revealedCommentIDs.contains(comment.commentID),
            isOwn: CommentOwnership.isOwn(comment, didLogin: didLogin, displayName: displayName),
            hasReportTarget: hasReportTarget
        )
        return CommentModerationActions(items: items, siteName: siteName, author: comment.author, perform: perform)
    }
}

extension Optional {
    /// The value only while `isPresented`, else `nil`; a write goes through only while `isPresented`.
    ///
    /// Through a binding, this lets every row or card hold the screen's one moderation alert modifier while only the
    /// one that asked presents it (AGENTS.md: an alert sits on the control that triggered it). The others read `nil`
    /// and, presenting nothing, never dismiss it.
    subscript(presentedIf isPresented: Bool) -> Wrapped? {
        get { isPresented ? self : nil }
        set {
            if isPresented {
                self = newValue
            }
        }
    }
}

/// The menu's buttons, the same content in a `Menu`, a `.contextMenu` and an `accessibilityActions` block: the vote row
/// first, then the moderation items. The names are the visible menu strings, so Voice Control and VoiceOver use
/// what the screen shows.
struct CommentModerationButtons: View {
    let actions: CommentModerationActions
    /// Lays the buttons out as an `accessibilityActions` block's. Such a block hands its actions to assistive
    /// technologies in the reverse of their declaration order, so it declares them last first to list them as the
    /// menu does, and it carries only the votes that can be cast: a disabled one is no action to offer, where the menu
    /// shows it so the row keeps its shape.
    var isReversed = false

    var body: some View {
        if isReversed {
            ForEach(actions.items.reversed(), id: \.self) { item in
                moderationButton(item)
            }
            if let editAction = actions.editAction {
                editButton(editAction)
            }
            if let vote = actions.vote {
                ForEach(vote.slots.reversed().filter(\.isEnabled), id: \.direction) { slot in
                    voteButton(slot)
                }
            }
        } else {
            if let vote = actions.vote {
                ControlGroup {
                    voteButton(vote.upSlot)
                    voteButton(vote.downSlot)
                }
            }
            if let editAction = actions.editAction {
                editButton(editAction)
            }
            ForEach(actions.items, id: \.self) { item in
                moderationButton(item)
            }
        }
    }

    private func editButton(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(.editComment, systemSymbol: .squareAndPencil)
        }
    }

    private func voteButton(_ slot: CommentVoteSlot) -> some View {
        Button {
            actions.performVote(slot.direction)
        } label: {
            slot.label
        }
        .disabled(!slot.isEnabled)
    }

    @ViewBuilder private func moderationButton(_ item: CommentModerationItem) -> some View {
        switch item {
        case .report:
            if let siteName = actions.siteName {
                Button {
                    actions.perform(.report)
                } label: {
                    Label(.commentReport(siteName), systemSymbol: .exclamationmarkBubble)
                }
            }
        case .block:
            Button(role: .destructive) {
                actions.perform(.block)
            } label: {
                Label(.commentBlock(actions.author), systemSymbol: .handRaised)
            }
        case .unblock:
            Button {
                actions.perform(.unblock)
            } label: {
                Label(.commentUnblock(actions.author), systemSymbol: .handRaisedSlash)
            }
        case .hide:
            Button {
                actions.perform(.hide)
            } label: {
                Label(.commentBlockedRowHide, systemSymbol: .eyeSlash)
            }
        }
    }
}

/// The comments list's `…` button (C-4): an `ellipsis` in a 44pt hit area that overhangs the row padding, so the row
/// does not grow. It is hidden from accessibility; the same items are the cell's accessibility actions.
///
/// The glyph is `.secondary` gray (UI-SPEC "Muted"), so the button takes the plain style: the borderless style draws
/// the label in the app's accent and overrides its foreground style. Any style but the automatic one also keeps a tap
/// on the rest of the list row from opening the menu.
///
/// The pointer hover sits on the label, not on the `Menu`: on the `Menu` it redrew the `…` of the second row at the
/// extra-small text size in iPhone landscape.
struct CommentModerationMenuButton: View {
    #if os(macOS)
    static let macHitTargetSize: CGFloat = 28
    @State private var isHovering = false
    #endif

    let actions: CommentModerationActions

    var body: some View {
        #if os(macOS)
        Menu {
            CommentModerationButtons(actions: actions)
        } label: {
            Image(systemSymbol: .ellipsis)
                .font(.body)
                .foregroundStyle(isHovering ? .primary : .secondary)
                .frame(width: Self.macHitTargetSize, height: Self.macHitTargetSize)
                .background(
                    Color.primary.opacity(isHovering ? 0.1 : 0.001),
                    in: .rect(cornerRadius: 6, style: .continuous)
                )
                .contentShape(.rect(cornerRadius: 6, style: .continuous))
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
        .frame(width: Self.macHitTargetSize, height: Self.macHitTargetSize)
        .contentShape(.rect(cornerRadius: 6, style: .continuous))
        .onHover { hovering in
            isHovering = hovering
        }
        .padding(.vertical, -4)
        .padding(.trailing, -6)
        .accessibilityHidden(true)
        #else
        Menu {
            CommentModerationButtons(actions: actions)
        } label: {
            Image(systemSymbol: .ellipsis)
                .font(.body)
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        // On the Menu, before the negative padding, so the circle follows the 44 pt frame. On the label inside the
        // Menu the system drew no pointer effect at all (iPadOS 27.2, Device Hub's pointer, 2026-11-24).
        .interactiveIconHover()
        .padding(.vertical, -12)
        .padding(.trailing, -12)
        .accessibilityHidden(true)
        #endif
    }
}
