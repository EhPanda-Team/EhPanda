public import ComposableArchitecture
public import SwiftUI

public struct FeedbackSheet: View {
    private let store: StoreOf<FeedbackReducer>

    public init(store: StoreOf<FeedbackReducer>) {
        self.store = store
    }

    public var body: some View {
        FeedbackView(store: store)
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
            .interactiveDismissDisabled(store.isSending || store.hasInput)
            .background {
                // That lock stops a swipe but not Escape, and Close's own shortcut is disabled along with Close while
                // a report is sending. This one takes the key then, whatever has focus, and closing is refused.
                if store.isSending {
                    Button(role: .close) {
                        store.send(.closeTapped)
                    }
                    .keyboardShortcut(.cancelAction)
                    .hidden()
                    .accessibilityHidden(true)
                }
            }
            .onDismissAttempt {
                store.send(.closeTapped)
            }
    }
}
