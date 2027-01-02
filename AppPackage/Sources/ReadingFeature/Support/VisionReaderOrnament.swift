#if os(visionOS)
import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import Resources
import Sharing
import SwiftUI

enum VisionReaderFocusTarget: Hashable {
    case canvas
}

/// Native bottom glass ornament replacing the iOS `ControlPanel` on visionOS (`17-reader.md#comments-vision`).
struct VisionReaderOrnament: View {
    @AccessibilityFocusState private var isSliderFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    let showsPanel: Bool
    @Binding var showsSliderPreview: Bool
    @Binding var sliderValue: Float
    let isReversed: Bool
    let range: ClosedRange<Float>
    let previewURLs: [Int: URL]
    let fetchPreviewURLsAction: (Int) -> Void

    private var usesOpaqueSurface: Bool {
        colorSchemeContrast == .increased || reduceTransparency
    }

    private var shouldFocusSlider: Bool {
        showsPanel && range.upperBound > range.lowerBound
    }

    var body: some View {
        if range.upperBound > range.lowerBound {
            VStack(spacing: 0) {
                VisionSliderPreviewTray(
                    showsSliderPreview: showsSliderPreview,
                    sliderValue: sliderValue,
                    previewURLs: previewURLs,
                    range: range,
                    isReversed: isReversed,
                    fetchPreviewURLsAction: fetchPreviewURLsAction
                )

                HStack(spacing: 12) {
                    Text(Int(range.lowerBound), format: .number)
                        .font(.callout.weight(.medium))
                        .monospacedDigit()
                        .lineLimit(1)
                        .environment(\.layoutDirection, .leftToRight)

                    Slider(
                        value: $sliderValue,
                        in: range,
                        label: EmptyView.init,
                        onEditingChanged: { isEditing in
                            showsSliderPreview = isEditing
                        }
                    )
                    .interactiveHover(.highlight, in: SliderHoverShape())
                    .frame(minWidth: 280, idealWidth: 360, maxWidth: 420)
                    .accessibilityFocused($isSliderFocused)
                    .accessibilityLabel(.accessibilityPageSlider)
                    .accessibilityValue(
                        .accessibilityPageOf(current: Int(sliderValue), total: Int(range.upperBound))
                    )

                    Text(Int(range.upperBound), format: .number)
                        .font(.callout.weight(.medium))
                        .monospacedDigit()
                        .lineLimit(1)
                        .environment(\.layoutDirection, .leftToRight)
                }
                .environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)
                .frame(minHeight: 44)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(AccessibilityIdentifiers.readingSliderRow)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background {
                if usesOpaqueSurface {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(system: .secondaryBackground))
                        .overlay {
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.35), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
                }
            }
            .glassBackgroundEffect(
                in: .rect(cornerRadius: 24, style: .continuous),
                displayMode: usesOpaqueSurface ? .never : .always
            )
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.readingLowerPanel)
            .animation(reduceMotion ? nil : .default, value: showsSliderPreview)
            .onChange(of: shouldFocusSlider) { _, shouldFocus in
                isSliderFocused = shouldFocus
            }
            .onChange(of: showsPanel) { _, isVisible in
                if !isVisible, showsSliderPreview {
                    showsSliderPreview = false
                }
            }
        }
    }
}

private struct VisionSliderPreviewTray: View {
    @ScaledMetric(relativeTo: .callout) private var scaledPreviewLabelClearance: CGFloat = 28

    let showsSliderPreview: Bool
    let sliderValue: Float
    let previewURLs: [Int: URL]
    let range: ClosedRange<Float>
    let isReversed: Bool
    let fetchPreviewURLsAction: (Int) -> Void

    private let previewCount = 5
    private let previewWidth: CGFloat = 72
    private let previewSpacing: CGFloat = 10
    private let verticalPadding: CGFloat = 14
    private let designedPreviewLabelClearance: CGFloat = 28

    private var previewHeight: CGFloat {
        previewWidth / Defaults.ImageSize.previewAspect
    }

    private var previewLabelClearanceGrowth: CGFloat {
        max(scaledPreviewLabelClearance - designedPreviewLabelClearance, 0)
    }

    private var previewsIndices: [Int] {
        ControlPanel.previewPageOrder(
            current: Int(sliderValue),
            count: previewCount,
            isReversed: isReversed
        )
    }

    private func isValidIndex(_ index: Int) -> Bool {
        index >= Int(range.lowerBound) && index <= Int(range.upperBound)
    }

    var body: some View {
        HStack(spacing: previewSpacing) {
            ForEach(previewsIndices, id: \.self) { page in
                VStack(spacing: 6) {
                    PreviewImageView(originalURL: previewURLs[page], usesCompactPlaceholder: true)
                        .frame(width: previewWidth, height: showsSliderPreview ? previewHeight : 0)
                        .clipShape(.rect(cornerRadius: 6, style: .continuous))

                    Text(page, format: .number)
                        .font(.callout)
                        .monospacedDigit()
                        .foregroundStyle(page == Int(sliderValue) ? Color.accentColor : Color.secondary)
                }
                .visible(isValidIndex(page))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .onChange(of: previewsIndices, initial: true) { _, pages in
            for page in pages where previewURLs[page] == nil && isValidIndex(page) {
                fetchPreviewURLsAction(page)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.readingSliderPreview)
        .visible(showsSliderPreview)
        .padding(.vertical, verticalPadding)
        .frame(
            height: showsSliderPreview
                ? previewHeight + verticalPadding * 2 + previewLabelClearanceGrowth
                : 0
        )
        .clipped()
    }
}

extension ReadingView {
    var visionDisplayedPages: [Int] {
        let anchorPage = max(Int(store.sliderValue), 1)
        let pages = ReaderPagesAccessibility.shownPages(
            at: anchorPage,
            state: store.state,
            isLandscape: isLandscape
        )
        return pages.isEmpty ? [anchorPage] : pages
    }

    var visionGalleryTitle: String {
        store.gallery.displayTitle(
            prefersJapanese: store.setting.displayJapaneseTitle
        )
    }

    var visionReadoutText: String {
        ReaderReadout.compact(
            pages: visionDisplayedPages,
            total: store.gallery.pageCount,
            locale: locale
        )
    }

    func visionReadingToolbar() -> some ToolbarContent {
        ReadingToolbar(
            setting: Binding($setting),
            galleryTitle: visionGalleryTitle,
            title: visionReadoutText,
            isLandscape: isLandscape,
            forcesVerticalReading: store.forcesVerticalReading,
            dismissAction: { store.send(.onPerformDismiss) },
            navigateSettingAction: { store.send(.presentReadingSetting) }
        )
    }

    @ContentBuilder
    func visionCanvas<Content: View>(@ContentBuilder content: () -> Content) -> some View {
        content()
            .focusable()
            .focusEffectDisabled()
            .focused($visionFocusTarget, equals: .canvas)
            .onKeyPress(phases: [.down, .repeat]) { keyPress in
                handleVisionKeyPress(keyPress)
            }
            .onGeometryChange(for: CGSize.self, of: \.size) { oldSize, newSize in
                gestureHandler.containerSize = newSize
                updateReadingLayout()
                if oldSize != .zero, oldSize != newSize {
                    resetZoomForLayoutOrPageChange()
                }
            }
    }

    @ContentBuilder
    func applyVisionLifecycle<Content: View>(@ContentBuilder content: () -> Content) -> some View {
        content()
            .defaultFocus($visionFocusTarget, .canvas)
            .onKeyPress(.escape) {
                handleVisionEscape()
            }
            .onChange(of: store.position.displayedPage) {
                resetZoomForLayoutOrPageChange()
            }
            .onChange(of: store.readingSetting.readingDirection) {
                resetZoomForLayoutOrPageChange()
            }
            .onChange(of: effectiveStripWidthFraction, initial: true) { _, newValue in
                gestureHandler.contentWidthFraction = Double(newValue)
            }
            .onChange(of: store.destination != nil) { wasPresented, isPresented in
                if wasPresented, !isPresented {
                    visionFocusTarget = .canvas
                }
            }
    }

    func handleVisionKeyPress(_ keyPress: KeyPress) -> KeyPress.Result {
        if keyPress.key == .escape {
            return handleVisionEscape()
        }
        guard store.destination == nil else {
            return .ignored
        }
        guard let command = VisionReaderKeyCommand.map(
            key: keyPress.key,
            modifiers: keyPress.modifiers,
            readingDirection: store.readingSetting.readingDirection,
            hasFocusedLiveText: false
        ) else {
            return .ignored
        }

        switch command {
        case .turnPage(let offset):
            turnPage(by: offset)
            return .handled

        case .scrollVertical(let step):
            visionVerticalScrollRequest = VerticalScrollRequest(step: step)
            return .handled

        case .dismiss:
            return handleVisionEscape()

        case .copyLiveText:
            return .ignored
        }
    }

    func handleVisionEscape() -> KeyPress.Result {
        if store.destination != nil {
            store.send(.destination(.dismiss))
        } else {
            store.send(.onPerformDismiss)
        }
        return .handled
    }
}
#endif
