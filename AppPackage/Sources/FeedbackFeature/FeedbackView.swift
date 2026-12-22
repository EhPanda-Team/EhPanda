import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct FeedbackView: View {
    @Bindable private var store: StoreOf<FeedbackReducer>

    public init(store: StoreOf<FeedbackReducer>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(FeedbackTopic.allCases, id: \.self, content: topicRow)
                } header: {
                    Text(.feedbackTopicsHeader)
                }
            }
            .formStyle(.grouped)
            .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
            .accessibilityIdentifier(AccessibilityIdentifiers.feedbackForm)
            .navigationTitle(Text(.feedbackTitle))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .platformTopBarLeading) {
                    Button(role: .close) {
                        store.send(.closeTapped)
                    }
                    .keyboardShortcut(.cancelAction)
                    .confirmationDialog($store.scope(\.$discardDialog, action: \.discardDialog))
                }
            }
            .safeAreaBar(edge: .bottom) {
                sendButton
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
            }
        }
    }

    private func topicRow(_ topic: FeedbackTopic) -> some View {
        let isChosen = store.topics.contains(topic)
        return Button {
            store.send(.topicTapped(topic))
        } label: {
            HStack {
                Label(topic.title, systemSymbol: topic.symbol)
                Spacer()
                if isChosen {
                    Image(systemSymbol: .checkmark)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(Color.primary)
            .contentShape(.rect)
        }
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier(AccessibilityIdentifiers.feedbackTopic(topic.rawValue))
        .cellRowHover()
    }

    private var sendButton: some View {
        Button {
            store.send(.sendTapped)
        } label: {
            Text(.feedbackSend)
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .platformGlassProminentButtonStyle()
        .controlSize(.large)
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(!store.canSend)
        .accessibilityIdentifier(AccessibilityIdentifiers.feedbackSend)
        .confirmationDialog($store.scope(\.$detailsDialog, action: \.detailsDialog))
    }
}
