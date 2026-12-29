import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct QuickSearchView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Bindable private var store: StoreOf<QuickSearchReducer>
    private let searchAction: (String) -> Void

    @FocusState private var focusedField: QuickSearchReducer.FocusField?
    #if os(macOS)
    @FocusState private var focusedSavedSearchID: SavedSearch.ID?
    #endif

    public init(store: StoreOf<QuickSearchReducer>, searchAction: @escaping (String) -> Void) {
        self.store = store
        self.searchAction = searchAction
    }

    /// A saved search's name is user-authored, so above the default size it carries no cap and wraps;
    /// at and below it the designed single line is kept. Edit mode is where the cap bit first — the
    /// reorder and delete controls take the width the name was living on — and the row's two
    /// members are already stacked, so lifting the cap is all the reflow either mode needs.
    private var nameLineLimit: Int? {
        dynamicTypeSize <= .large ? 1 : nil
    }

    /// The search text is the saved search: it is what tapping the row runs, so above the default size it
    /// keeps every character instead of losing the tail of a long query. At and below the default
    /// size the designed two-line budget is kept verbatim.
    private var contentLineLimit: Int? {
        dynamicTypeSize <= .large ? 2 : nil
    }

    /// Saved searches are inserted, deleted and reordered as whole rows, and edit mode slides the reorder and
    /// delete controls into every row — position motion, so both land instantly under Reduce Motion
    /// (D-29).
    private var listAnimation: Animation? {
        reduceMotion ? nil : .default
    }

    private var limitNotice: some View {
        ListNoticeView(notice: .savedSearchLimitDescription(limit: QuickSearchReducer.savedSearchLimit))
    }

    public var body: some View {
        NavigationStack {
            #if os(macOS)
            VStack(spacing: 0) {
                Text(.RLocalizable.quickSearch)
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 12)
                    .accessibilityAddTraits(.isHeader)

                savedSearchesContent

                Divider()
                HStack {
                    Button(.newSavedSearch) {
                        store.send(.newSavedSearchButtonTapped)
                    }
                    .disabled(store.isAtSavedSearchLimit)
                    Spacer()
                    Button(role: .cancel, action: dismiss.callAsFunction)
                        .keyboardShortcut(.cancelAction)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .animation(listAnimation, value: store.savedSearches)
            .synchronize($store.focusedField, $focusedField)
            .animation(listAnimation, value: store.listEditAnimationValue)
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationDestination(item: $store.editKind) { editSavedSearchView(for: $0) }
            #else
            savedSearchesContent
                .animation(listAnimation, value: store.savedSearches)
                .synchronize($store.focusedField, $focusedField)
                .environment(\.editMode, $store.listEditMode)
                .animation(listAnimation, value: store.listEditAnimationValue)
                .platformScrollEdgeEffect(.soft, for: .top)
                .toolbar(content: toolbar)
                .navigationDestination(item: $store.editKind) { editSavedSearchView(for: $0) }
                .navigationTitle(.RLocalizable.quickSearch)
            #endif
        }
    }

    @ContentBuilder private var savedSearchesContent: some View {
        if store.savedSearches.isEmpty {
            #if os(macOS)
            ZStack {
                VStack(spacing: 0) {
                    limitNotice
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal)
                        .padding(.top, 8)
                    Spacer(minLength: 0)
                }
                ErrorView(error: .notFound)
                    .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            #else
            ViewThatFits(in: .vertical) {
                VStack(spacing: 0) {
                    limitNotice
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                    ErrorView(error: .notFound)
                        .frame(maxWidth: .infinity)
                }
                ScrollView {
                    VStack(spacing: 0) {
                        limitNotice
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                        ErrorView(error: .notFound)
                            .frame(maxWidth: .infinity)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            #endif
        } else {
            List {
                // A leading list section, rather than a pinned top banner, keeps the navigation
                // title intact: the list is capped and the add button disables at the limit.
                #if os(macOS)
                limitNotice
                    .frame(maxWidth: .infinity, alignment: .center)
                #else
                limitNotice
                #endif

                ForEach(store.savedSearches) { savedSearch in
                    Button {
                        // Record the usage signal at the reducer seam, then run the host's search
                        // callback exactly as before — the callback and its argument are unchanged.
                        store.send(.savedSearchTapped)
                        searchAction(savedSearch.effectiveSearchText)
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            if !savedSearch.name.isEmpty, !savedSearch.content.isEmpty {
                                Text(savedSearch.name)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(nameLineLimit)
                            }
                            Text(savedSearch.effectiveSearchText)
                                .fontWeight(.medium)
                                .font(.title3)
                                .lineLimit(contentLineLimit)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.primary)
                        .tint(.primary)
                    }
                    .buttonStyle(.plain)
                    .swipeActions(edge: .trailing) {
                        Button {
                            store.send(.deleteSavedSearchButtonTapped(savedSearch))
                        } label: {
                            Label(.RLocalizable.delete, systemSymbol: .trash)
                                .labelStyle(.iconOnly)
                        }
                        .tint(.red)

                        Button {
                            store.send(.editSavedSearchButtonTapped(savedSearch))
                        } label: {
                            Label(.editSavedSearch, systemSymbol: .squareAndPencil)
                                .labelStyle(.iconOnly)
                        }
                    }
                    .withArrow(isVisible: !store.isListEditing)
                    .contextMenu {
                        Button {
                            store.send(.editSavedSearchButtonTapped(savedSearch))
                        } label: {
                            Label(.editSavedSearch, systemSymbol: .squareAndPencil)
                        }
                        Button(role: .destructive) {
                            store.send(.deleteSavedSearchButtonTapped(savedSearch))
                        } label: {
                            Label(.RLocalizable.delete, systemSymbol: .trash)
                        }
                    }
                    #if os(macOS)
                    .focused($focusedSavedSearchID, equals: savedSearch.id)
                    .onKeyPress(keys: [.delete, .deleteForward]) { _ in
                        guard store.editKind == nil, store.confirmationDialog == nil else { return .ignored }
                        store.send(.deleteSavedSearchButtonTapped(savedSearch))
                        return .handled
                    }
                    #endif
                    // On the row whose Delete was tapped, so the iPad's popover points at that row (C7).
                    .confirmationDialog(
                        $store.scope(\.[deleteConfirmationFor: savedSearch.id], action: \.confirmationDialog)
                    )
                    .padding(5)
                    .cellRowHover(store.isListEditing ? .cardRowEditing : .cardRow)
                }
                .onDelete { offsets in
                    store.send(.deleteSavedSearchWithOffsets(offsets))
                }
                .onMove { source, destination in
                    store.send(.moveSavedSearch(source: source, destination: destination))
                }
            }
            #if os(macOS)
            .onDeleteCommand {
                guard store.editKind == nil, store.confirmationDialog == nil,
                      let focusedSavedSearchID,
                      let savedSearch = store.savedSearches.first(where: { $0.id == focusedSavedSearchID })
                else { return }
                store.send(.deleteSavedSearchButtonTapped(savedSearch))
            }
            #endif
        }
    }

    #if !os(macOS)
    private func toolbar() -> some ToolbarContent {
        Group {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .cancel, action: dismiss.callAsFunction)
            }
            ToolbarItemGroup(placement: .platformTopBarTrailing) {
                Button {
                    store.send(.newSavedSearchButtonTapped)
                } label: {
                    Label(.newSavedSearch, systemSymbol: .plus)
                }
                .disabled(store.isAtSavedSearchLimit)
                Button {
                    store.send(.toggleListEditing)
                } label: {
                    Label(.RLocalizable.edit, systemSymbol: .pencilCircle)
                        .symbolVariant(store.isListEditing ? .fill : .none)
                }
            }
        }
    }
    #endif
    @ContentBuilder private func editSavedSearchView(for kind: QuickSearchReducer.SavedSearchEditKind) -> some View {
        EditSavedSearchView(
            title: kind == .new
                ? .newSavedSearch
                : .editSavedSearch,
            savedSearch: $store.editingSavedSearch,
            focusedField: $focusedField,
            confirmAction: {
                store.send(kind == .new ? .appendSavedSearch : .editSavedSearch)
            },
            tagTranslator: store.tagTranslator,
            setting: store.setting
        )
    }
}

extension QuickSearchView {
    // MARK: EditSavedSearchView
    struct EditSavedSearchView: View {
        private let title: LocalizedStringResource
        @Binding private var savedSearch: SavedSearch
        private let focusedField: FocusState<QuickSearchReducer.FocusField?>.Binding
        private let confirmAction: () -> Void
        private let tagTranslator: TagTranslator
        private let setting: Setting

        init(
            title: LocalizedStringResource, savedSearch: Binding<SavedSearch>,
            focusedField: FocusState<QuickSearchReducer.FocusField?>.Binding,
            confirmAction: @escaping () -> Void,
            tagTranslator: TagTranslator, setting: Setting
        ) {
            self.title = title
            _savedSearch = savedSearch
            self.focusedField = focusedField
            self.confirmAction = confirmAction
            self.tagTranslator = tagTranslator
            self.setting = setting
        }

        var body: some View {
            Form {
                Section(.name) {
                    TextField(.optionalPlaceholder, text: $savedSearch.name)
                        .submitLabel(.next).focused(focusedField, equals: .name)
                }
                Section(.searchTerms) {
                    // A vertical text field rather than a `TextEditor`: on iOS 27 a `TextEditor` in a form row
                    // keeps a one-line height without its text insets from the second presentation on, clipping
                    // the text. The field grows with its text and lines up with the Name field. The section
                    // header names it on screen, so it shows no placeholder (owner decision, 2026-11-23). A text
                    // field's label only ever becomes its placeholder, so the label is empty and VoiceOver gets the
                    // name from an explicit accessibility label.
                    TextField(text: $savedSearch.content, axis: .vertical) {
                        EmptyView()
                    }
                    .accessibilityLabel(.searchTerms)
                    .autocorrectionDisabled(true)
                    .platformTextInputAutocapitalization(.never)
                    .focused(focusedField, equals: .content)
                    // The field's text is left as typed (`.multilineField`): rewriting it while a Chinese or
                    // Japanese composition is open would break the composition.
                    TagSuggestionView(
                        keyword: $savedSearch.content,
                        translations: tagTranslator.translations,
                        showsImages: setting.showImagesInTags,
                        isEnabled: setting.showTagsSearchSuggestion,
                        source: .multilineField
                    )
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            #endif
            .platformScrollEdgeEffect(.soft, for: .top)
            .toolbar(content: toolbar)
            .onSubmit(of: .text, onTextFieldSubmitted)
            .navigationTitle(title)
        }

        /// Submitting the name moves on to the search terms; submitting anything else ends editing.
        private func onTextFieldSubmitted() {
            switch focusedField.wrappedValue {
            case .name:
                focusedField.wrappedValue = .content
            default:
                focusedField.wrappedValue = nil
            }
        }

        private func toolbar() -> some ToolbarContent {
            #if os(macOS)
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm, action: confirmAction)
            }
            #else
            ToolbarItemGroup(placement: .platformTopBarTrailing) {
                Button(role: .confirm, action: confirmAction)
            }
            #endif
        }
    }
}

#Preview("Initial") {
    QuickSearchView(
        store: .init(
            initialState: {
                let state = QuickSearchReducer.State()
                state.$savedSearches.withLock {
                    $0 = [
                        .init(name: "English Doujinshi", content: "language:english category:doujinshi"),
                        .init(name: "High Rated", content: "rating:5")
                    ]
                }
                return state
            }(),
            reducer: QuickSearchReducer.init
        ),
        searchAction: { _ in }
    )
}
