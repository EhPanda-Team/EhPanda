import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

struct FilterRuleEditorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @SharedReader(.tagTranslator) private var tagTranslator: TagTranslator
    @SharedReader(.setting) private var setting: Setting
    @FocusState private var focusedField: FilterRuleEditorReducer.Field?
    @Bindable private var store: StoreOf<FilterRuleEditorReducer>

    init(store: StoreOf<FilterRuleEditorReducer>) {
        self.store = store
    }

    var body: some View {
        NavigationStack {
            Form {
                ruleSection
                if !store.isNew {
                    Section {
                        Button(role: .destructive) {
                            store.send(.deleteTapped)
                        } label: {
                            Text(.filterRulesDeleteRule)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                        }
                        #if os(macOS)
                        .buttonStyle(.plain)
                        .foregroundStyle(.red)
                        #endif
                    }
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            #endif
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationTitle(store.isNew ? .filterRulesAddRule : .filterRulesEditRule)
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                #if os(macOS)
                ToolbarItem(placement: .cancellationAction) {
                    Button(.RLocalizable.cancel, role: .cancel) {
                        store.send(.closeTapped)
                    }
                    .keyboardShortcut(.cancelAction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.isNew ? .filterRulesActionAdd : .save) {
                        store.send(.confirmTapped)
                    }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!store.canConfirm)
                }
                #else
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) {
                        store.send(.closeTapped)
                    }
                    .keyboardShortcut(.cancelAction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        store.send(.confirmTapped)
                    }
                    .disabled(!store.canConfirm)
                    .accessibilityLabel(store.isNew ? .filterRulesActionAdd : .save)
                }
                #endif
            }
        }
        #if os(macOS)
        .frame(minWidth: 480, idealWidth: 480, minHeight: store.isNew ? 240 : 300)
        #endif
        .bind($store.focusedField, to: $focusedField)
        .onChange(of: store.announcementCount) {
            guard let error = store.announcedError else { return }
            AccessibilityNotification.Announcement(String(localized: error.message)).post()
        }
    }

    private var ruleSection: some View {
        Section {
            FilterRuleEditorRow(label: .filterRulesFieldKind) {
                FilterRuleChoice(
                    title: .filterRulesFieldKind,
                    selection: kindSelection,
                    values: SiteFilterRuleKind.allCases,
                    name: { String(localized: $0.label) }
                )
            }
            if store.kind == .namespace {
                FilterRuleEditorRow(label: .filterRulesFieldNamespace) {
                    FilterRuleChoice(
                        title: .filterRulesFieldNamespace,
                        selection: namespaceSelection,
                        values: TagNamespace.allCases,
                        name: { String(localized: $0.value) }
                    )
                }
            } else {
                FilterRuleEditorRow(label: store.kind.fieldLabel) {
                    valueField
                }
                if store.showsSuggestions {
                    TagSuggestionView(
                        tag: store.text,
                        siteSuggestions: [],
                        translations: tagTranslator.translations,
                        showsImages: setting.showImagesInTags,
                        choose: { store.send(.suggestionChosen($0)) }
                    )
                }
            }
        } footer: {
            footer
                .fixedSize(horizontal: false, vertical: true)
                .animation(reduceMotion ? nil : .default, value: store.error)
        }
    }

    @ViewBuilder private var valueField: some View {
        if store.kind == .tag {
            textField(axis: .horizontal)
                .focused($focusedField, equals: .tag)
        } else {
            textField(axis: .vertical)
                .focused($focusedField, equals: .text)
        }
    }

    private func textField(axis: Axis) -> some View {
        TextField(
            text: $store.text,
            prompt: Text(store.kind.prompt),
            axis: axis
        ) {
            Text(store.kind.fieldLabel)
        }
        .accessibilityLabel(store.kind.fieldLabel)
        .platformTextInputAutocapitalization(.never)
        .autocorrectionDisabled(true)
        .submitLabel(.done)
        .onSubmit {
            store.send(.submitted)
        }
    }

    @ViewBuilder private var footer: some View {
        if let error = store.error {
            Label(error.message, systemSymbol: .exclamationmarkCircleFill)
                .foregroundStyle(.red)
        } else {
            Text(store.kind.helper)
        }
    }

    private var kindSelection: Binding<SiteFilterRuleKind> {
        $store.kind.sending(\.kindChanged)
    }

    private var namespaceSelection: Binding<TagNamespace> {
        $store.namespace.sending(\.namespaceChanged)
    }
}

private struct FilterRuleChoice<Value: Hashable>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: LocalizedStringResource
    let selection: Binding<Value>
    let values: [Value]
    let name: (Value) -> String

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Menu {
                picker
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(name(selection.wrappedValue))
                        .multilineTextAlignment(.leading)
                    Image(systemSymbol: .chevronUpChevronDown)
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityLabel(title)
            .accessibilityValue(name(selection.wrappedValue))
        } else {
            picker
                .pickerStyle(.menu)
        }
    }

    private var picker: some View {
        Picker(selection: selection) {
            ForEach(values, id: \.self) { value in
                Text(name(value)).tag(value)
            }
        } label: {
            Text(title)
        }
    }
}

private struct FilterRuleEditorRow<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let label: LocalizedStringResource
    @ViewBuilder let content: Content

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                Text(label)
                    .accessibilityHidden(true)
                content
                    .labelsHidden()
            }
        } else {
            LabeledContent {
                content
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
            } label: {
                Text(label)
            }
        }
    }
}

extension FilterRuleEditorReducer.ValidationError {
    var message: LocalizedStringResource {
        switch self {
        case .invalidTag: .filterRulesValidationInvalidTag
        case .unknownNamespace: .filterRulesValidationUnknownNamespace
        case .duplicate: .filterRulesValidationDuplicate
        }
    }
}

extension SiteFilterRuleKind {
    var fieldLabel: LocalizedStringResource {
        switch self {
        case .titleKeyword: .filterRulesFieldKeyword
        case .uploader: .filterRulesFieldUploader
        case .tag: .filterRulesFieldTag
        case .namespace: .filterRulesFieldNamespace
        }
    }

    var prompt: LocalizedStringResource {
        switch self {
        case .titleKeyword: .filterRulesPromptKeyword
        case .uploader: .filterRulesPromptUploader
        case .tag, .namespace: .filterRulesPromptTag
        }
    }

    var helper: LocalizedStringResource {
        switch self {
        case .titleKeyword: .filterRulesHelperKeyword
        case .uploader: .filterRulesHelperUploader
        case .tag: .filterRulesHelperTag
        case .namespace: .filterRulesHelperNamespace
        }
    }
}

#Preview("New rule") {
    FilterRuleEditorView(store: .init(initialState: .init(), reducer: FilterRuleEditorReducer.init))
}
