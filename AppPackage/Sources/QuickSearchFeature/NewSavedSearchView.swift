import AppModels
import AppTools
public import ComposableArchitecture
import Resources
public import SwiftUI

/// The sheet or macOS popover a search results page presents to save its keyword.
public struct NewSavedSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var store: StoreOf<NewSavedSearchReducer>
    @FocusState private var focusedField: QuickSearchReducer.FocusField?

    public init(store: StoreOf<NewSavedSearchReducer>) {
        self.store = store
    }

    public var body: some View {
        #if os(macOS)
        macPopoverBody
        #else
        NavigationStack {
            QuickSearchView.EditSavedSearchView(
                title: .newSavedSearch,
                savedSearch: $store.savedSearch,
                focusedField: $focusedField,
                confirmAction: { store.send(.confirmButtonTapped) },
                tagTranslator: store.tagTranslator,
                setting: store.setting
            )
            .toolbar(content: toolbar)
        }
        #endif
    }

    #if os(macOS)
    private var macPopoverBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(.saveSearchTitle)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Text(.returnToSave)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(.optionalPlaceholder, text: $store.savedSearch.name)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .name)
                        .onSubmit {
                            store.send(.confirmButtonTapped)
                        }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(.queryLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(text: $store.savedSearch.content, axis: .vertical) {
                        EmptyView()
                    }
                    .accessibilityLabel(.queryLabel)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled(true)
                    .focused($focusedField, equals: .content)
                    .onSubmit {
                        store.send(.confirmButtonTapped)
                    }
                }
            }

            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button(.RLocalizable.cancel, role: .cancel, action: dismiss.callAsFunction)
                    .buttonBorderShape(.capsule)
                    .keyboardShortcut(.cancelAction)

                Button(.saveAction) {
                    store.send(.confirmButtonTapped)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14)
        .frame(width: 300)
        .defaultFocus($focusedField, .name)
        .onExitCommand(perform: dismiss.callAsFunction)
    }
    #endif

    private func toolbar() -> some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .cancel, action: dismiss.callAsFunction)
        }
    }
}

#if os(macOS)
public struct MacSaveSearchPopoverModifier<PopoverContent: View>: ViewModifier {
    @Binding private var store: StoreOf<NewSavedSearchReducer>?
    private let popoverContent: (NewSavedSearchView) -> PopoverContent

    public init(
        store: Binding<StoreOf<NewSavedSearchReducer>?>,
        @ViewBuilder content: @escaping (NewSavedSearchView) -> PopoverContent
    ) {
        _store = store
        popoverContent = content
    }

    public func body(content: Content) -> some View {
        content.popover(isPresented: Binding($store), attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
            if let saveStore = store {
                popoverContent(NewSavedSearchView(store: saveStore))
            }
        }
    }
}

extension View {
    /// Presents `NewSavedSearchView` as a macOS Safari-bookmark-style popover anchored beneath Save Search.
    public func macSaveSearchPopover<PopoverContent: View>(
        store: Binding<StoreOf<NewSavedSearchReducer>?>,
        @ViewBuilder content: @escaping (NewSavedSearchView) -> PopoverContent
    ) -> ModifiedContent<Self, MacSaveSearchPopoverModifier<PopoverContent>> {
        modifier(MacSaveSearchPopoverModifier(store: store, content: content))
    }
}
#endif

#Preview("Prefilled") {
    NewSavedSearchView(
        store: .init(
            initialState: NewSavedSearchReducer.State(id: UUID(), keyword: "language:english"),
            reducer: NewSavedSearchReducer.init
        )
    )
}
