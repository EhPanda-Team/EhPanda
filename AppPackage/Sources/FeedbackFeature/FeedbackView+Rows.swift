import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

struct FeedbackTopicRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let topic: FeedbackTopic
    let isChosen: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            content
                .foregroundStyle(Color.primary)
                .contentShape(.rect)
        }
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityIdentifiers.feedbackTopic(topic.rawValue))
        .cellRowHover()
    }

    @ViewBuilder private var content: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    symbol
                    Spacer()
                    checkmark
                }
                Text(topic.title)
            }
        } else {
            HStack {
                Label {
                    Text(topic.title)
                } icon: {
                    symbol
                }
                Spacer()
                checkmark
            }
        }
    }

    private var symbol: some View {
        Image(systemSymbol: topic.symbol)
            .foregroundStyle(Color.primary)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var checkmark: some View {
        if isChosen {
            Image(systemSymbol: .checkmark)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
    }
}

struct FeedbackNoteField: View {
    private let store: StoreOf<FeedbackReducer>
    private let focus: FocusState<FeedbackReducer.Field?>.Binding
    @State private var text: String

    init(store: StoreOf<FeedbackReducer>, focus: FocusState<FeedbackReducer.Field?>.Binding) {
        self.store = store
        self.focus = focus
        _text = State(initialValue: store.note)
    }

    var body: some View {
        TextField(text: $text, prompt: Text(.feedbackNotePlaceholder), axis: .vertical) {
            Text(.feedbackNoteHeader)
        }
        .labelsHidden()
        .lineLimit(4...)
        .focused(focus, equals: .note)
        .accessibilityLabel(.feedbackNoteHeader)
        .accessibilityIdentifier(AccessibilityIdentifiers.feedbackNote)
        .onChange(of: text) {
            store.send(.binding(.set(\.note, text)))
            text = store.note
        }
        .onChange(of: store.note) {
            text = store.note
        }
    }
}

struct FeedbackCountdown: View {
    let remaining: Int

    var body: some View {
        if remaining == 0 {
            Label(.feedbackMessageRemaining(remaining: remaining), systemSymbol: .exclamationmarkCircle)
                .foregroundStyle(.red)
        } else {
            Text(.feedbackMessageRemaining(remaining: remaining))
        }
    }
}

struct FeedbackFailureMessage: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let failure: FeedbackSendFailure

    static func text(for failure: FeedbackSendFailure) -> LocalizedStringResource {
        switch failure {
        case .offline: .feedbackFailedOffline
        case .notDelivered: .feedbackFailedRefused
        }
    }

    var body: some View {
        content
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.feedbackFailure)
    }

    @ViewBuilder private var content: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                symbol
                texts
            }
        } else {
            Label {
                texts
            } icon: {
                symbol
            }
        }
    }

    private var symbol: some View {
        Image(systemSymbol: .exclamationmarkTriangle)
            .foregroundStyle(.red)
            .accessibilityHidden(true)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(.feedbackFailedTitle)
                .font(.headline)
            Text(Self.text(for: failure))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

struct FeedbackSendButton: View {
    @Environment(\.isEnabled) private var isEnabled

    let isSending: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(.feedbackSend)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(isSending ? 0 : 1)
                if isSending {
                    ProgressView()
                        .controlSize(.regular)
                        .tint(Color.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(isEnabled ? Color(light: .white, dark: .black) : Color.secondary)
        }
        .platformGlassProminentButtonStyle()
        .interactiveHover(.highlight, in: .capsule)
        .controlSize(.large)
        .tint(.accentColor)
        .keyboardShortcut(.return, modifiers: .command)
        .accessibilityLabel(label)
        .accessibilityHint(.feedbackSendHint, isEnabled: !isEnabled && !isSending)
    }

    private var label: LocalizedStringResource {
        isSending ? .feedbackSending : .feedbackSend
    }
}
