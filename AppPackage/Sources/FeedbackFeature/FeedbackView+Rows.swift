import AppTools
import AutomationIdentifiers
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
    }
}
