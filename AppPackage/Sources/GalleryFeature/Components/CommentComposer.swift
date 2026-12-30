import AppComponents
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

/// A screen's moderation alert, scoped from its store, as an alert modifier takes it.
typealias CommentModerationAlertBinding = Binding<
    Store<AppAlertState<CommentModerationReducer.Alert>, CommentModerationReducer.Alert>?
>

/// Bottom floating text-only Liquid Glass comment composer pinned above the bottom scroll edge.
struct CommentComposer: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isTextFieldFocused: Bool
    #if os(macOS)
    @ScaledMetric(relativeTo: .body) private var sendButtonSize: CGFloat = 24
    @State private var sendButtonHeight: CGFloat = 24
    #else
    @ScaledMetric(relativeTo: .body) private var sendButtonSize: CGFloat = 34
    @State private var sendButtonHeight: CGFloat = 34
    #endif

    @Binding private var content: String
    @Binding private var isFocused: Bool
    private let isEditing: Bool
    private let isPosting: Bool
    private let postingWarning: CommentModerationAlertBinding
    private let postAction: () -> Void
    private let cancelEditAction: () -> Void

    init(
        content: Binding<String>,
        isFocused: Binding<Bool>,
        isEditing: Bool,
        isPosting: Bool,
        postingWarning: CommentModerationAlertBinding,
        postAction: @escaping () -> Void,
        cancelEditAction: @escaping () -> Void
    ) {
        _content = content
        _isFocused = isFocused
        self.isEditing = isEditing
        self.isPosting = isPosting
        self.postingWarning = postingWarning
        self.postAction = postAction
        self.cancelEditAction = cancelEditAction
    }

    private var isSendDisabled: Bool {
        content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isPosting
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if isEditing {
                editBanner
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField(.commentComposerPlaceholder, text: $content, axis: .vertical)
                    #if os(macOS)
                    .textFieldStyle(.plain)
                    #endif
                    .lineLimit(1...5)
                    .focused($isTextFieldFocused)
                    .padding(.vertical, 3)
                    .padding(.leading, 8)
                    .frame(minHeight: sendButtonHeight, alignment: .center)
                    .accessibilityLabel(.accessibilityComment)
                    .accessibilityIdentifier("comment_composer_input")

                sendButton
            }
        }
        #if os(macOS)
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        #else
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        #endif
        .platformGlassEffect(.regular.interactive(), in: .rect(cornerRadius: 24))
        .animation(reduceMotion ? nil : .default, value: isEditing)
        .appAlert(postingWarning)
        .synchronize($isFocused, $isTextFieldFocused)
    }

    private var editBanner: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                editLabel
                Spacer(minLength: 0)
                cancelEditButton
            }
            VStack(alignment: .leading, spacing: 4) {
                editLabel
                cancelEditButton
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 2)
    }

    private var editLabel: some View {
        Label(.commentComposerEditing, systemSymbol: .squareAndPencil)
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
    }

    private var cancelEditButton: some View {
        Button(.RLocalizable.cancel, action: cancelEditAction)
            .font(.caption.weight(.semibold))
            .buttonStyle(.borderless)
            .interactiveHover(.highlight, in: .capsule)
            .accessibilityIdentifier("comment_composer_cancel_edit")
    }

    private var sendButton: some View {
        #if os(macOS)
        Button(action: postAction) {
            Group {
                if isPosting {
                    ProgressView()
                        .controlSize(.mini)
                        .accessibilityHidden(true)
                } else {
                    Image(systemSymbol: .arrowUp)
                        .font(.caption.weight(.bold))
                }
            }
            .foregroundStyle(isSendDisabled ? Color.secondary : Color(light: .white, dark: .black))
            .frame(width: sendButtonSize, height: sendButtonSize)
            .background(
                isSendDisabled ? Color(system: .tertiaryFill) : Color.accentColor,
                in: .circle
            )
            .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: .circle)
        .disabled(isSendDisabled)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { sendButtonHeight = $0 }
        .accessibilityLabel(.commentComposerSend)
        .accessibilityIdentifier("comment_composer_send")
        #else
        Button(action: postAction) {
            Group {
                if isPosting {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityHidden(true)
                } else {
                    Image(systemSymbol: .arrowUp)
                        .fontWeight(.semibold)
                }
            }
            .frame(width: sendButtonSize, height: sendButtonSize)
        }
        .platformGlassProminentButtonStyle()
        .buttonBorderShape(.circle)
        .tint(.accentColor)
        .interactiveHover(.highlight, in: .circle)
        .disabled(isSendDisabled)
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { sendButtonHeight = $0 }
        .accessibilityLabel(.commentComposerSend)
        .accessibilityIdentifier("comment_composer_send")
        #endif
    }
}
