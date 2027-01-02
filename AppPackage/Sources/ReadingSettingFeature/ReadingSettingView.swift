import AppModels
import AppTools
public import ComposableArchitecture
import Resources
import Sharing
public import SwiftUI

public struct ReadingSettingView: View {
    #if os(macOS) || os(visionOS)
    @Environment(\.dismiss) private var dismiss
    #endif
    // The reading-setting editor is shared by the Setting tab and the reader sheet. Rather than hold
    // its own `@Shared`, it binds through its store, whose state vends the shared `Setting`; the model
    // clamps keep every write safe without a reducer round-trip.
    private let store: StoreOf<ReadingSettingReducer>
    private let showsDoneButton: Bool
    private let isPopover: Bool

    public init(
        store: StoreOf<ReadingSettingReducer>,
        showsDoneButton: Bool = false,
        isPopover: Bool = false
    ) {
        self.store = store
        self.showsDoneButton = showsDoneButton
        self.isPopover = isPopover
    }

    private var showsLandscapePageWidth: Bool {
        store.setting.readingDirection == .vertical || store.locksDirection
    }

    public var body: some View {
        #if os(macOS)
        if isPopover {
            macPopoverBody
        } else {
            standardBody
        }
        #else
        standardBody
        #endif
    }

    #if os(macOS)
    private var macPopoverBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(.readingSettings)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Text(.appliesLive)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        macPopoverPickerRow(title: .direction) {
                            Picker(.direction, selection: Binding(store.sharedSetting.readingDirection)) {
                                ForEach(ReadingDirection.allCases) {
                                    Text($0.value).tag($0)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .disabled(store.locksDirection)
                        }

                        HStack(spacing: 12) {
                            Text(.alwaysReadWebtoonsVertically)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityHidden(true)

                            Toggle(
                                .alwaysReadWebtoonsVertically,
                                isOn: Binding(store.sharedSetting.alwaysReadsWebtoonsVertically)
                            )
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .tint(.accentColor)
                            .interactiveHover(.highlight, in: SwitchTrackHoverShape())
                        }

                        macPopoverPickerRow(title: .preloadLimit) {
                            Picker(.preloadLimit, selection: Binding(store.sharedSetting.prefetchLimit)) {
                                ForEach(Array(stride(from: 6, through: 18, by: 4)), id: \.self) { value in
                                    Text(.RLocalizable.pages(count: value)).tag(value)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                        }

                        if store.locksDirection {
                            Text(.directionLockedByWebtoon)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        Text(.readingAppearance)
                            .font(.caption.weight(.semibold))
                            .textCase(.uppercase)
                            .foregroundStyle(.secondary)

                        macPopoverPickerRow(title: .pageSpacing) {
                            Picker(
                                .pageSpacing,
                                selection: Binding(store.sharedSetting.contentDividerHeight)
                            ) {
                                ForEach(Array(stride(from: 0, through: 20, by: 5)), id: \.self) { value in
                                    Text(.Constant.pointValue(value: value)).tag(Double(value))
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .disabled(!showsLandscapePageWidth)
                        }

                        if showsLandscapePageWidth {
                            macPopoverLandscapeWidthRow
                        }

                        macPopoverScaleRow(
                            scaleFactor: Binding(store.sharedSetting.maximumScaleFactor),
                            title: .maximumZoom,
                            minFactor: 1.5,
                            maxFactor: 10
                        )

                        macPopoverScaleRow(
                            scaleFactor: Binding(store.sharedSetting.doubleTapScaleFactor),
                            title: .doubleTapZoom,
                            minFactor: 1.5,
                            maxFactor: 5
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.automatic)
            .platformScrollEdgeEffect(.soft, for: .top)
        }
        .frame(minWidth: 356, idealWidth: 368)
        .frame(maxHeight: 440)
        .onExitCommand(perform: dismiss.callAsFunction)
    }

    private func macPopoverPickerRow<Content: View>(
        title: LocalizedStringResource,
        @ViewBuilder picker: () -> Content
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            picker()
                .controlSize(.small)
        }
    }

    private var macPopoverLandscapeWidthRow: some View {
        let percentage = Binding(store.sharedSetting.landscapePageWidth)
        let minPct = Setting.landscapePageWidthRange.lowerBound
        let maxPct = Setting.landscapePageWidthRange.upperBound
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(.landscapePageWidth)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text(percentage.wrappedValue, format: .percent)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(
                value: percentage.sliderValue,
                in: Double(minPct)...Double(maxPct),
                step: Double(Setting.landscapePageWidthStep)
            )
            .controlSize(.small)
            .labelsHidden()
            .interactiveHover(.highlight, in: SliderHoverShape())
            .accessibilityLabel(.landscapePageWidth)
            .accessibilityValue(.accessibilityPercentage(value: percentage.wrappedValue))
        }
    }

    private func macPopoverScaleRow(
        scaleFactor: Binding<Double>,
        title: LocalizedStringResource,
        minFactor: Double,
        maxFactor: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text(.Constant.scaleFactor(scaleFactor.wrappedValue.roundedString()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: scaleFactor, in: minFactor...maxFactor, step: 0.5)
                .controlSize(.small)
                .labelsHidden()
                .interactiveHover(.highlight, in: SliderHoverShape())
                .accessibilityLabel(title)
                .accessibilityValue(.accessibilityScaleFactor(scaleFactor.wrappedValue.roundedString()))
        }
    }
    #endif

    private var standardBody: some View {
        Form {
            Section {
                Picker(.direction, selection: Binding(store.sharedSetting.readingDirection)) {
                    ForEach(ReadingDirection.allCases) {
                        Text($0.value).tag($0)
                    }
                }
                .pickerStyle(.menu)
                .macDirectionAccessibilityLabel()
                .cellRowHover()
                // The picker keeps showing the user's own direction while a webtoon is read vertically; the footer
                // says why it is locked and how to undo it (D-03).
                .disabled(store.locksDirection)

                Toggle(
                    .alwaysReadWebtoonsVertically,
                    isOn: Binding(store.sharedSetting.alwaysReadsWebtoonsVertically)
                )
                .interactiveHover(.highlight, in: SwitchTrackHoverShape())

                Picker(.preloadLimit, selection: Binding(store.sharedSetting.prefetchLimit)) {
                    ForEach(Array(stride(from: 6, through: 18, by: 4)), id: \.self) { value in
                        Text(.RLocalizable.pages(count: value)).tag(value)
                    }
                }
                .pickerStyle(.menu)
                .cellRowHover()
            } footer: {
                if store.locksDirection {
                    Text(.directionLockedByWebtoon)
                }
            }
            #if os(iOS)
            Section {
                Toggle(.matchScreenOrientation, isOn: Binding(store.sharedSetting.readingOrientation.isEnabled))
                    .interactiveHover(.highlight, in: SwitchTrackHoverShape())
                Picker(
                    .landscapeDirection,
                    selection: Binding(store.sharedSetting.readingOrientation.landscapeDirection)
                ) {
                    ForEach(HorizontalReadingDirection.allCases) {
                        Text($0.readingDirection.value).tag($0)
                    }
                }
                .pickerStyle(.menu)
                .cellRowHover()
                .disabled(!store.setting.readingOrientation.isEnabled)
                Picker(
                    .portraitDirection,
                    selection: Binding(store.sharedSetting.readingOrientation.portraitDirection)
                ) {
                    ForEach(ReadingDirection.allCases) {
                        Text($0.value).tag($0)
                    }
                }
                .pickerStyle(.menu)
                .cellRowHover()
                .disabled(!store.setting.readingOrientation.isEnabled)
            } header: {
                Text(.automaticLayout)
            } footer: {
                Text(.automaticLayoutDescription)
            }
            #endif
            Section {
                Picker(
                    .pageSpacing,
                    selection: Binding(store.sharedSetting.contentDividerHeight)
                ) {
                    ForEach(Array(stride(from: 0, through: 20, by: 5)), id: \.self) { value in
                        Text(.Constant.pointValue(value: value)).tag(Double(value))
                    }
                }
                .pickerStyle(.menu)
                .cellRowHover()
                // Page spacing applies to the vertical strip, which a webtoon read vertically uses too.
                .disabled(!showsLandscapePageWidth)

                if showsLandscapePageWidth {
                    LandscapePageWidthRow(percentage: Binding(store.sharedSetting.landscapePageWidth))
                }

                ScaleFactorRow(
                    scaleFactor: Binding(store.sharedSetting.maximumScaleFactor),
                    labelContent: .maximumZoom,
                    minFactor: 1.5, maxFactor: 10
                )

                ScaleFactorRow(
                    scaleFactor: Binding(store.sharedSetting.doubleTapScaleFactor),
                    labelContent: .doubleTapZoom,
                    minFactor: 1.5, maxFactor: 5
                )
            } header: {
                Text(.readingAppearance)
            } footer: {
                if showsLandscapePageWidth {
                    #if os(macOS) || os(visionOS)
                    Text(.landscapePageWidthDescriptionMacos)
                    #else
                    Text(.landscapePageWidthDescription)
                    #endif
                }
            }
            if store.showsVolumeButtonPaging {
                Section {
                    Toggle(
                        .turnPagesWithVolumeButtons,
                        isOn: Binding(store.sharedSetting.turnsPagesWithVolumeButtons)
                    )
                    .interactiveHover(.highlight, in: SwitchTrackHoverShape())
                } footer: {
                    Text(.turnPagesWithVolumeButtonsDescription)
                }
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(.reading)
        #if os(macOS) || os(visionOS)
        .toolbar {
            if showsDoneButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: dismiss.callAsFunction)
                        .keyboardShortcut(.defaultAction)
                }
            }
        }
        #endif
    }
}

private struct LandscapePageWidthRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding private var percentage: Int

    private static let minPercentage = Setting.landscapePageWidthRange.lowerBound
    private static let maxPercentage = Setting.landscapePageWidthRange.upperBound
    private static let sliderRange = Double(minPercentage)...Double(maxPercentage)
    private static let sliderStep = Double(Setting.landscapePageWidthStep)

    init(percentage: Binding<Int>) {
        _percentage = percentage
    }

    var body: some View {
        #if os(macOS)
        LabeledContent(.landscapePageWidth) {
            HStack(spacing: 12) {
                Text(percentage, format: .percent)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(minWidth: 40, alignment: .trailing)

                Slider(value: $percentage.sliderValue, in: Self.sliderRange, step: Self.sliderStep)
                    .labelsHidden()
                    .frame(minWidth: 140, idealWidth: 180, maxWidth: 200)
                    .interactiveHover(.highlight, in: SliderHoverShape())
                    .accessibilityLabel(.landscapePageWidth)
                    .accessibilityValue(.accessibilityPercentage(value: percentage))
            }
        }
        #else
        VStack {
            if dynamicTypeSize.isAccessibilitySize {
                VStack {
                    Text(.landscapePageWidth)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(percentage, format: .percent)
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack {
                    Text(.landscapePageWidth)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(percentage, format: .percent).foregroundStyle(.tint)
                }
            }
            if dynamicTypeSize.isAccessibilitySize {
                VStack {
                    Text(Self.minPercentage, format: .percent)
                        .fontWeight(.medium)
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)

                    Slider(value: $percentage.sliderValue, in: Self.sliderRange, step: Self.sliderStep)
                        .interactiveHover(.highlight, in: SliderHoverShape())
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(.landscapePageWidth)
                        .accessibilityValue(.accessibilityPercentage(value: percentage))

                    Text(Self.maxPercentage, format: .percent)
                        .fontWeight(.medium)
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityHidden(true)
                }
            } else {
                Slider(
                    value: $percentage.sliderValue, in: Self.sliderRange, step: Self.sliderStep,
                    label: EmptyView.init,
                    minimumValueLabel: {
                        Text(Self.minPercentage, format: .percent)
                            .fontWeight(.medium)
                            .font(.callout)
                            .accessibilityHidden(true)
                    },
                    maximumValueLabel: {
                        Text(Self.maxPercentage, format: .percent)
                            .fontWeight(.medium)
                            .font(.callout)
                            .accessibilityHidden(true)
                    }
                )
                .interactiveHover(.highlight, in: SliderHoverShape())
                .accessibilityLabel(.landscapePageWidth)
                .accessibilityValue(.accessibilityPercentage(value: percentage))
            }
        }
        .padding(.vertical, 10)
        #endif
    }
}

private struct ScaleFactorRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Binding private var scaleFactor: Double
    private let labelContent: LocalizedStringResource
    private let minFactor: Double
    private let maxFactor: Double

    init(
        scaleFactor: Binding<Double>, labelContent: LocalizedStringResource,
        minFactor: Double, maxFactor: Double
    ) {
        _scaleFactor = scaleFactor
        self.labelContent = labelContent
        self.minFactor = minFactor
        self.maxFactor = maxFactor
    }

    /// The slider is the row's control, so it carries the row's title as its label and the chosen
    /// factor as its value, spoken as words ("3.0 times"). The "1.5x" / "10.0x" end labels are
    /// hidden: read on their own they are two more stops on the way to the slider, and the audit
    /// reports the larger one as a label that is not human-readable (Phase 16).
    var body: some View {
        #if os(macOS)
        LabeledContent(labelContent) {
            HStack(spacing: 12) {
                Text(.Constant.scaleFactor(scaleFactor.roundedString()))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .frame(minWidth: 40, alignment: .trailing)

                Slider(value: $scaleFactor, in: minFactor...maxFactor, step: 0.5)
                    .labelsHidden()
                    .frame(minWidth: 140, idealWidth: 180, maxWidth: 200)
                    .interactiveHover(.highlight, in: SliderHoverShape())
                    .accessibilityLabel(labelContent)
                    .accessibilityValue(.accessibilityScaleFactor(scaleFactor.roundedString()))
            }
        }
        #else
        VStack {
            if dynamicTypeSize.isAccessibilitySize {
                VStack {
                    Text(labelContent)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(.Constant.scaleFactor(scaleFactor.roundedString()))
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            } else {
                HStack {
                    Text(labelContent)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Text(.Constant.scaleFactor(scaleFactor.roundedString())).foregroundStyle(.tint)
                }
            }
            if dynamicTypeSize.isAccessibilitySize {
                VStack {
                    Text(.Constant.scaleFactor(minFactor.roundedString()))
                        .fontWeight(.medium)
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityHidden(true)

                    Slider(value: $scaleFactor, in: minFactor...maxFactor, step: 0.5)
                        .interactiveHover(.highlight, in: SliderHoverShape())
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel(labelContent)
                        .accessibilityValue(.accessibilityScaleFactor(scaleFactor.roundedString()))

                    Text(.Constant.scaleFactor(maxFactor.roundedString()))
                        .fontWeight(.medium)
                        .font(.callout)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityHidden(true)
                }
            } else {
                Slider(
                    value: $scaleFactor, in: minFactor...maxFactor, step: 0.5,
                    label: EmptyView.init,
                    minimumValueLabel: {
                        Text(.Constant.scaleFactor(minFactor.roundedString()))
                            .fontWeight(.medium)
                            .font(.callout)
                            .accessibilityHidden(true)
                    },
                    maximumValueLabel: {
                        Text(.Constant.scaleFactor(maxFactor.roundedString()))
                            .fontWeight(.medium)
                            .font(.callout)
                            .accessibilityHidden(true)
                    }
                )
                .interactiveHover(.highlight, in: SliderHoverShape())
                .accessibilityLabel(labelContent)
                .accessibilityValue(.accessibilityScaleFactor(scaleFactor.roundedString()))
            }
        }
        .padding(.vertical, 10)
        #endif
    }
}

private extension View {
    @ViewBuilder
    func macDirectionAccessibilityLabel() -> some View {
        #if os(macOS)
        accessibilityLabel(.direction)
        #else
        self
        #endif
    }
}

private extension Double {
    func roundedString() -> String {
        formatted(.number.precision(.fractionLength(1)).grouping(.never))
    }
}

private extension Int {
    var sliderValue: Double {
        get { Double(self) }
        set { self = Int(newValue.rounded()) }
    }
}

#Preview("Initial") {
    NavigationStack {
        ReadingSettingView(
            store: .init(initialState: .init(), reducer: ReadingSettingReducer.init)
        )
    }
}
