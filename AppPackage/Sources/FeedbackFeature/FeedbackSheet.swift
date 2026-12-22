public import ComposableArchitecture
public import SwiftUI

public struct FeedbackSheet: View {
    private let store: StoreOf<FeedbackReducer>

    public init(store: StoreOf<FeedbackReducer>) {
        self.store = store
    }

    public var body: some View {
        FeedbackView(store: store)
    }
}
