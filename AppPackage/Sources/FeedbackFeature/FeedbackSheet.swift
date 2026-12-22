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
            #if os(visionOS)
            .interactiveDismissDisabled(store.isSending || store.hasInput)
            #else
            .interactiveDismissDisabled(store.isSending)
            .dismissalConfirmationDialog(
                Text(.feedbackDiscardTitle),
                shouldPresent: store.hasInput && !store.isSending
            ) {
                Button(.feedbackDiscardAction, role: .destructive) {}
                Button(.feedbackDiscardKeep, role: .cancel) {}
            }
            #endif
    }
}
