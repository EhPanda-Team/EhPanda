import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
public import SwiftUI

public struct FeedbackView: View {
    @Bindable private var store: StoreOf<FeedbackReducer>
    @FocusState private var focus: FeedbackReducer.Field?
    @State private var failureCall = VoiceOverCall()

    public init(store: StoreOf<FeedbackReducer>) {
        self.store = store
    }

    public var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    failureSection
                    topicsSection
                    noteSection
                }
                .formStyle(.grouped)
                #if !os(visionOS)
                .scrollDismissesKeyboard(.interactively)
                #endif
                .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
                .accessibilityIdentifier(AccessibilityIdentifiers.feedbackForm)
                .onChange(of: store.failure) { _, failure in
                    guard let failure else {
                        failureCall.cancel()
                        return
                    }
                    proxy.scrollTo(failure, anchor: .top)
                    failureCall.move()
                }
                .onChange(of: store.isSending) { _, isSending in
                    guard isSending else { return }
                    failureCall.follows(String(localized: .feedbackSending))
                    announce(.feedbackSending)
                }
                .onChange(of: store.remainingCharacters) { previous, current in
                    guard let remaining = Self.announcedRemaining(from: previous, to: current) else { return }
                    announce(.feedbackMessageRemaining(remaining: remaining))
                }
            }
            .navigationTitle(Text(.feedbackTitle))
            .toolbarTitleDisplayMode(.inline)
            #if !os(macOS)
            .toolbar {
                closeToolbar
            }
            #endif
            .safeAreaBar(edge: .bottom) {
                bottomBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
            }
        }
        .bind($store.focus, to: $focus)
    }

    static func announcedRemaining(from previous: Int?, to current: Int?) -> Int? {
        guard let current, previous == nil || (current == 0 && previous != 0) else { return nil }
        return current
    }

    private func announce(_ message: LocalizedStringResource) {
        AccessibilityNotification.Announcement(String(localized: message)).post()
    }

    @ViewBuilder private var failureSection: some View {
        if let failure = store.failure {
            Section {
                ForEach([failure], id: \.self) { failure in
                    FeedbackFailureMessage(failure: failure)
                        .voiceOverTarget(failureCall)
                }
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

    private var noteSection: some View {
        Section {
            FeedbackNoteField(store: store, focus: $focus)
                .disabled(store.isSending)
        } header: {
            Text(.feedbackNoteHeader)
        } footer: {
            VStack(alignment: .leading, spacing: 14) {
                if let remaining = store.remainingCharacters {
                    FeedbackCountdown(remaining: remaining)
                }
                Text(.feedbackAnonymousNote)
            }
        }
    }

    // In a Mac sheet a toolbar item runs no keyboard shortcut and presents no dialog, which left a filled page with
    // no way out. So Close stands beside Send there.
    @ViewBuilder private var bottomBar: some View {
        #if os(macOS)
        HStack(spacing: 12) {
            closeButton
            sendButton
        }
        #else
        sendButton
        #endif
    }

    private var sendButton: some View {
        FeedbackSendButton(isSending: store.isSending) {
            store.send(.sendTapped)
        }
        .disabled(!store.canSend)
        .accessibilityIdentifier(AccessibilityIdentifiers.feedbackSend)
        .confirmationDialog($store.scope(\.$detailsDialog, action: \.detailsDialog))
    }

    private var closeButton: some View {
        Button(role: .close) {
            store.send(.closeTapped)
        }
        .keyboardShortcut(.cancelAction)
        .disabled(store.isSending)
        .confirmationDialog($store.scope(\.$discardDialog, action: \.discardDialog))
    }

    #if !os(macOS)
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
            closeButton
        }
    }
    #endif
}
