import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

struct FilterRulesView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var accessibilityFocus: FilterRulesFocusTarget?
    @FocusState private var keyboardFocus: FilterRulesFocusTarget?
    @State private var focusedRuleTracker = FocusedRuleTracker()
    @State private var hasSystemFocusedRule = false
    @Bindable private var store: StoreOf<FilterRulesReducer>

    init(store: StoreOf<FilterRulesReducer>) {
        self.store = store
    }

    var body: some View {
        container
            #if os(macOS)
            .onDeleteCommand(perform: deleteFocusedRule)
            .onKeyPress(keys: [.delete, .deleteForward]) { _ in
                guard canDeleteFocusedRule else { return .ignored }
                deleteFocusedRule()
                return .handled
            }
            #endif
            .overlay {
                if store.isEmpty {
                    FilterRulesEmptyState(
                        accessibilityFocus: $accessibilityFocus,
                        keyboardFocus: $keyboardFocus,
                        addAction: { store.send(.emptyStateAddTapped) }
                    )
                }
            }
            .background { focusedRuleDeleteShortcut }
            .animation(reduceMotion ? nil : .default, value: store.rules)
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationTitle(.filterRules)
            .toolbar {
                ToolbarItem(placement: .platformTopBarTrailing) {
                    Button {
                        store.send(.addTapped)
                    } label: {
                        Label(.filterRulesAdd, systemSymbol: .plus)
                    }
                    .keyboardShortcut("n")
                    .focused($keyboardFocus, equals: .add)
                    .accessibilityFocused($accessibilityFocus, equals: .add)
                }
            }
            .sheet(item: $store.scope(\.$editor, action: \.editor)) { editorStore in
                FilterRuleEditorView(store: editorStore)
            }
            .onChange(of: store.focusRequest) {
                guard let target = store.focusRequest else { return }
                accessibilityFocus = target
                keyboardFocus = target == .emptyAdd ? .empty : target
                store.send(.focusRequestHandled)
            }
    }

    @ContentBuilder private var container: some View {
        #if os(macOS)
        Form {
            rulesSection
        }
        .formStyle(.grouped)
        #else
        List {
            rulesSection
        }
        .scrollContentBackground(.hidden)
        .background(Color(system: .groupedBackground))
        #endif
    }

    @ContentBuilder private var rulesSection: some View {
        if !store.isEmpty {
            Section {
                ForEach(store.rules) { rule in
                    FilterRuleRow(
                        rule: rule,
                        accessibilityFocus: $accessibilityFocus,
                        keyboardFocus: $keyboardFocus,
                        editAction: { store.send(.editTapped(id: rule.id)) },
                        deleteAction: { delete(rule) }
                    )
                }
            } footer: {
                Text(.filterRulesFooter)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func delete(_ rule: SiteFilterRule) {
        let target = FilterRulesReducer.focusTarget(afterDeleting: rule.id, in: store.rules)
        store.send(.deleteTapped(id: rule.id))
        accessibilityFocus = target
        keyboardFocus = target
    }

    private var canDeleteFocusedRule: Bool {
        #if os(iOS)
        store.editor == nil && !store.isEmpty && hasSystemFocusedRule
        #else
        FilterRulesReducer.focusedRule(for: keyboardFocus, in: store.rules, editorPresented: store.editor != nil) != nil
        #endif
    }

    private func deleteFocusedRule() {
        guard store.editor == nil else { return }
        #if os(iOS)
        let id = focusedRuleTracker.currentRuleID()
        let rule = id.flatMap({ targetID in store.rules.first(where: { $0.id == targetID }) })
        #else
        let rule = FilterRulesReducer.focusedRule(
            for: keyboardFocus, in: store.rules, editorPresented: store.editor != nil
        )
        #endif
        guard let rule else { return }
        delete(rule)
    }

    private var focusedRuleDeleteShortcut: some View {
        ZStack {
            FocusedRuleObserver(
                tracker: focusedRuleTracker,
                isEnabled: store.editor == nil && !store.isEmpty,
                resolveID: FilterRulesReducer.ruleID(forFocusIdentifier:),
                onFocusPresenceChange: { hasSystemFocusedRule = $0 }
            )
            if canDeleteFocusedRule {
                Button(.RLocalizable.delete, action: deleteFocusedRule)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .frame(width: 0, height: 0)
                    .opacity(0.01)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

private struct FilterRuleRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let rule: SiteFilterRule
    let accessibilityFocus: AccessibilityFocusState<FilterRulesFocusTarget?>.Binding
    let keyboardFocus: FocusState<FilterRulesFocusTarget?>.Binding
    let editAction: () -> Void
    let deleteAction: () -> Void

    var body: some View {
        Button(action: editAction) {
            VStack(alignment: .leading, spacing: dynamicTypeSize.isAccessibilitySize ? 4 : 2) {
                Text(verbatim: rule.displayValue)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(nil)
                Text(rule.kind.label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
        .foregroundStyle(.primary)
        .cellRowHover()
        .focused(keyboardFocus, equals: .rule(rule.id))
        .accessibilityFocused(accessibilityFocus, equals: .rule(rule.id))
        .accessibilityIdentifier(FilterRulesReducer.ruleRowIdentifier(for: rule.id))
        .accessibilityLabel(rule.kind.label)
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(.filterRulesAccessibilityRowHint)
        .accessibilityAction(named: .RLocalizable.edit, editAction)
        .accessibilityAction(named: .RLocalizable.delete, deleteAction)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive, action: deleteAction) {
                Label(.RLocalizable.delete, systemSymbol: .trash)
            }
        }
        .contextMenu {
            Button(action: editAction) {
                Label(.RLocalizable.edit, systemSymbol: .squareAndPencil)
            }
            Button(role: .destructive, action: deleteAction) {
                Label(.RLocalizable.delete, systemSymbol: .trash)
            }
        }
    }

    private var accessibilityValue: String {
        guard rule.kind == .tag, case .success(let key) = SiteFilterTagKey.parse(rule.value) else {
            return rule.displayValue
        }
        return String(localized: .filterRulesAccessibilityRowValue(key.tag, String(localized: key.namespace.value)))
    }
}

private struct FilterRulesEmptyState: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let accessibilityFocus: AccessibilityFocusState<FilterRulesFocusTarget?>.Binding
    let keyboardFocus: FocusState<FilterRulesFocusTarget?>.Binding
    let addAction: () -> Void

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ViewThatFits(in: .vertical) {
                content
                ScrollView {
                    content
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        } else {
            content
        }
    }

    private var content: some View {
        ContentUnavailableView {
            Label {
                FilterRulesEmptyTitle()
                    .accessibilityFocused(accessibilityFocus, equals: .empty)
            } icon: {
                Image(systemSymbol: .eyeSlash)
            }
        } description: {
            Text(.filterRulesEmptyDescription)
        } actions: {
            Button(.filterRulesAdd, action: addAction)
                .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                .interactiveHover(.highlight, in: .capsule)
                .focused(keyboardFocus, equals: .empty)
                .accessibilityFocused(accessibilityFocus, equals: .emptyAdd)
                .padding()
        }
    }
}

private struct FilterRulesEmptyTitle: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var availableWidth: CGFloat = 0

    private let title = String(localized: .filterRulesEmptyTitle)

    var body: some View {
        Text(verbatim: guardedTitle)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                availableWidth = width
            }
            .accessibilityLabel(title)
    }

    private var guardedTitle: String {
        TitleWidowGuard.guarded(
            title, width: availableWidth, textStyle: .title3, bold: true, dynamicTypeSize: dynamicTypeSize
        )
    }
}

extension SiteFilterRuleKind {
    var label: LocalizedStringResource {
        switch self {
        case .titleKeyword: .filterRulesKindTitleKeyword
        case .uploader: .filterRulesKindUploader
        case .tag: .filterRulesKindTag
        case .namespace: .filterRulesKindNamespace
        }
    }
}

#Preview("Filter rules") {
    NavigationStack {
        FilterRulesView(store: .init(initialState: .init(), reducer: FilterRulesReducer.init))
    }
}
