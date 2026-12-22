import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
public import SwiftUI

public struct FeedbackView: View {
    @Bindable private var store: StoreOf<FeedbackReducer>

    public init(store: StoreOf<FeedbackReducer>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack {
            Form {
                topicsSection
            }
            .formStyle(.grouped)
            .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
            .accessibilityIdentifier(AccessibilityIdentifiers.feedbackForm)
            .navigationTitle(Text(.feedbackTitle))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                closeToolbar
            }
            .safeAreaBar(edge: .bottom) {
                FeedbackSendButton(isSending: store.isSending) {
                    store.send(.sendTapped)
                }
                .disabled(!store.canSend)
                .accessibilityIdentifier(AccessibilityIdentifiers.feedbackSend)
                .confirmationDialog($store.scope(\.$detailsDialog, action: \.detailsDialog))
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
    }

    private var topicsSection: some View {
        Section {
            ForEach(FeedbackTopic.allCases, id: \.self) { topic in
                FeedbackTopicRow(topic: topic, isChosen: store.topics.contains(topic)) {
                    store.send(.topicTapped(topic))
                }
                .disabled(store.isSending)
            }
        } header: {
            Text(.feedbackTopicsHeader)
        }
    }

    @ToolbarContentBuilder private var closeToolbar: some ToolbarContent {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            closeItem.axisBehavior(.horizontalOnly)
        } else {
            closeItem
        }
        #else
        closeItem
        #endif
    }

    private var closeItem: some ToolbarContent {
        ToolbarItem(placement: .platformTopBarLeading) {
            Button(role: .close) {
                store.send(.closeTapped)
            }
            .keyboardShortcut(.cancelAction)
            .disabled(store.isSending)
            .confirmationDialog($store.scope(\.$discardDialog, action: \.discardDialog))
        }
    }
}
