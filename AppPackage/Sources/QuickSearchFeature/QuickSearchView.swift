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
    @State private var hoveredSavedSearchID: SavedSearch.ID?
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
        #if os(macOS)
        macPopoverBody
        #else
        NavigationStack {
            savedSearchesContent
                .animation(listAnimation, value: store.savedSearches)
                .synchronize($store.focusedField, $focusedField)
                .environment(\.editMode, $store.listEditMode)
                .animation(listAnimation, value: store.listEditAnimationValue)
                .platformScrollEdgeEffect(.soft, for: .top)
                .toolbar(content: toolbar)
                .navigationDestination(item: $store.editKind) { editSavedSearchView(for: $0) }
                .navigationTitle(.RLocalizable.quickSearch)
        }
        #endif
    }

    #if os(macOS)
    @ViewBuilder private var macPopoverBody: some View {
        Group {
            if let editKind = store.editKind {
                macInlineEditor(for: editKind)
            } else {
                macSavedSearchesListBody
            }
        }
        .frame(width: 320)
        .frame(maxHeight: 360)
        .animation(listAnimation, value: store.editKind)
        .animation(listAnimation, value: store.savedSearches)
        .synchronize($store.focusedField, $focusedField)
        .onExitCommand {
            if store.editKind != nil {
                store.editKind = nil
            } else {
                dismiss()
            }
        }
    }

    private var macSavedSearchesListBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(.RLocalizable.quickSearch)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)

                Spacer(minLength: 4)

                Text(.savedCountOfLimit(
                    count: store.savedSearches.count,
                    limit: QuickSearchReducer.savedSearchLimit
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()

                Button {
                    store.send(.newSavedSearchButtonTapped)
                } label: {
                    Image(systemSymbol: .plus)
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 24, height: 24)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .interactiveHover(.highlight, in: .circle)
                .disabled(store.isAtSavedSearchLimit)
                .accessibilityLabel(.newSavedSearch)
                .help(.newSavedSearch)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider()

            if store.savedSearches.isEmpty {
                VStack(spacing: 8) {
                    ErrorView(error: .notFound)
                        .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
            } else {
                List {
                    ForEach(store.savedSearches) { savedSearch in
                        macSavedSearchRow(savedSearch)
                            .listRowInsets(.init(top: 3, leading: 8, bottom: 3, trailing: 8))
                            .listRowSeparator(.hidden)
                    }
                    .onMove { source, destination in
                        store.send(.moveSavedSearch(source: source, destination: destination))
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .platformScrollEdgeEffect(.soft, for: .top)
                .onMoveCommand { direction in
                    moveFocusedSavedSearch(direction: direction)
                }
                .onDeleteCommand {
                    guard store.editKind == nil, store.confirmationDialog == nil,
                          let focusedSavedSearchID,
                          let savedSearch = store.savedSearches.first(where: { $0.id == focusedSavedSearchID })
                    else { return }
                    store.send(.deleteSavedSearchButtonTapped(savedSearch))
                }
            }

            Divider()

            Text(.quickSearchFooterHint)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
        }
    }

    private func macSavedSearchRow(_ savedSearch: SavedSearch) -> some View {
        let isHovered = hoveredSavedSearchID == savedSearch.id
        return Button {
            store.send(.savedSearchTapped)
            searchAction(savedSearch.effectiveSearchText)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                if !savedSearch.name.isEmpty, !savedSearch.content.isEmpty {
                    Text(savedSearch.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Text(savedSearch.effectiveSearchText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                isHovered ? Color.accentColor.opacity(0.12) : Color.clear,
                in: .rect(cornerRadius: 6, style: .continuous)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if hovering {
                hoveredSavedSearchID = savedSearch.id
            } else if hoveredSavedSearchID == savedSearch.id {
                hoveredSavedSearchID = nil
            }
        }
        .focused($focusedSavedSearchID, equals: savedSearch.id)
        .onKeyPress(keys: [.delete, .deleteForward]) { _ in
            guard store.editKind == nil, store.confirmationDialog == nil else { return .ignored }
            store.send(.deleteSavedSearchButtonTapped(savedSearch))
            return .handled
        }
        .contextMenu {
            Button {
                store.send(.editSavedSearchButtonTapped(savedSearch))
            } label: {
                Label(.RLocalizable.edit, systemSymbol: .squareAndPencil)
            }
            Button(role: .destructive) {
                store.send(.deleteSavedSearchButtonTapped(savedSearch))
            } label: {
                Label(.RLocalizable.delete, systemSymbol: .trash)
            }
        }
        .confirmationDialog(
            $store.scope(\.[deleteConfirmationFor: savedSearch.id], action: \.confirmationDialog)
        )
    }

    private func moveFocusedSavedSearch(direction: MoveCommandDirection) {
        let items = store.savedSearches
        guard !items.isEmpty else { return }
        guard let currentID = focusedSavedSearchID,
              let currentIndex = items.firstIndex(where: { $0.id == currentID }) else {
            focusedSavedSearchID = items.first?.id
            return
        }
        switch direction {
        case .up:
            let prev = items.index(before: currentIndex)
            if prev >= items.startIndex {
                focusedSavedSearchID = items[prev].id
            }
        case .down:
            let next = items.index(after: currentIndex)
            if next < items.endIndex {
                focusedSavedSearchID = items[next].id
            }
        default:
            break
        }
    }

    private func macInlineEditor(for kind: QuickSearchReducer.SavedSearchEditKind) -> some View {
        let title: LocalizedStringResource = kind == .new ? .newSavedSearch : .editSavedSearch
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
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
                    TextField(.optionalPlaceholder, text: $store.editingSavedSearch.name)
                        .textFieldStyle(.roundedBorder)
                        .focused($focusedField, equals: .name)
                        .onSubmit {
                            focusedField = .content
                        }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(.queryLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(text: $store.editingSavedSearch.content, axis: .vertical) {
                        EmptyView()
                    }
                    .accessibilityLabel(.searchTerms)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled(true)
                    .focused($focusedField, equals: .content)
                    .onSubmit {
                        store.send(kind == .new ? .appendSavedSearch : .editSavedSearch)
                    }

                    TagSuggestionView(
                        keyword: $store.editingSavedSearch.content,
                        translations: store.tagTranslator.translations,
                        showsImages: store.setting.showImagesInTags,
                        isEnabled: store.setting.showTagsSearchSuggestion,
                        source: .multilineField
                    )
                }
            }

            HStack(spacing: 8) {
                Spacer(minLength: 0)
                Button(.RLocalizable.cancel) {
                    store.editKind = nil
                }
                .buttonBorderShape(.capsule)

                Button(.saveAction) {
                    store.send(kind == .new ? .appendSavedSearch : .editSavedSearch)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14)
        .defaultFocus($focusedField, .name)
    }
    #endif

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

#if os(macOS)
public struct MacQuickSearchPopoverModifier<PopoverContent: View>: ViewModifier {
    @Binding private var store: StoreOf<QuickSearchReducer>?
    private let searchAction: (String) -> Void
    private let popoverContent: (QuickSearchView) -> PopoverContent

    public init(
        store: Binding<StoreOf<QuickSearchReducer>?>,
        searchAction: @escaping (String) -> Void,
        @ViewBuilder content: @escaping (QuickSearchView) -> PopoverContent
    ) {
        _store = store
        self.searchAction = searchAction
        popoverContent = content
    }

    public func body(content: Content) -> some View {
        content.popover(isPresented: Binding($store), attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
            if let quickSearchStore = store {
                popoverContent(QuickSearchView(store: quickSearchStore, searchAction: searchAction))
            }
        }
    }
}

extension View {
    /// Presents `QuickSearchView` as a macOS toolbar popover anchored directly beneath the Quick Search button.
    public func macQuickSearchPopover<PopoverContent: View>(
        store: Binding<StoreOf<QuickSearchReducer>?>,
        searchAction: @escaping (String) -> Void,
        @ViewBuilder content: @escaping (QuickSearchView) -> PopoverContent
    ) -> ModifiedContent<Self, MacQuickSearchPopoverModifier<PopoverContent>> {
        modifier(
            MacQuickSearchPopoverModifier(
                store: store,
                searchAction: searchAction,
                content: content
            )
        )
    }
}
#endif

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
