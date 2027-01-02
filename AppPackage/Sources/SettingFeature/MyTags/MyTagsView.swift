import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import MyTagEditor
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI
import SystemNotification

/// The My Tags page (port of PR 462 item 10, design approved 2026-11-22): the tag set (its picker, Enabled and default
/// colour, New Tag Set, Rename Tag Set, and Delete Tag Set while the site offers it) and its tags, one row each; a row
/// opens Edit Tag and a trailing swipe removes the tag. Add Tag sits in the toolbar. Signed out, or once the site
/// answers as signed out, it shows Log In; loading, the loading view; failed, the error with Open in Browser. A row's
/// context menu shows the tag's galleries, edits the tag and removes it at once (quick 261126-wzj). Select starts
/// select mode (quick 261126-wzj).
struct MyTagsView: View {
    @Bindable private var store: StoreOf<MyTagsReducer>
    @SharedReader(.didLogin) private var didLogin: Bool

    init(store: StoreOf<MyTagsReducer>) {
        self.store = store
    }

    var body: some View {
        content
            .platformScrollEdgeEffect(.soft, for: .top)
            .toolbar(content: toolbar)
            // Select mode hides the tab bar and the back button and takes the inline title (J-2, P-13 of quick
            // 261126-wzj).
            #if !os(macOS)
            // The macOS sidebar has no tab bar to hide; Phase 26 designs macOS navigation and Phase 28 its selection.
            .toolbar(store.isSelecting ? .hidden : .automatic, for: .tabBar)
            #endif
            .platformNavigationBarBackButtonHidden(store.isSelecting)
            .toast($store.scope(\.$toast, action: \.toast))
            .sheet(item: $store.scope(\.$destination, action: \.destination).editor) { store in
                MyTagEditorView(store: store)
                    .privacyMask()
            }
            .sheet(item: $store.browserURL.sending(\.browserChanged), id: \.absoluteString) { url in
                SiteSessionPageSheet(url: url.wrappedValue)
            }
            .navigationTitle(title)
            .toolbarTitleDisplayMode(store.isSelecting ? .inline : .automatic)
    }

    private var title: LocalizedStringResource {
        guard store.isSelecting else { return .myTags }
        guard !store.selectedTagIDs.isEmpty else { return .myTagsSelectTags }
        return .myTagsSelectedCount(count: store.selectedTagIDs.count)
    }

    /// The page in its state: Log In signed out or once the site answers as signed out (W-5 of quick 261126-wzf), the
    /// error with Open in Browser, the set's form, else loading.
    @ContentBuilder private var content: some View {
        if !didLogin || store.isSessionExpired {
            NotLoginView(action: { store.send(.delegate(.pushLogin)) })
        } else if case .failed(let error) = store.loadingState {
            ErrorView(
                error: error,
                secondaryTitle: .RLocalizable.openInBrowser,
                secondaryAction: { store.send(.openInBrowserTapped) },
                action: { store.send(.fetchMyTags) }
            )
        } else {
            SkeletonSwapView(
                isShowingSkeleton: Self.showsSkeleton(
                    didLogin: didLogin,
                    isSessionExpired: store.isSessionExpired,
                    hasSelectedTagSet: store.selectedTagSet != nil,
                    loadingState: store.loadingState
                )
            ) {
                MyTagsSkeletonView()
            } content: {
                if let tagSet = store.selectedTagSet {
                    list(tagSet)
                }
            }
        }
    }

    static func showsSkeleton(
        didLogin: Bool,
        isSessionExpired: Bool,
        hasSelectedTagSet: Bool,
        loadingState: LoadingState
    ) -> Bool {
        didLogin && !isSessionExpired && !hasSelectedTagSet && loadingState == .loading
    }

    /// Add Tag needs a signed-in, loaded page with a tag set to add to.
    private var canAddTag: Bool {
        didLogin && store.loadingState == .idle && store.selectedTagSet != nil
    }

    /// Select shows while the set has tags (J-2).
    private var showsSelect: Bool {
        didLogin && store.loadingState == .idle && store.selectedTagSet?.tags.isEmpty == false
    }

    @ToolbarContentBuilder
    private func toolbar() -> some ToolbarContent {
        if store.isSelecting {
            ToolbarItem(placement: .platformTopBarLeading) {
                Button(store.areAllTagsSelected ? .RLocalizable.myTagsDeselectAll : .myTagsSelectAll) {
                    store.send(store.areAllTagsSelected ? .deselectAllTapped : .selectAllTapped)
                }
                // J-6.
                .disabled(store.isChangingSelectedTags)
            }
            ToolbarItem(placement: .confirmationAction) {
                // Done, the system's confirm button (P-2).
                Button(role: .confirm) {
                    withAnimation(.default) { _ = store.send(.selectDoneTapped) }
                }
                // J-6.
                .disabled(store.isChangingSelectedTags)
            }
            ToolbarItem(placement: .platformBottomBar) {
                // While its move is on its way a progress view takes Move's place and reads its label; a failed
                // move's alert shows on Move once it is back (J-8, J-3 of quick 261126-wzj).
                if store.selectedTagsRequest == .move {
                    ProgressView()
                        #if os(macOS)
                        .controlSize(.small)
                        #endif
                        .accessibilityLabel(.RLocalizable.myTagsMove)
                } else {
                    moveMenu
                }
            }
            #if !os(visionOS)
            // visionOS has no toolbar spacer; Phase 33 designs its bars.
            ToolbarSpacer(.flexible, placement: .platformBottomBar)
            #endif
            ToolbarItem(placement: .platformBottomBar) {
                // While its delete is on its way a progress view takes Delete's place and reads its label; the
                // confirmation's own Delete started it, and a failed delete's alert shows on Delete once it is back
                // (J-8, J-4 of quick 261126-wzj).
                if store.selectedTagsRequest == .delete {
                    ProgressView()
                        #if os(macOS)
                        .controlSize(.small)
                        #endif
                        .accessibilityLabel(.RLocalizable.delete)
                } else {
                    deleteButton
                }
            }
        } else {
            if showsSelect {
                ToolbarItem(placement: .primaryAction) {
                    Button(.RLocalizable.myTagsSelect) {
                        withAnimation(.default) { _ = store.send(.selectTapped) }
                    }
                    .disabled(store.isChangingTagSets)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    store.send(.addTagTapped)
                } label: {
                    Label(.RLocalizable.myTagsAddTag, systemSymbol: .plus)
                }
                .disabled(!canAddTag)
            }
        }
    }

    private var moveMenu: some View {
        Menu {
            Section(.myTagsMoveTo) {
                ForEach(store.moveTargets) { tagSet in
                    Button {
                        store.send(.moveTagsTapped(toTagSetID: tagSet.id))
                    } label: {
                        Text(tagSet.name)
                        Text(tagSet.tagCount == 0 ? .myTagsNoTags : .myTagsTagCount(count: tagSet.tagCount))
                    }
                }
            }
        } label: {
            Label(.RLocalizable.myTagsMove, systemSymbol: .folder)
        }
        #if os(macOS)
        .menuIndicator(.hidden)
        #endif
        .disabled(!store.canMoveTags)
        // On the control whose move failed (AGENTS.md dialog placement); the bar stays in select mode, so it does
        // (J-3).
        .appAlert(alert(for: .moveTags))
    }

    private var deleteButton: some View {
        Button {
            store.send(.deleteTagsTapped)
        } label: {
            Label(.RLocalizable.delete, systemSymbol: .trash)
        }
        .disabled(!store.canDeleteTags)
        // On the button that opens them, the confirmation and its failure alert (AGENTS.md dialog placement): on iPad
        // the confirmation is a popover whose arrow points at this button (J-4).
        .confirmationDialog($store.scope(\.$deleteTagsDialog, action: \.deleteTagsDialog))
        .appAlert(alert(for: .deleteTags))
    }

    @ContentBuilder private func list(_ tagSet: MyTagSet) -> some View {
        #if os(macOS)
        Form {
            sections(tagSet)
        }
        .formStyle(.grouped)
        .refreshable {
            await store.send(.refresh).finish()
        }
        #else
        List(selection: $store.selectedTagIDs.sending(\.tagSelectionChanged)) {
            sections(tagSet)
        }
        // A List, not a Form, which takes no selection; edit mode is select mode's own (P-7 of quick 261126-wzj).
        .platformInsetGroupedListStyle()
        .environment(\.editMode, .constant(store.isSelecting ? .active : .inactive))
        .refreshable {
            await store.send(.refresh).finish()
        }
        #endif
    }

    @ContentBuilder private func sections(_ tagSet: MyTagSet) -> some View {
        Section {
            Picker(.myTagsTagSet, selection: $store.selectedTagSetID.sending(\.tagSetSelected)) {
                ForEach(store.user.myTags?.tagSets ?? []) { option in
                    Text(option.name).tag(option.id)
                }
            }
            .pickerStyle(.menu)
            AppToggle(.myTagsEnabled, isOn: $store.isTagSetEnabled.sending(\.enabledChanged))
                #if os(macOS)
                .toggleStyle(.switch)
                #endif
                // On the control whose request failed (AGENTS.md dialog placement).
                .appAlert(alert(for: .enabled))
            HexColorField(
                .myTagsDefaultColor,
                color: $store.tagSetColor.sending(\.defaultColorChanged),
                well: $store.tagSetWellColor.sending(\.defaultWellColorChanged),
                prompt: nil
            )
            .appAlert(alert(for: .defaultColor))
            Button {
                store.send(.newTagSetTapped)
            } label: {
                Text(.myTagsNewTagSet)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            #endif
            .disabled(store.isChangingTagSets)
            // On the row that opens them, the name alert and its failure alert (AGENTS.md dialog placement).
            .appAlert(
                $store.scope(\.$newTagSetAlert, action: \.newTagSetAlert),
                text: $store.newTagSetName.sending(\.newTagSetNameChanged)
            )
            .appAlert(alert(for: .newTagSet))
            Button {
                store.send(.renameTagSetTapped)
            } label: {
                Text(.myTagsRenameTagSet)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            #endif
            .disabled(store.isChangingTagSets)
            // On the row that opens them, the rename alert and its failure alert (AGENTS.md dialog placement).
            .appAlert(
                $store.scope(\.$renameTagSetAlert, action: \.renameTagSetAlert),
                text: $store.renameTagSetName.sending(\.renameTagSetNameChanged)
            )
            .appAlert(alert(for: .renameTagSet))
            // Shown while the set's page offers deleting it, and kept, disabled, while its own failure alert is up
            // (U-2a), so a refusal whose answer withdraws the offer is still seen on this row.
            if store.showsDeleteTagSetRow {
                Button(role: .destructive) {
                    store.send(.deleteTagSetTapped)
                } label: {
                    Text(.myTagsDeleteTagSet)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                #if os(macOS)
                .buttonStyle(.plain)
                .foregroundStyle(.red)
                #endif
                .disabled(store.isChangingTagSets || !store.canDeleteTagSet)
                // On the row that opens them, the confirmation and its failure alert (AGENTS.md dialog
                // placement): on iPad the confirmation is a popover whose arrow points at this row.
                .confirmationDialog($store.scope(\.$deleteTagSetDialog, action: \.deleteTagSetDialog))
                .appAlert(alert(for: .deleteTagSet))
            }
        } footer: {
            Text(.myTagsTagSetFooter)
                .fixedSize(horizontal: false, vertical: true)
        }
        // Its controls would drop the selection (J-2).
        .disabled(store.isSelecting)
        if tagSet.tags.isEmpty {
            Section {
                emptyTags
            }
        } else {
            Section(.tags) {
                ForEach(tagSet.tags) { tag in
                    tagRow(tag, in: tagSet)
                }
            }
        }
    }

    @ContentBuilder private func tagRow(_ tag: MyTag, in tagSet: MyTagSet) -> some View {
        if store.isSelecting {
            #if os(macOS)
            let isSelected = store.selectedTagIDs.contains(tag.id)
            Button {
                var updated = store.selectedTagIDs
                if isSelected {
                    updated.remove(tag.id)
                } else {
                    updated.insert(tag.id)
                }
                store.send(.tagSelectionChanged(updated))
            } label: {
                HStack(spacing: 10) {
                    Image(systemSymbol: isSelected ? .checkmarkCircleFill : .circle)
                        .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                        .font(.title3)
                        .accessibilityHidden(true)
                    MyTagRow(tag: tag, tagSetColor: tagSet.color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(store.isChangingSelectedTags)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .appAlert(alert(for: .tag(tag.id)))
            #else
            // A plain row: edit mode selects it on a tap, and only here is it tagged, so List selection never acts
            // outside select mode (P-7). A remove still on its way shows its alert here.
            MyTagRow(tag: tag, tagSetColor: tagSet.color)
                .accessibilityAddTraits(store.selectedTagIDs.contains(tag.id) ? .isSelected : [])
                .appAlert(alert(for: .tag(tag.id)))
                // The rows take no input while a move or a delete is on its way (J-8).
                .selectionDisabled(store.isChangingSelectedTags)
                .tag(tag.id)
            #endif
        } else {
            Button {
                store.send(.tagTapped(tag))
            } label: {
                MyTagRow(tag: tag, tagSetColor: tagSet.color)
                    .accessibilityHint(.myTagsRowHint)
                    .withArrow()
                    .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            #endif
            // A row that opens a page, not an action: the label's primary and secondary styles resolve against the
            // label colour instead of the button's tint, as the other Settings rows do.
            .foregroundStyle(.primary)
            .swipeActions(edge: .trailing) {
                // Not the destructive role, which would take the row out before the site answers; the row leaves
                // once the site's page no longer lists the tag.
                Button {
                    store.send(.removeTapped(tag))
                } label: {
                    Label(.RLocalizable.myTagsRemove, systemSymbol: .trash)
                }
                .tint(.red)
            }
            .contextMenu {
                Button {
                    withAnimation(.default) { _ = store.send(.selectTagTapped(tag)) }
                } label: {
                    Label(.RLocalizable.myTagsSelect, systemSymbol: .checkmarkCircle)
                }
                .disabled(store.isChangingTagSets)
                Divider()
                Button {
                    store.send(.tagTapped(tag))
                } label: {
                    Label(.RLocalizable.edit, systemSymbol: .squareAndPencil)
                }
                Button {
                    store.send(.showGalleriesTapped(tag))
                } label: {
                    Label(.myTagsShowGalleries, systemSymbol: .magnifyingglass)
                }
                Divider()
                Button(role: .destructive) {
                    store.send(.removeTapped(tag))
                } label: {
                    Label(.RLocalizable.myTagsRemove, systemSymbol: .trash)
                }
            }
            // VoiceOver's custom action for Show Galleries (design section 21); Remove is the swipe's.
            .accessibilityAction(named: .myTagsShowGalleries) {
                store.send(.showGalleriesTapped(tag))
            }
            // On the row whose request failed (AGENTS.md dialog placement).
            .appAlert(alert(for: .tag(tag.id)))
        }
    }

    /// A set without tags (design MyTags-States, "Empty"): the unavailable view sits on the page's grouped background
    /// under the tag set section, not in a row's card, so its row draws no background; its Add Tag is the app's
    /// unavailable-view button (`NotLoginView`'s gray-tinted glass in its own padding).
    private var emptyTags: some View {
        ContentUnavailableView {
            Label(.myTagsEmptyTitle, systemSymbol: .tag)
        } description: {
            Text(.myTagsEmptyDescription)
        } actions: {
            Button(.RLocalizable.myTagsAddTag) {
                store.send(.addTagTapped)
            }
            .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
            .interactiveHover(.highlight, in: .capsule)
            .padding()
        }
        .listRowBackground(Color.clear)
    }

    /// The alert of a failed request, on the control that sent it; every other control's binding is nil.
    private func alert(for source: MyTagsReducer.AlertSource) -> Binding<Store<AppAlertState<Never>, Never>?> {
        guard store.alertSource == source else { return .constant(nil) }
        return $store.scope(\.$alert, action: \.alert)
    }
}
