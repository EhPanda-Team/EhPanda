import AppComponents
import AppModels
import AppTools
public import ComposableArchitecture
import Resources
public import SwiftUI

public struct FiltersView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss
    #if DEBUG
    @Environment(\.captureSystemOverlayVisibility) private var captureSystemOverlayVisibility
    #endif
    @Bindable private var store: StoreOf<FiltersReducer>

    @FocusState private var focusedBound: FiltersReducer.FocusedBound?

    public init(store: StoreOf<FiltersReducer>) {
        self.store = store
    }

    private var filter: Binding<Filter> {
        switch store.filterRange {
        case .search:
            return $store.searchFilter
        case .global:
            return $store.globalFilter
        case .watched:
            return $store.watchedFilter
        }
    }

    // MARK: FilterView
    public var body: some View {
        #if os(macOS)
        macPopoverBody
        #if DEBUG
        .persistentSystemOverlays(captureSystemOverlayVisibility ?? .automatic)
        #endif
        #else
        NavigationStack {
            filtersForm
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .cancel, action: dismiss.callAsFunction)
                    }
                }
                .navigationTitle(.RLocalizable.filters)
        }
        #if os(visionOS)
        .frame(minWidth: 640, idealWidth: 720, minHeight: 540, idealHeight: 640)
        #endif
        #if DEBUG
        .persistentSystemOverlays(captureSystemOverlayVisibility ?? .automatic)
        #endif
        #endif
    }

    #if os(macOS)
    private var macPopoverBody: some View {
        let activeFilter = filter
        let categoryBindings: [Binding<Bool>] = [
            activeFilter.doujinshi, activeFilter.manga, activeFilter.artistCG,
            activeFilter.gameCG, activeFilter.western, activeFilter.nonH,
            activeFilter.imageSet, activeFilter.cosplay, activeFilter.asianPorn,
            activeFilter.misc
        ]

        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(.RLocalizable.filters)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Text(.savesImmediately)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Picker(.appliesTo, selection: $store.filterRange) {
                        ForEach(FilterRange.allCases) { range in
                            Text(range.value).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)

                    CategoryView(bindings: categoryBindings, macColumnCount: 2)

                    Divider()

                    Button(role: .destructive) {
                        store.send(.resetFiltersButtonTapped)
                    } label: {
                        Text(.resetFilters)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 2)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .confirmationDialog($store.scope(\.$confirmationDialog, action: \.confirmationDialog))
                    .cellRowHover()

                    Divider()

                    macPopoverToggle(.advancedSettings, isOn: activeFilter.advanced)

                    if activeFilter.wrappedValue.advanced {
                        VStack(alignment: .leading, spacing: 10) {
                            Divider()

                            macPopoverToggle(.requireGalleryTorrent, isOn: activeFilter.onlyWithTorrents)
                            macPopoverToggle(.browseExpungedGalleries, isOn: activeFilter.expungedGalleries)

                            Divider()

                            macPopoverToggle(.setMinimumRating, isOn: activeFilter.minRatingActivated)
                            HStack {
                                Text(.minimumRating)
                                    .font(.subheadline)
                                Spacer(minLength: 8)
                                Picker(.minimumRating, selection: activeFilter.minRating) {
                                    ForEach(Array(2...5), id: \.self) { number in
                                        Text(.RLocalizable.stars(count: number)).tag(number)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .controlSize(.small)
                            }
                            .disabled(!activeFilter.wrappedValue.minRatingActivated)

                            macPopoverToggle(.setPageRange, isOn: activeFilter.pageRangeActivated)
                                .disabled(focusedBound != nil)

                            HStack(spacing: 8) {
                                Text(.pageRange)
                                    .font(.subheadline)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                TextField(text: activeFilter.pageLowerBound, label: EmptyView.init)
                                    .accessibilityLabel(.pageRange)
                                    .textFieldStyle(.roundedBorder)
                                    .controlSize(.small)
                                    .frame(width: 56)
                                    .focused($focusedBound, equals: .lower)
                                    .submitLabel(.next)

                                Text(.Constant.rangeSeparator)
                                    .foregroundStyle(.secondary)

                                TextField(text: activeFilter.pageUpperBound, label: EmptyView.init)
                                    .accessibilityLabel(.pageRange)
                                    .textFieldStyle(.roundedBorder)
                                    .controlSize(.small)
                                    .frame(width: 56)
                                    .focused($focusedBound, equals: .upper)
                                    .submitLabel(.done)
                            }
                            .onSubmit {
                                store.send(.onTextFieldSubmitted)
                            }
                            .disabled(!activeFilter.wrappedValue.pageRangeActivated)

                            Divider()

                            macPopoverToggle(.disableLanguageFilter, isOn: activeFilter.disableLanguage)
                            macPopoverToggle(.disableUploaderFilter, isOn: activeFilter.disableUploader)
                            macPopoverToggle(.disableTagsFilter, isOn: activeFilter.disableTags)
                        }
                        .transition(reduceMotion ? .identity : .opacity.combined(with: .move(edge: .top)))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.automatic)
            .platformScrollEdgeEffect(.soft, for: .top)
        }
        .frame(width: 340)
        .frame(maxHeight: activeFilter.wrappedValue.advanced ? 520 : 392)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: activeFilter.wrappedValue.advanced)
        .synchronize($store.focusedBound, $focusedBound)
        .onExitCommand(perform: dismiss.callAsFunction)
    }

    private func macPopoverToggle(
        _ title: LocalizedStringResource,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)

            Toggle(title, isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .tint(.accentColor)
                .interactiveHover(.highlight, in: SwitchTrackHoverShape())
        }
    }
    #endif

    private var filtersForm: some View {
        Form {
            BasicSection(
                filter: filter, filterRange: $store.filterRange,
                resetFiltersDialogAction: { store.send(.resetFiltersButtonTapped) },
                confirmationDialog: $store.scope(\.$confirmationDialog, action: \.confirmationDialog)
            )
            AdvancedSection(
                filter: filter, focusedBound: $focusedBound,
                submitAction: { store.send(.onTextFieldSubmitted) }
            )
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .synchronize($store.focusedBound, $focusedBound)
    }
}

// MARK: BasicSection
private struct BasicSection: View {
    @Binding private var filter: Filter
    @Binding private var filterRange: FilterRange
    private let resetFiltersDialogAction: () -> Void
    private let confirmationDialog:
        Binding<Store<ConfirmationDialogState<FiltersReducer.Dialog>, FiltersReducer.Dialog>?>
    private var categoryBindings: [Binding<Bool>] { [
        $filter.doujinshi, $filter.manga, $filter.artistCG, $filter.gameCG, $filter.western,
        $filter.nonH, $filter.imageSet, $filter.cosplay, $filter.asianPorn, $filter.misc
    ] }

    init(
        filter: Binding<Filter>, filterRange: Binding<FilterRange>,
        resetFiltersDialogAction: @escaping () -> Void,
        confirmationDialog:
            Binding<Store<ConfirmationDialogState<FiltersReducer.Dialog>, FiltersReducer.Dialog>?>
    ) {
        _filter = filter
        _filterRange = filterRange
        self.resetFiltersDialogAction = resetFiltersDialogAction
        self.confirmationDialog = confirmationDialog
    }

    var body: some View {
        Section {
            Picker(.appliesTo, selection: $filterRange) {
                ForEach(FilterRange.allCases) { range in
                    Text(range.value).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            #if os(macOS)
            .frame(maxWidth: .infinity)
            #endif
            CategoryView(bindings: categoryBindings)
            Button(role: .destructive, action: resetFiltersDialogAction) {
                Text(.resetFilters)
                    .foregroundStyle(.red)
                    #if os(macOS)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                    #endif
            }
            #if os(macOS)
            .buttonStyle(.plain)
            #endif
            .confirmationDialog(confirmationDialog)
            .cellRowHover()
            AppToggle(.advancedSettings, isOn: $filter.advanced)
        }
    }
}

// MARK: AdvancedSection
private struct AdvancedSection: View {
    @Binding private var filter: Filter
    private let focusedBound: FocusState<FiltersReducer.FocusedBound?>.Binding
    private let submitAction: () -> Void

    init(
        filter: Binding<Filter>,
        focusedBound: FocusState<FiltersReducer.FocusedBound?>.Binding,
        submitAction: @escaping () -> Void
    ) {
        _filter = filter
        self.focusedBound = focusedBound
        self.submitAction = submitAction
    }

    var body: some View {
        Group {
            Section(.advanced) {
                AppToggle(.requireGalleryTorrent, isOn: $filter.onlyWithTorrents)
                AppToggle(.browseExpungedGalleries, isOn: $filter.expungedGalleries)
            }
            Section {
                AppToggle(.setMinimumRating, isOn: $filter.minRatingActivated)
                MinimumRatingSetter(minimum: $filter.minRating)
                    .disabled(!filter.minRatingActivated)
                AppToggle(.setPageRange, isOn: $filter.pageRangeActivated)
                    .disabled(focusedBound.wrappedValue != nil)
                PageRangeSetter(
                    lowerBound: $filter.pageLowerBound,
                    upperBound: $filter.pageUpperBound,
                    focusedBound: focusedBound,
                    submitAction: submitAction
                )
                .disabled(!filter.pageRangeActivated)
            }
            Section(.customFilters) {
                AppToggle(.disableLanguageFilter, isOn: $filter.disableLanguage)
                AppToggle(.disableUploaderFilter, isOn: $filter.disableUploader)
                AppToggle(.disableTagsFilter, isOn: $filter.disableTags)
            }
        }
        .disabled(!filter.advanced)
    }
}

// MARK: MinimumRatingSetter
private struct MinimumRatingSetter: View {
    @Binding private var minimum: Int

    init(minimum: Binding<Int>) {
        _minimum = minimum
    }

    var body: some View {
        Picker(.minimumRating, selection: $minimum) {
            ForEach(Array(2...5), id: \.self) { number in
                Text(.RLocalizable.stars(count: number)).tag(number)
            }
        }
        .pickerStyle(.menu)
        .cellRowHover()
    }
}

// MARK: PageRangeSetter
private struct PageRangeSetter: View {
    @Binding private var lowerBound: String
    @Binding private var upperBound: String
    private let focusedBound: FocusState<FiltersReducer.FocusedBound?>.Binding
    private let submitAction: () -> Void

    init(
        lowerBound: Binding<String>,
        upperBound: Binding<String>,
        focusedBound: FocusState<FiltersReducer.FocusedBound?>.Binding,
        submitAction: @escaping () -> Void
    ) {
        _lowerBound = lowerBound
        _upperBound = upperBound
        self.focusedBound = focusedBound
        self.submitAction = submitAction
    }

    var body: some View {
        HStack {
            Text(.pageRange)
                .frame(maxWidth: .infinity, alignment: .leading)

            SettingTextField(text: $lowerBound, title: .pageRange)
                .focused(focusedBound, equals: .lower)
                .submitLabel(.next)

            Text(.Constant.rangeSeparator)

            SettingTextField(text: $upperBound, title: .pageRange)
                .focused(focusedBound, equals: .upper)
                .submitLabel(.done)
        }
        .onSubmit(submitAction)
    }
}

// MARK: Definition
private struct TupleCategory: Identifiable {
    var id: String { category.rawValue }

    let isFiltered: Binding<Bool>
    let category: AppModels.Category
}

#if os(macOS)
public struct MacFiltersPopoverModifier<PopoverContent: View>: ViewModifier {
    @Binding private var store: StoreOf<FiltersReducer>?
    private let popoverContent: (FiltersView) -> PopoverContent

    public init(
        store: Binding<StoreOf<FiltersReducer>?>,
        @ViewBuilder content: @escaping (FiltersView) -> PopoverContent
    ) {
        _store = store
        popoverContent = content
    }

    public func body(content: Content) -> some View {
        content.popover(isPresented: Binding($store), attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
            if let filtersStore = store {
                popoverContent(FiltersView(store: filtersStore))
            }
        }
    }
}

extension View {
    /// Presents `FiltersView` as a macOS toolbar popover anchored directly beneath the Filters button.
    public func macFiltersPopover<PopoverContent: View>(
        store: Binding<StoreOf<FiltersReducer>?>,
        @ViewBuilder content: @escaping (FiltersView) -> PopoverContent
    ) -> ModifiedContent<Self, MacFiltersPopoverModifier<PopoverContent>> {
        modifier(MacFiltersPopoverModifier(store: store, content: content))
    }
}
#endif

#Preview("Initial") {
    FiltersView(store: .init(initialState: .init(), reducer: FiltersReducer.init))
}
