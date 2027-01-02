import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import Kingfisher
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI
import SystemNotification

struct CommentsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(macOS) || os(visionOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif
    @SharedReader(.didLogin) private var didLogin: Bool
    @SharedReader(.user) private var user: User
    @Bindable private var store: StoreOf<CommentsReducer>
    /// The comment whose Report or Block was chosen last: its row presents the moderation alert, and after a Block
    /// VoiceOver moves to its collapsed row (C-4).
    @State private var moderationTargetID: String?
    @AccessibilityFocusState private var focusedCommentID: String?
    private let gid: String
    private let token: String
    private let apiKey: String
    private let galleryURL: URL
    private let comments: [GalleryComment]
    private let isLoading: Bool

    init(
        store: StoreOf<CommentsReducer>,
        gid: String, token: String, apiKey: String, galleryURL: URL,
        comments: [GalleryComment],
        isLoading: Bool = false
    ) {
        self.store = store
        self.gid = gid
        self.token = token
        self.apiKey = apiKey
        self.galleryURL = galleryURL
        self.comments = comments
        self.isLoading = isLoading
    }

    static func showsSkeleton(commentsIsEmpty: Bool, isLoading: Bool) -> Bool {
        commentsIsEmpty && isLoading
    }

    // MARK: CommentView
    var body: some View {
        ScrollViewReader { proxy in
            List(comments) { comment in
                row(comment)
                    .animation(.default) {
                        $0.opacity(
                            comment.commentID == store.scrollCommentID
                                ? store.scrollRowOpacity : 1
                        )
                    }
                    // The moderation alert sits on the row that asked for it (AGENTS.md alert placement).
                    .appAlert(moderationAlert(for: comment))
                    #if os(macOS) || os(visionOS)
                    .listRowBackground(Color.clear)
                    #endif
            }
            .accessibilityIdentifier(AccessibilityIdentifiers.commentsView)
            // Blocking or unblocking collapses or expands every comment of the author at once (C-4, C-6).
            .animation(reduceMotion ? nil : .default, value: store.moderation.blockedMemberIDs)
            .onChange(of: store.moderation.blockedMemberIDs) {
                // After a Block, VoiceOver continues on the collapsed row of the comment acted on (C-4).
                if let moderationTargetID,
                   let comment = comments.first(where: { $0.commentID == moderationTargetID }),
                   store.moderation.isCollapsed(comment)
                {
                    focusedCommentID = moderationTargetID
                }
            }
            // View-local scrolling needs the `proxy`, so it stays in the view. `initial: true` gives
            // the first-render fire the former `onAppear` provided, for the deep-linked comment id
            // the screen is constructed with; later changes are no-ops because the id only clears.
            .onChange(of: store.scrollCommentID, initial: true) {
                if let scrollCommentID = store.scrollCommentID {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
                        scroll(to: scrollCommentID, with: proxy)
                    }
                }
            }
            #if os(macOS) || os(visionOS)
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .contentMargins(.bottom, didLogin ? 8 : 0, for: .scrollContent)
            #endif
            .skeletonOverlay(
                isShowing: Self.showsSkeleton(commentsIsEmpty: comments.isEmpty, isLoading: isLoading)
            ) {
                CommentsInspectorSkeletonView()
            }
            .overlay {
                if comments.isEmpty && !isLoading {
                    emptyStateView
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if didLogin {
                    #if os(macOS) || os(visionOS)
                    VStack(spacing: 0) {
                        Divider()
                        commentComposer
                            .padding(.horizontal, 12)
                            .padding(.top, 10)
                            .padding(.bottom, 12)
                    }
                    .background(
                        GalleryInspectorView.chromeSurfaceStyle(
                            reduceTransparency: reduceTransparency,
                            colorSchemeContrast: colorSchemeContrast
                        )
                    )
                    #else
                    commentComposer
                        .padding(.horizontal, composerHorizontalPadding)
                        .padding(.bottom, 8)
                    #endif
                }
            }
            .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
        }
        // EhPanda's Report form; it presents the site's page itself when asked (18.1 D-01, P-7).
        .sheet(item: $store.scope(\.$destination, action: \.destination).reportForm) { store in
            ReportFormView(store: store)
                .privacyMask()
                #if os(macOS) || os(visionOS)
                .frame(minWidth: 440, idealWidth: 500, minHeight: 500, idealHeight: 580)
                #endif
        }
        .toast($store.scope(\.$toast, action: \.toast))
        .animation(.default, value: store.scrollRowOpacity)
        .navigationTitle(.comments)
    }

    /// Brings the deep-linked comment to the top of the list.
    ///
    /// The list aims a scroll at rows it has not built yet by their estimated heights, which at the largest text sizes
    /// fall far short of the real ones, so the travel can stop a row or more short of the comment. Once it ends, the
    /// rows around the comment are built at their real heights, and the scroll is made again without animation, on
    /// successive turns of the main queue while the list settles, so that it lands on the comment.
    ///
    /// The comment lands at the same anchor either way; only the travel there is motion, so Reduce Motion drops the
    /// animation, not the jump.
    private func scroll(to commentID: String, with proxy: ScrollViewProxy) {
        withAnimation(reduceMotion ? nil : .default) {
            proxy.scrollTo(commentID, anchor: .top)
        } completion: {
            land(on: commentID, with: proxy, passes: Self.landingPasses)
        }
    }

    private static let landingPasses = 3

    private func land(on commentID: String, with proxy: ScrollViewProxy, passes: Int) {
        guard passes > 0 else { return }
        proxy.scrollTo(commentID, anchor: .top)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            land(on: commentID, with: proxy, passes: passes - 1)
        }
    }

    /// A comment's row: the collapsed row for a blocked author (C-6), else the comment, with the C-7 line above it
    /// when it was revealed, its swipe actions and its menu: the vote row, then, unless it is the user's own, its
    /// moderation items (C-4).
    @ViewBuilder private func row(_ comment: GalleryComment) -> some View {
        if store.moderation.isCollapsed(comment) {
            BlockedCommentRow(
                commentID: comment.commentID,
                showAction: { store.send(.moderation(.show(commentID: comment.commentID))) },
                unblockAction: {
                    if let memberID = comment.authorMemberID {
                        store.send(.moderation(.unblock(memberID: memberID)))
                    }
                }
            )
            .accessibilityFocused($focusedCommentID, equals: comment.commentID)
        } else {
            let actions = moderationActions(for: comment)
            let swipeAvailability = commentSwipeAvailability(for: comment, didLogin: didLogin)
            CommentCell(
                gid: gid, comment: comment, moderation: actions,
                hideAction: store.moderation.isBlocked(comment)
                    ? { store.send(.moderation(.hide(commentID: comment.commentID))) } : nil,
                linkAction: { store.send(.handleCommentLink($0)) }
            )
            // Here, not on the row: on the row it would replace the collapsed row's own identifier.
            .accessibilityIdentifier(AccessibilityIdentifiers.commentCell(id: comment.commentID))
            .moderationContextMenu(actions)
            .optionalSwipeActions(edge: .leading, isEnabled: swipeAvailability.hasLeadingSwipeActions) {
                if swipeAvailability.canSwipeDownVote {
                    voteSwipeButton(comment, direction: .downVote)
                }
            }
            .optionalSwipeActions(edge: .trailing, isEnabled: swipeAvailability.hasTrailingSwipeActions) {
                // Edit leads, being the one a full swipe performs for the user's own editable comment.
                if swipeAvailability.canSwipeEdit {
                    Button {
                        store.send(.editTapped(commentID: comment.commentID))
                    } label: {
                        Label(.editComment, systemSymbol: .squareAndPencil)
                            .labelStyle(.iconOnly)
                    }
                }
                if swipeAvailability.canSwipeUpVote {
                    voteSwipeButton(comment, direction: .upVote)
                }
            }
        }
    }

    private func voteSwipeButton(_ comment: GalleryComment, direction: CommentVoteDirection) -> some View {
        let slot = voteMenuState(for: comment, didLogin: didLogin).slot(direction)
        return Button {
            sendVote(comment, direction)
        } label: {
            slot.label
                .labelStyle(.iconOnly)
        }
        .tint(direction == .upVote ? .accentColor : .red)
        .disabled(!slot.isEnabled)
    }

    private func sendVote(_ comment: GalleryComment, _ direction: CommentVoteDirection) {
        store.send(.voteComment(
            gid: gid, token: token, apiKey: apiKey, commentID: comment.commentID, vote: direction.value
        ))
    }

    private var isComposerSendDisabled: Bool {
        store.commentContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || store.isPostingComment
    }

    private var commentComposer: some View {
        CommentComposer(
            content: $store.commentContent,
            isFocused: $store.postCommentFocused,
            isEditing: store.editingCommentID != nil,
            isPosting: store.isPostingComment,
            postingWarning: postingWarningAlert,
            postAction: { store.send(.postTapped) },
            cancelEditAction: { store.send(.cancelEditing) }
        )
        #if os(macOS) || os(visionOS)
        .background {
            Button(.commentComposerSend) {
                store.send(.postTapped)
            }
            .keyboardShortcut(.return, modifiers: .command)
            .disabled(isComposerSendDisabled)
            .opacity(0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .onKeyPress(.escape) {
            guard store.editingCommentID != nil else { return .ignored }
            store.send(.cancelEditing)
            return .handled
        }
        #endif
    }

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label(.commentsEmptyTitle, systemSymbol: .bubbleLeftAndBubbleRight)
        } description: {
            Text(.commentsEmptyDescription)
        }
        .padding(.horizontal, 24)
        .allowsHitTesting(false)
        .transition(.opacity.animation(.default))
    }

    private var composerHorizontalPadding: CGFloat {
        16
    }

    private var isPostingWarningPresented: Bool {
        store.moderation.alert?.title == TextState(localized: .commentFilterTitle)
    }

    private var postingWarningAlert: CommentModerationAlertBinding {
        $store.scope(\.moderation.$alert, action: \.moderation.alert)[presentedIf: isPostingWarningPresented]
    }

    /// The moderation alert as `comment`'s row sees it: present only for the row it was chosen on, and never while the
    /// posting warning is presented over the inline composer.
    private func moderationAlert(for comment: GalleryComment) -> CommentModerationAlertBinding {
        let isPresented = moderationTargetID == comment.commentID && !isPostingWarningPresented
        return $store.scope(\.moderation.$alert, action: \.moderation.alert)[presentedIf: isPresented]
    }

    private func moderationActions(for comment: GalleryComment) -> CommentModerationActions {
        let actions = store.moderation.actions(
            for: comment, on: .list, didLogin: didLogin, displayName: user.displayName
        ) { item in
            switch item {
            case .report:
                moderationTargetID = comment.commentID
                store.send(.moderation(.reportTapped(comment)))
            case .block:
                moderationTargetID = comment.commentID
                store.send(.moderation(.blockTapped(comment)))
            case .unblock:
                if let memberID = comment.authorMemberID {
                    store.send(.moderation(.unblock(memberID: memberID)))
                }
            case .hide:
                store.send(.moderation(.hide(commentID: comment.commentID)))
            }
        }
        return actions
            .voting(on: comment, didLogin: didLogin) { sendVote(comment, $0) }
            .editing(isEditable: comment.editable) { store.send(.editTapped(commentID: comment.commentID)) }
    }
}

extension CommentsView {
    struct CommentCell: View {
        private let gid: String
        private var comment: GalleryComment
        private let moderation: CommentModerationActions
        private let hideAction: (() -> Void)?
        private let linkAction: (URL) -> Void

        /// - Parameters:
        ///   - moderation: The comment's Report and Block (or Unblock) items; none for the user's own comment.
        ///   - hideAction: Set for a blocked author's comment shown once (C-7): the cell then opens with the
        ///     collapsed label and a Hide pill.
        init(
            gid: String, comment: GalleryComment,
            moderation: CommentModerationActions = .none, hideAction: (() -> Void)? = nil,
            linkAction: @escaping (URL) -> Void
        ) {
            self.gid = gid
            self.comment = comment
            self.moderation = moderation
            self.hideAction = hideAction
            self.linkAction = linkAction
        }

        /// The row is one accessibility element: a comment is read as a unit — author, vote,
        /// score, date, then its runs in order — instead of as one stop per run. The vote travels
        /// as the element's value, never as text (the thumb glyph is hidden below), and only while
        /// a vote exists. The links sit inside that one element, so every link the comment carries
        /// is also a named action on it, which is how VoiceOver and Voice Control reach them; taps
        /// on the text itself stay for sighted users. The swipe actions need nothing here: iOS
        /// surfaces them on the row's element already (`CONTEXTMENU=not-exposed` read, 16-CONTRAST-AUDIT).
        ///
        /// The context menu is not surfaced that way, so its items (the votes that can be cast, then Report, then Block
        /// or Unblock; UI-SPEC C-4) follow the link actions as named actions of their own, and the `…`
        /// button that also holds them is hidden from accessibility. A revealed comment's C-7 line sits
        /// above the element, outside it, so its Hide stays an ordinary button.
        ///
        /// The line and the comment each take the height they ask for. Offered the cell's own height, as a list row
        /// offers it, a `VStack` hands it out in equal shares, not by each child's ideal, so the comment would get
        /// less than it needs while the line kept its slack, and its header, the one part that gives way, would lose
        /// the date's second line to an ellipsis at accessibility sizes.
        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                if let hideAction {
                    RevealedCommentLine(hideAction: hideAction)
                        .padding([.horizontal, .top])
                        .fixedSize(horizontal: false, vertical: true)
                }
                commentContent
                    .padding([.horizontal, .bottom])
                    // 4pt under the C-7 line; the cell's usual top padding otherwise.
                    .padding(.top, hideAction == nil ? nil : 4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }

        private var commentContent: some View {
            let links = links
            return VStack(alignment: .leading) {
                authorAndMetadata

                ForEach(comment.contents) { content in
                    switch content.type {
                    case .plainText:
                        if let text = content.text {
                            LinkedText(text: text, action: linkAction)
                        }
                    case .linkedText:
                        if let text = content.text, let link = content.link {
                            LinkedText(text: text, link: link, action: linkAction)
                        }
                    case .singleLink:
                        if let link = content.link {
                            LinkedText(text: AttributedString(link.absoluteString), link: link, action: linkAction)
                        }
                    case .singleImg, .doubleImg, .linkedImg, .doubleLinkedImg:
                        generateWebImages(
                            imgURL: content.imgURL, secondImgURL: content.secondImgURL,
                            link: content.link, secondLink: content.secondLink
                        )
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue(.accessibilityVotedUp, isEnabled: comment.votedUp)
            .accessibilityValue(.accessibilityVotedDown, isEnabled: comment.votedDown)
            .accessibilityActions {
                // Declared last first: the block hands its actions over reversed, and the links lead, then the
                // moderation items in menu order.
                CommentModerationButtons(actions: moderation, isReversed: true)
                ForEach(links.reversed(), id: \.self) { link in
                    Button(openLinkActionName(link, distinguished: links.count > 1)) {
                        linkAction(link)
                    }
                }
            }
        }

        /// Every URL the comment's text runs carry, in reading order and without repeats: a
        /// `.linkedText` or `.singleLink` run names its own, and a `.plainText` run holds whatever
        /// the detector behind `LinkedText` finds in it. Linked images are left out: they are
        /// `Button`s already.
        private var links: [URL] {
            var seen: Set<URL> = []
            return comment.contents.flatMap(links(in:)).filter({ seen.insert($0).inserted })
        }

        private func links(in content: CommentContent) -> [URL] {
            switch content.type {
            case .plainText:
                content.text.map({ LinkedText.linkMatches(in: String($0.characters)).compactMap(\.url) }) ?? []
            case .linkedText, .singleLink:
                content.link.map({ [$0] }) ?? []
            case .singleImg, .doubleImg, .linkedImg, .doubleLinkedImg:
                []
            }
        }

        /// A comment with one link gets the plain "Open link"; with several, each action names
        /// its host so the rotor entries can be told apart. A URL without a host (`mailto:`) falls
        /// back to the whole URL.
        private func openLinkActionName(_ link: URL, distinguished: Bool) -> LocalizedStringResource {
            distinguished ? .accessibilityOpenLinkTo(link.host() ?? link.absoluteString) : .accessibilityOpenLink
        }

        /// The author and the vote/date group share the row for as long as both fit it whole, and
        /// take a line each once they do not — which is what stops the timestamp losing its minutes
        /// and then the author its characters, and what lets the banned 0.75 shrink go without the
        /// name going with it. The comment body beneath already wraps freely, so the header row was
        /// the one part of this cell that answered growing text by removing content.
        ///
        /// The candidates are written out rather than shared through `AdaptiveStack`, because the
        /// spacer that holds the pair apart and the `.lineLimit(1)` that keeps it to one line must
        /// belong to the horizontal candidate alone: in shared content the spacer would become a
        /// vertical expander once the pair stacks, and the line limit would clamp the stacked
        /// author to the very ellipsis the stacking exists to avoid.
        ///
        /// That spacer replaces the `.frame(maxWidth: .infinity, alignment: .leading)` the author
        /// used to carry, for two reasons. A flexible frame inside a candidate absorbs the
        /// overflow, so every candidate measures as fitting and the fallback can never win. And it
        /// is greedy: it claims the row's slack for the author's own frame and leaves the metadata
        /// beside it short, which is how a date starts ellipsising at the default size the moment
        /// the shrink that had been papering over it is removed. `minLength: 0` keeps the spacer
        /// from claiming width of its own, so the pair renders exactly where it does today.
        ///
        /// The `…` moderation button ends the row in both candidates: after the metadata on one line,
        /// and on the author's line, top-trailing, once the pair stacks (C-4). Its hit area overhangs
        /// the row's padding, so it adds no height.
        ///
        /// On one line the vote glyph keeps its slot while there is no vote, so voting does not move the
        /// score and date. Stacked, the metadata starts the line under the author, where an empty slot
        /// would only indent it, so the glyph is left out until there is a vote to show.
        private var authorAndMetadata: some View {
            ViewThatFits(in: .horizontal) {
                HStack {
                    authorText

                    Spacer(minLength: 0)

                    metadata(keepsVoteSlot: true)
                    moderationMenu
                }
                .lineLimit(1)

                VStack(alignment: .leading) {
                    HStack(alignment: .firstTextBaseline) {
                        authorText

                        Spacer(minLength: 0)

                        moderationMenu
                    }
                    metadata(keepsVoteSlot: false)
                }
            }
        }

        @ViewBuilder private var moderationMenu: some View {
            #if os(macOS)
            if comment.editable, let editAction = moderation.editAction {
                MacCommentEditButton(action: editAction)
            } else if !moderation.isEmpty {
                CommentModerationMenuButton(actions: moderation)
            }
            #else
            if !moderation.isEmpty {
                CommentModerationMenuButton(actions: moderation)
            }
            #endif
        }

        private var authorText: some View {
            Text(comment.author)
                .font(.subheadline.bold())
        }

        /// - Parameter keepsVoteSlot: Whether the vote glyph holds its place, invisible, while there is no vote.
        private func metadata(keepsVoteSlot: Bool) -> some View {
            let hasVote = comment.votedUp || comment.votedDown
            return HStack {
                if keepsVoteSlot || hasVote {
                    Image(systemSymbol: comment.votedUp ? .handThumbsupFill : .handThumbsdownFill)
                        .visible(hasVote)
                        .accessibilityHidden(true)
                }

                comment.score.map(Text.init)
                Text(comment.formattedDateString)
                    .accessibilityRepresentation {
                        Text(comment.accessibilityAttributedDateString)
                    }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }

        @ContentBuilder private func generateWebImages(
            imgURL: URL?, secondImgURL: URL?,
            link: URL?, secondLink: URL?
        ) -> some View {
            // Double
            if let imgURL = imgURL, let secondImgURL = secondImgURL {
                HStack(spacing: 0) {
                    if let link = link, let secondLink = secondLink {
                        imageContainer(url: imgURL, widthFactor: 4) {
                            linkAction(link)
                        }
                        imageContainer(url: secondImgURL, widthFactor: 4) {
                            linkAction(secondLink)
                        }
                    } else {
                        imageContainer(url: imgURL, widthFactor: 4)
                        imageContainer(url: secondImgURL, widthFactor: 4)
                    }
                }
            }
            // Single
            else if let imgURL = imgURL {
                if let link = link {
                    imageContainer(url: imgURL, widthFactor: 2) {
                        linkAction(link)
                    }
                } else {
                    imageContainer(url: imgURL, widthFactor: 2)
                }
            }
        }
        @ContentBuilder func imageContainer(
            url: URL, widthFactor: Double, action: (() -> Void)? = nil
        ) -> some View {
            let image = KFImage(url)
                .commentDefaultModifier()
                .scaledToFit()
                .containerRelativeFrame(.horizontal) { width, _ in
                    width / widthFactor
                }
            if let action = action {
                Button(action: action) {
                    image
                }
                .buttonStyle(.plain)
                .interactiveHover(.highlight, in: .rect)
            } else {
                image
            }
        }
    }
}

#if os(macOS)
private struct MacCommentEditButton: View {
    @State private var isHovering = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemSymbol: .squareAndPencil)
                .font(.body)
                .foregroundStyle(isHovering ? .primary : .secondary)
                .frame(
                    width: CommentModerationMenuButton.macHitTargetSize,
                    height: CommentModerationMenuButton.macHitTargetSize
                )
                .background(
                    Color.primary.opacity(isHovering ? 0.1 : 0.001),
                    in: .rect(cornerRadius: 6, style: .continuous)
                )
                .contentShape(.rect(cornerRadius: 6, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovering = hovering
        }
        .padding(.vertical, -4)
        .padding(.trailing, -6)
        .help(.editComment)
        .accessibilityLabel(.editComment)
    }
}
#endif

private extension View {
    @ViewBuilder
    func optionalSwipeActions<Content: View>(
        edge: HorizontalEdge,
        isEnabled: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if isEnabled {
            swipeActions(edge: edge, content: content)
        } else {
            self
        }
    }

    /// The comment's vote row and moderation items as a context menu (C-4). The user's own comment keeps the
    /// vote row, disabled, as its whole menu.
    @ViewBuilder func moderationContextMenu(_ actions: CommentModerationActions) -> some View {
        if actions.isEmpty {
            self
        } else {
            contextMenu {
                CommentModerationButtons(actions: actions)
            }
        }
    }
}

private extension KFImage {
    func commentDefaultModifier() -> KFImage {
        defaultModifier()
            .placeholder {
                Placeholder(style: .activity(ratio: 1))
            }
    }
}

@MainActor private func previewCommentsView() -> some View {
    NavigationStack {
        CommentsView(
            store: .init(initialState: .init(galleryURL: .mock), reducer: CommentsReducer.init),
            gid: .init(),
            token: .init(),
            apiKey: .init(),
            galleryURL: .mock,
            comments: [
                .init(
                    votedUp: false, votedDown: false, votable: true, editable: false,
                    score: "+15", author: "Nreo",
                    contents: [.init(type: .plainText, text: "Thanks for the upload, great quality scans!")],
                    commentID: "0", commentDate: .now
                ),
                .init(
                    votedUp: true, votedDown: false, votable: true, editable: true,
                    score: "+42", author: "BaronArgyleSven",
                    contents: [.init(type: .plainText, text: "Agreed. The later pages look excellent.")],
                    commentID: "1", commentDate: .now
                )
            ]
        )
    }
}

#Preview("Initial") {
    previewCommentsView()
}

#Preview("Accessibility size") {
    previewCommentsView()
        .environment(\.dynamicTypeSize, .accessibility5)
}
