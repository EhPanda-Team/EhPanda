public import AppModels
import AppTools
import Resources
import SFSafeSymbols
public import SwiftUI

#if os(macOS)
public import ComposableArchitecture
#endif

/// The "Date seek" picker content: a graphical date picker plus newer/older direction buttons.
///
/// This is a store-agnostic, reusable component — it is driven entirely by the values passed in,
/// not by a dedicated reducer. Hosts typically wire it to a presented `DateSeekReducer`, but it
/// has no dependency on one.
///
/// - Precondition: `selectedDate` lies within `navigation.dateRange`. The picker renders the
///   binding as-is and does not clamp it; keeping the date in range is the responsibility of
///   whoever owns the date state (the presented `DateSeekReducer` clamps it in its initializer).
public struct DateSeekPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedDate: Date
    let navigation: DateSeekNavigation
    let seekAction: (DateSeekDirection) -> Void

    public init(
        selectedDate: Binding<Date>,
        navigation: DateSeekNavigation,
        seekAction: @escaping (DateSeekDirection) -> Void
    ) {
        _selectedDate = selectedDate
        self.navigation = navigation
        self.seekAction = seekAction
    }

    public var body: some View {
        #if os(macOS)
        macBody
        #else
        iosBody
        #endif
    }

    #if os(macOS)
    private var macBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.RLocalizable.dateSeek)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(.seekAroundDateSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            MacCalendarGrid(
                selectedDate: $selectedDate,
                navigation: navigation
            )

            let olderButton = MacSeekButton(
                symbol: .chevronLeftChevronLeftDotted,
                title: .seekOlder,
                reversedIconTitlePosition: false,
                isDisabled: navigation.olderURL == nil,
                action: { seekAction(.older) }
            )
            let newerButton = MacSeekButton(
                symbol: .chevronRightDottedChevronRight,
                title: .seekNewer,
                reversedIconTitlePosition: true,
                isDisabled: navigation.newerURL == nil,
                action: { seekAction(.newer) }
            )

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    olderButton
                    newerButton
                }
                VStack(spacing: 8) {
                    olderButton
                    newerButton
                }
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(minWidth: 340, idealWidth: 340)
        .onExitCommand { dismiss() }
    }
    #endif

    private var iosBody: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker(
                        .date,
                        selection: $selectedDate,
                        in: navigation.dateRange,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                } footer: {
                    Text(.seekAroundDate)
                }

                Section {
                    let seekOlderButton =
                    SeekButton(
                        symbol: .chevronLeftChevronLeftDotted,
                        title: .seekOlder,
                        reversedIconTitlePosition: false,
                        action: { seekAction(.older) }
                    )
                    .disabled(navigation.olderURL == nil)

                    let seekNewerButton =
                    SeekButton(
                        symbol: .chevronRightDottedChevronRight,
                        title: .seekNewer,
                        reversedIconTitlePosition: true,
                        action: { seekAction(.newer) }
                    )
                    .disabled(navigation.newerURL == nil)

                    ViewThatFits(in: .horizontal) {
                        HStack {
                            seekOlderButton
                                .frame(maxWidth: .infinity, alignment: .leading)

                            seekNewerButton
                        }
                        VStack {
                            seekOlderButton
                                .frame(maxWidth: .infinity, alignment: .leading)

                            seekNewerButton
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(.init())
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel, action: dismiss.callAsFunction)
                }
            }
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationTitle(.RLocalizable.dateSeek)
            .toolbarTitleDisplayMode(.platformLarge)
        }
    }
}

#if os(macOS)
private struct MacCalendarGrid: View {
    @Environment(\.locale) private var locale

    @Binding var selectedDate: Date
    let navigation: DateSeekNavigation
    @State private var displayedMonth: Date

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    init(selectedDate: Binding<Date>, navigation: DateSeekNavigation) {
        _selectedDate = selectedDate
        self.navigation = navigation
        _displayedMonth = State(initialValue: Self.utcMonthStart(for: selectedDate.wrappedValue))
    }

    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        if let utc = TimeZone(secondsFromGMT: 0) {
            calendar.timeZone = utc
        }
        return calendar
    }

    private static func utcMonthStart(for date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        if let utc = TimeZone(secondsFromGMT: 0) {
            calendar.timeZone = utc
        }
        let components = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: components) ?? date
    }

    private var minDayStart: Date {
        utcCalendar.startOfDay(for: navigation.minimumDate)
    }

    private var maxDayStart: Date {
        utcCalendar.startOfDay(for: navigation.maximumDate)
    }

    private var minMonthStart: Date {
        Self.utcMonthStart(for: navigation.minimumDate)
    }

    private var maxMonthStart: Date {
        Self.utcMonthStart(for: navigation.maximumDate)
    }

    private var previousMonth: Date? {
        utcCalendar.date(byAdding: .month, value: -1, to: displayedMonth)
    }

    private var nextMonth: Date? {
        utcCalendar.date(byAdding: .month, value: 1, to: displayedMonth)
    }

    private var canGoPrevious: Bool {
        guard let previousMonth else { return false }
        return previousMonth >= minMonthStart
    }

    private var canGoNext: Bool {
        guard let nextMonth else { return false }
        return nextMonth <= maxMonthStart
    }

    private var monthTitle: String {
        var style = Date.FormatStyle(locale: locale, calendar: utcCalendar).month(.abbreviated).year()
        style.timeZone = utcCalendar.timeZone
        return displayedMonth.formatted(style)
    }

    private var weekdaySymbols: [String] {
        let symbols = utcCalendar.veryShortStandaloneWeekdaySymbols
        let offset = max(utcCalendar.firstWeekday - 1, 0)
        guard offset < symbols.count else { return symbols }
        return Array(symbols[offset...]) + Array(symbols[..<offset])
    }

    private var gridDates: [Date] {
        guard let monthInterval = utcCalendar.dateInterval(of: .month, for: displayedMonth),
              let daysRange = utcCalendar.range(of: .day, in: .month, for: displayedMonth)
        else { return [] }
        let firstWeekdayOfMonth = utcCalendar.component(.weekday, from: monthInterval.start)
        let leadingDays = (firstWeekdayOfMonth - utcCalendar.firstWeekday + 7) % 7
        let totalCells = ((leadingDays + daysRange.count + 6) / 7) * 7
        guard let gridStart = utcCalendar.date(byAdding: .day, value: -leadingDays, to: monthInterval.start)
        else { return [] }
        return (0..<totalCells).compactMap({ offset in
            utcCalendar.date(byAdding: .day, value: offset, to: gridStart)
        })
    }

    private var todayUTC: Date {
        let nowComponents = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return utcCalendar.date(from: nowComponents) ?? .now
    }

    var body: some View {
        VStack(spacing: 8) {
            monthBar

            VStack(spacing: 4) {
                LazyVGrid(columns: columns, spacing: 0) {
                    ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity, minHeight: 20)
                    }
                }

                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(gridDates, id: \.self) { day in
                        dayCell(for: day)
                    }
                }
            }
        }
        .onChange(of: selectedDate) { _, newDate in
            let targetMonth = Self.utcMonthStart(for: newDate)
            if !utcCalendar.isDate(targetMonth, equalTo: displayedMonth, toGranularity: .month) {
                displayedMonth = targetMonth
            }
        }
    }

    private var monthBar: some View {
        HStack {
            Text(monthTitle)
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)

            Spacer()

            HStack(spacing: 8) {
                Button {
                    if let previousMonth, canGoPrevious {
                        displayedMonth = previousMonth
                    }
                } label: {
                    Image(systemSymbol: .chevronBackward)
                        .font(.caption.weight(.semibold))
                        .frame(width: 14, height: 14)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(canGoPrevious ? .primary : .quaternary)
                .disabled(!canGoPrevious)
                .accessibilityLabel(.dateSeekPreviousMonth)

                Button {
                    let target = navigation.clampedDate(todayUTC)
                    selectedDate = target
                    displayedMonth = Self.utcMonthStart(for: target)
                } label: {
                    Circle()
                        .fill(.secondary)
                        .frame(width: 4, height: 4)
                        .frame(width: 12, height: 14)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(.dateSeekToday)

                Button {
                    if let nextMonth, canGoNext {
                        displayedMonth = nextMonth
                    }
                } label: {
                    Image(systemSymbol: .chevronForward)
                        .font(.caption.weight(.semibold))
                        .frame(width: 14, height: 14)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(canGoNext ? .primary : .quaternary)
                .disabled(!canGoNext)
                .accessibilityLabel(.dateSeekNextMonth)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background(Color(system: .tertiaryFill), in: .capsule)
        }
    }

    private func dayCell(for day: Date) -> some View {
        let isCurrentMonth = utcCalendar.isDate(day, equalTo: displayedMonth, toGranularity: .month)
        let dayStart = utcCalendar.startOfDay(for: day)
        let isInRange = dayStart >= minDayStart && dayStart <= maxDayStart
        let isSelectable = isCurrentMonth && isInRange
        let isSelected = isCurrentMonth && utcCalendar.isDate(day, inSameDayAs: selectedDate)
        let isToday = isCurrentMonth && utcCalendar.isDate(day, inSameDayAs: todayUTC)
        let dayNumber = utcCalendar.component(.day, from: day)

        return Button {
            if isSelectable {
                selectedDate = dayStart
            }
        } label: {
            Text(dayNumber, format: .number)
                .font(.body.weight(isSelected ? .semibold : (isSelectable ? .medium : .regular)))
                .monospacedDigit()
                .foregroundStyle(
                    dayTextColor(
                        isSelected: isSelected,
                        isSelectable: isSelectable,
                        isToday: isToday
                    )
                )
                .frame(width: 28, height: 28)
                .background {
                    if isSelected {
                        Circle().fill(Color.accentColor)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 28)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .disabled(!isSelectable)
        .interactiveHover(.highlight, in: .circle)
        .accessibilityLabel(dayAccessibilityLabel(for: day))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func dayTextColor(isSelected: Bool, isSelectable: Bool, isToday: Bool) -> Color {
        if isSelected {
            return Color(light: .white, dark: .black)
        }
        if !isSelectable {
            return Color(system: .gray3)
        }
        return isToday ? .accentColor : .primary
    }

    private func dayAccessibilityLabel(for day: Date) -> String {
        var style = Date.FormatStyle(date: .long, time: .omitted, locale: locale, calendar: utcCalendar)
        style.timeZone = utcCalendar.timeZone
        return day.formatted(style)
    }
}

private struct MacSeekButton: View {
    let symbol: SFSymbol
    let title: LocalizedStringResource
    let reversedIconTitlePosition: Bool
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if reversedIconTitlePosition {
                    Text(title)
                    Image(systemSymbol: symbol)
                        .flipsForRightToLeftLayoutDirection(true)
                        .accessibilityHidden(true)
                } else {
                    Image(systemSymbol: symbol)
                        .flipsForRightToLeftLayoutDirection(true)
                        .accessibilityHidden(true)
                    Text(title)
                }
            }
            .font(.body.weight(isDisabled ? .medium : .semibold))
            .foregroundStyle(isDisabled ? Color.secondary : Color(light: .white, dark: .black))
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 28)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(.accentColor)
        .disabled(isDisabled)
    }
}

private struct MacDateSeekPopoverContent<PopoverContent: View>: View {
    @Bindable var store: StoreOf<DateSeekReducer>
    let content: (DateSeekPickerView) -> PopoverContent

    var body: some View {
        content(
            DateSeekPickerView(
                selectedDate: $store.date,
                navigation: store.navigation,
                seekAction: { store.send(.performSeek($0)) }
            )
        )
    }
}

public struct MacDateSeekPopoverModifier<PopoverContent: View>: ViewModifier {
    @Binding private var store: StoreOf<DateSeekReducer>?
    private let popoverContent: (DateSeekPickerView) -> PopoverContent

    public init(
        store: Binding<StoreOf<DateSeekReducer>?>,
        @ViewBuilder content: @escaping (DateSeekPickerView) -> PopoverContent
    ) {
        _store = store
        popoverContent = content
    }

    public func body(content: Content) -> some View {
        content.popover(isPresented: Binding($store), attachmentAnchor: .rect(.bounds), arrowEdge: .bottom) {
            if let dateSeekStore = store {
                MacDateSeekPopoverContent(store: dateSeekStore, content: popoverContent)
            }
        }
    }
}

public extension View {
    /// Anchors a native macOS Seek to Date popover directly beneath a calendar toolbar control.
    func macDateSeekPopover<PopoverContent: View>(
        store: Binding<StoreOf<DateSeekReducer>?>,
        @ViewBuilder content: @escaping (DateSeekPickerView) -> PopoverContent
    ) -> ModifiedContent<Self, MacDateSeekPopoverModifier<PopoverContent>> {
        modifier(MacDateSeekPopoverModifier(store: store, content: content))
    }
}
#endif

private struct SeekButton: View {
    let symbol: SFSymbol
    let title: LocalizedStringResource
    let reversedIconTitlePosition: Bool
    let action: () -> Void

    var symbolImage: some View {
        Image(systemSymbol: symbol)
            .flipsForRightToLeftLayoutDirection(true)
    }

    var titleLabel: some View {
        Text(title)
            .font(.subheadline.bold())
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if reversedIconTitlePosition {
                    titleLabel
                    symbolImage
                } else {
                    symbolImage
                    titleLabel
                }
            }
            .lineLimit(1)
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
        }
        .buttonBorderShape(.buttonBorder)
        .platformGlassButtonStyle(.clear)
        .interactiveHover(.highlight, in: ButtonBorderShape.buttonBorder)
    }
}

private extension DateSeekNavigation {
    /// A navigation spanning a fixed sample range, used only to drive the previews below.
    static func preview(_ directions: Directions) -> Self {
        .init(
            directions: directions,
            minimumDate: dateFormatter.date(from: "2007-03-20").forceUnwrapped,
            maximumDate: dateFormatter.date(from: "2023-09-08").forceUnwrapped
        )
    }
}

private let previewNewerURL: URL = .init(string: "https://e-hentai.org/?prev=2563984").forceUnwrapped
private let previewOlderURL: URL = .init(string: "https://e-hentai.org/?next=2668517").forceUnwrapped

#Preview("Both directions") {
    @Previewable @State var date: Date = DateSeekNavigation.dateFormatter.date(from: "2015-06-01").forceUnwrapped
    DateSeekPickerView(
        selectedDate: $date,
        navigation: .preview(.both(newer: previewNewerURL, older: previewOlderURL)),
        seekAction: { _ in }
    )
}

#Preview("Newer only") {
    @Previewable @State var date: Date = DateSeekNavigation.dateFormatter.date(from: "2015-06-01").forceUnwrapped
    DateSeekPickerView(
        selectedDate: $date,
        navigation: .preview(.newer(previewNewerURL)),
        seekAction: { _ in }
    )
}

#Preview("Older only") {
    @Previewable @State var date: Date = DateSeekNavigation.dateFormatter.date(from: "2015-06-01").forceUnwrapped
    DateSeekPickerView(
        selectedDate: $date,
        navigation: .preview(.older(previewOlderURL)),
        seekAction: { _ in }
    )
}
