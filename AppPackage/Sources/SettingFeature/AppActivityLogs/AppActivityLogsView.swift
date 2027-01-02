import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import OSLog
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI

struct AppActivityLogsView: View {
    @Bindable private var store: StoreOf<AppActivityLogsReducer>

    #if !os(visionOS)
    @State private var keyword = ""
    #endif
    @State private var isRunPickerPresented = false

    init(store: StoreOf<AppActivityLogsReducer>) {
        self.store = store
    }

    var body: some View {
        logsContainer
            // The cover hides content only while a run's logs load (`revealed(_:)`'s contract: hidden as a whole while
            // it loads). It used to follow emptiness, and over a page with nothing logged it never lifted and hid the
            // large title with it. An empty, loaded page now shows its title and its empty message.
            .revealed(store.loadingState != .loading || !store.displayedLogs.isEmpty)
            .overlay {
                LoadingView()
                    .animation(.default) {
                        $0.visible(store.loadingState == .loading && store.displayedLogs.isEmpty)
                    }
            }
            .overlay {
                Text(.appActivityLogsViewNoLogs)
                    .foregroundStyle(.secondary)
                    .animation(.default) {
                        $0.visible(store.loadingState != .loading && store.displayedLogs.isEmpty)
                    }
            }
            .platformScrollEdgeEffect(.soft, for: .top)
            #if !os(visionOS)
            .searchable(text: $keyword, placement: .platformDrawer)
            .onSubmit(of: .search) {
                store.send(.queryLogs(keyword))
            }
            .onChange(of: keyword) { oldValue, newValue in
                if !oldValue.isEmpty, newValue.isEmpty {
                    store.send(.queryLogs(newValue))
                }
            }
            #endif
            .toolbar(content: toolbar)
            .navigationTitle(.appActivityLogsViewTitle)
            #if !os(macOS)
            .sheet(isPresented: $isRunPickerPresented) {
                RunPickerSheet(store: store) { isRunPickerPresented = false }
                    .privacyMask()
            }
            #endif
    }

    @ContentBuilder private var logsContainer: some View {
        #if os(macOS)
        Form {
            if !store.displayedLogs.isEmpty {
                Section {
                    ForEach(store.displayedLogs) { log in
                        AppActivityLogRow(log: log)
                    }
                }
            }
        }
        .formStyle(.grouped)
        #else
        List(store.displayedLogs) { log in
            AppActivityLogRow(log: log)
        }
        .listStyle(.plain)
        #endif
    }

    @ContentBuilder
    private func toolbar() -> some ToolbarContent {
        ToolbarItem(placement: .platformTopBarTrailing) {
            #if os(macOS)
            Button {
                isRunPickerPresented.toggle()
            } label: {
                Label(.appActivityLogsViewRuns, systemSymbol: .clock)
            }
            .popover(isPresented: $isRunPickerPresented, attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
                MacRunPickerPopover(store: store)
                    .privacyMask()
            }
            #else
            Menu {
                runMenu
            } label: {
                Label(.appActivityLogsViewRuns, systemSymbol: .clock)
            }
            #endif
        }
        ToolbarItem(placement: .platformTopBarTrailing) {
            Button {
                store.send(.navigateToFileApp)
            } label: {
                #if os(macOS)
                Label(.showLogsInFinder, systemSymbol: .folderBadgeGearshape)
                #else
                Label(.appActivityLogsViewOpenInFiles, systemSymbol: .folderBadgeGearshape)
                #endif
            }
        }
    }

    #if !os(macOS)
    /// The run selector is a native `Picker`, not a column of hand-drawn checkmark rows.
    ///
    /// A menu row that draws its own tick as a `Label`'s icon loses that icon once the text reaches
    /// accessibility sizes: the row keeps its accessibility-tree selected trait, so the selection is
    /// still *reported*, but nothing on screen distinguishes the selected run from the others
    /// (Phase 16 finding #26). A `Picker` hands the selection state to the system, which draws it at
    /// every Dynamic Type size, and the rows keep their real titles for VoiceOver.
    ///
    /// One picker per group, each sharing the single selection, exactly as the checkmark rows shared
    /// `store.selectedRun`. A menu renders no heading for a picker — neither the picker's own label
    /// nor the title of a `Section` wrapped around it, verified on device — so each picker's inline
    /// group keeps the divider that separated the runs but the "Current" and per-day *captions* are
    /// gone. That is the one thing this change costs at every size, and it costs nothing outright:
    /// the day a run belongs to is still spelled out by the sectioned list behind **More Logs**,
    /// which is the surface for browsing every run rather than the five most recent. The labels stay
    /// on the pickers because they are what VoiceOver announces for the control.
    @ContentBuilder
    private var runMenu: some View {
        runPicker(title: Text(.appActivityLogsViewCurrent)) {
            Text(runLabel(store.currentRun))
                .tag(URL?.none)
        }

        // Show the latest runs including the current one: current + 4 previous = 5 rows.
        ForEach(groupedRuns(Array(store.previousRuns.prefix(4))), id: \.day) { group in
            runPicker(title: Text(runDayFormatter.string(from: group.day))) {
                ForEach(group.runs) { run in
                    Text(runLabel(run))
                        .tag(URL?.some(run.url))
                }
            }
        }

        Section {
            Button {
                isRunPickerPresented = true
            } label: {
                Label(.appActivityLogsViewMoreLogs, systemSymbol: .ellipsisCalendar)
            }
        }
    }

    private func runPicker<Content: View>(
        title: Text,
        @ContentBuilder content: () -> Content
    ) -> some View {
        Picker(
            selection: $store.selectedRun.sending(\.selectRun),
            content: content,
            label: { title }
        )
        .pickerStyle(.inline)
    }
    #endif
}

#if os(macOS)
private struct MacRunPickerPopover: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: StoreOf<AppActivityLogsReducer>
    @FocusState private var focusedRunKey: String?
    @State private var hoveredRunKey: String?

    private var orderedRunURLs: [URL?] {
        [nil] + groupedRuns(store.previousRuns).flatMap({ $0.runs.map({ Optional($0.url) }) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(.appActivityLogsViewRuns)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Text(.switchesLive)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.top, 12)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    sectionBlock(title: String(localized: .appActivityLogsViewCurrent)) {
                        runRow(run: store.currentRun, targetURL: nil)
                    }

                    ForEach(groupedRuns(store.previousRuns), id: \.day) { group in
                        sectionBlock(title: runDayFormatter.string(from: group.day).uppercased()) {
                            ForEach(group.runs) { run in
                                runRow(run: run, targetURL: run.url)
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
            }
            .scrollIndicators(.automatic)
            .platformScrollEdgeEffect(.soft, for: .top)
            .onMoveCommand { direction in
                moveSelection(direction: direction)
            }
        }
        .frame(width: 280)
        .frame(maxHeight: 340)
        .onExitCommand(perform: dismiss.callAsFunction)
    }

    private func sectionBlock<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)

            content()
        }
    }

    private func runRow(run: RunLogFile?, targetURL: URL?) -> some View {
        let isSelected = store.selectedRun == targetURL
        let rowKey = targetURL?.absoluteString ?? "current"
        let isHovered = hoveredRunKey == rowKey
        let titleText = run.map({ String(localized: .appActivityLogsViewRun(count: $0.runCount)) })
            ?? String(localized: .appActivityLogsViewCurrent)
        let timeText = run.map({ runTimeFormatter.string(from: $0.date) })

        return Button {
            store.send(.selectRun(targetURL))
        } label: {
            HStack(spacing: 8) {
                Image(systemSymbol: .checkmark)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tint)
                    .frame(width: 14)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)

                Text(titleText)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)

                if let timeText {
                    Text(timeText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                isSelected
                    ? Color.accentColor.opacity(0.14)
                    : (isHovered ? Color.primary.opacity(0.06) : Color.clear),
                in: .rect(cornerRadius: 6, style: .continuous)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .focused($focusedRunKey, equals: rowKey)
        .onHover { hovering in
            if hovering {
                hoveredRunKey = rowKey
            } else if hoveredRunKey == rowKey {
                hoveredRunKey = nil
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func moveSelection(direction: MoveCommandDirection) {
        let all = orderedRunURLs
        guard !all.isEmpty else { return }
        let currentIndex = all.firstIndex(of: store.selectedRun) ?? 0
        switch direction {
        case .up:
            let prev = max(0, currentIndex - 1)
            store.send(.selectRun(all[prev]))
        case .down:
            let next = min(all.count - 1, currentIndex + 1)
            store.send(.selectRun(all[next]))
        default:
            break
        }
    }
}
#endif

#if !os(macOS)
// MARK: RunPickerSheet
private struct RunPickerSheet: View {
    @Bindable var store: StoreOf<AppActivityLogsReducer>
    let dismissAction: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section(.appActivityLogsViewCurrent) {
                    RunButton(
                        run: store.currentRun,
                        isSelected: store.selectedRun == nil
                    ) {
                        store.send(.selectRun(nil))
                        dismissAction()
                    }
                }

                ForEach(groupedRuns(store.previousRuns), id: \.day) { group in
                    Section(runDayFormatter.string(from: group.day)) {
                        ForEach(group.runs) { run in
                            RunButton(
                                run: run,
                                isSelected: store.selectedRun == run.url
                            ) {
                                store.send(.selectRun(run.url))
                                dismissAction()
                            }
                        }
                    }
                }
            }
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationTitle(.appActivityLogsViewRuns)
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel, action: dismissAction)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 320)
        #endif
    }
}

// MARK: RunButton
private struct RunButton: View {
    let run: RunLogFile?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if isSelected {
                    Label(runLabel(run), systemSymbol: .checkmark)
                } else {
                    Text(runLabel(run))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
        .foregroundStyle(.primary)
        .cellRowHover()
    }
}

// A nil run is the current run before its count is resolved; fall back to "Current".
private func runLabel(_ run: RunLogFile?) -> String {
    guard let run else {
        return String(localized: .appActivityLogsViewCurrent)
    }
    let title = String(localized: .appActivityLogsViewRun(count: run.runCount))
    return String(localized: .appActivityLogsViewRunTitle(title, runTimeFormatter.string(from: run.date)))
}
#endif

private func groupedRuns(_ runs: [RunLogFile]) -> [(day: Date, runs: [RunLogFile])] {
    Dictionary(grouping: runs) { Calendar.current.startOfDay(for: $0.date) }
        .map({ group in
            (day: group.key, runs: group.value.sorted(by: { $0.runCount > $1.runCount }))
        })
        .sorted(by: { $0.day > $1.day })
}

private let runDayFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    return formatter
}()

// 24-hour HH:mm; the day is already shown by the section header.
private let runTimeFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm"
    formatter.locale = Locale(identifier: "en_US_POSIX")
    return formatter
}()

// MARK: AppActivityLogRow
private struct AppActivityLogRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let log: AppActivityLog

    /// The subsystem chip keeps the designed single line at and below the default size, and none
    /// above it: the timestamp it shares the line with already wraps freely, so the chip matches it.
    ///
    /// A badge budget of a few lines is the usual answer, and it is not enough here — the chip is
    /// left roughly a third of an already narrow row, so at accessibility sizes three lines fit only
    /// a dozen characters and `DownloadClient` still loses its tail (measured on device at AX3).
    /// Two sources that share a prefix are told apart *only* by that tail. No budget is needed to
    /// bound this text either: the value is `os.Logger`'s category, a short identifier fixed in
    /// source, not something a gallery or a server can grow.
    private var categoryLineLimit: Int? {
        dynamicTypeSize <= .large ? 1 : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            stampAndCategory
            Text(log.message)
                .lineLimit(30)
        }
        .accessibilityElement(children: .combine)
        .font(.caption.monospaced())
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The chip drops to a line of its own as soon as it stops fitting beside the timestamp, which
    /// is where it used to be squeezed into the row's last third and wrap a character at a time
    /// (Phase 16 finding #25). The timestamp and its level dot stay welded together in a nested
    /// stack, because the dot marks *that* timestamp's severity and would read as a bullet for the
    /// whole row if the split ever fell between them.
    ///
    /// This pair is a legitimate subject for `ViewThatFits`: neither member's ideal width is
    /// open-ended — the timestamp is a fixed-format 18-character stamp and the category is
    /// `os.Logger`'s, a short identifier fixed in source — so both candidates measure a real width
    /// and the row keeps its designed single line for exactly as long as that line can hold both.
    ///
    /// Stacked, the chip keeps the row's own 4-point rhythm: the same gap the timestamp keeps from
    /// the message beneath it, so the chip reads as the timestamp's second line rather than as a
    /// third element of the row. The horizontal margins are the `List` row's own and are untouched
    /// by the split, so neither line moves closer to the edge than the timestamp already sits.
    private var stampAndCategory: some View {
        AdaptiveStack(hSpacing: 4, hAlignment: .firstTextBaseline, vSpacing: 4, vAlignment: .leading) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                // Colour is the dot's only visible meaning; the level name is what it stands for.
                Image(systemSymbol: .circleFill)
                    .foregroundStyle(log.level.color)
                    .font(.caption2)
                    .accessibilityLabel(log.level.title)
                Text(log.dateDescription)
            }
            if !log.category.isEmpty {
                Text(log.category)
                    .foregroundStyle(.primary)
                    .padding(.vertical, 2)
                    .padding(.horizontal, 4)
                    .background(Color(system: .gray5))
                    .clipShape(.rect(cornerRadius: 4))
                    .bold()
                    .lineLimit(categoryLineLimit)
            }
        }
    }
}

#Preview("Initial") {
    NavigationStack {
        AppActivityLogsView(
            store: .init(
                initialState: {
                    var state = AppActivityLogsReducer.State()
                    // A non-nil `selectedRun` makes `displayedLogs` read the seeded
                    // `selectedRunLogs` instead of the `@SharedReader` current-run logs.
                    state.selectedRun = URL(string: "file:///preview.log")
                    state.selectedRunLogs = [
                        .init(
                            date: .now, category: "Networking",
                            level: .info, message: "Fetched front page galleries."
                        ),
                        .init(
                            date: .now, category: "Database",
                            level: .notice, message: "Persisted 24 galleries to cache."
                        ),
                        .init(
                            date: .now, category: "Networking",
                            level: .error, message: "Request timed out after 30s."
                        )
                    ]
                    return state
                }(),
                reducer: AppActivityLogsReducer.init
            )
        )
    }
}

#Preview("Row at accessibility size") {
    List {
        AppActivityLogRow(
            log: .init(
                date: .now, category: "DownloadClient",
                level: .notice, message: "Resumed 3 pending downloads."
            )
        )
    }
    .listStyle(.plain)
    .environment(\.dynamicTypeSize, .accessibility3)
}
