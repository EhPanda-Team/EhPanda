#if os(macOS)
import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import Foundation
import Resources
import SwiftUI

struct MacReaderThumbnailItem: Identifiable, Equatable, Sendable {
    let primaryPage: Int
    let visualPages: [Int]
    let lowPage: Int
    let highPage: Int

    var id: Int { primaryPage }

    var isSpread: Bool {
        visualPages.count > 1
    }

    var badgeText: String {
        isSpread ? "\(lowPage)-\(highPage)" : "\(lowPage)"
    }

    func badgeText(locale: Locale) -> String {
        let style = IntegerFormatStyle<Int>.number.grouping(.never).locale(locale)
        return isSpread
            ? "\(lowPage.formatted(style))-\(highPage.formatted(style))"
            : lowPage.formatted(style)
    }

    var accessibilityLabel: LocalizedStringResource {
        isSpread
            ? .accessibilityThumbnailPages(first: lowPage, last: highPage)
            : .accessibilityThumbnailPage(page: lowPage)
    }

    static func activeItemID(
        for sliderValue: Float,
        state: ReadingReducer.State,
        pageHandler: PageHandler,
        isLandscape: Bool
    ) -> Int {
        let setting = state.readingSetting
        let anchorPage = max(Int(sliderValue), 1)
        let dataSource = state.containerDataSource(
            setting: setting,
            isLandscape: isLandscape
        )
        let activePosition = pageHandler.mapToPager(
            index: anchorPage,
            setting: setting,
            isLandscape: isLandscape
        )
        return dataSource.dropFirst(activePosition).first ?? anchorPage
    }

    static func items(
        positions: [Int],
        state: ReadingReducer.State,
        setting: Setting,
        isLandscape: Bool
    ) -> [MacReaderThumbnailItem] {
        positions.compactMap { positionPage in
            let config = state.imageContainerConfigs(
                index: positionPage,
                setting: setting,
                isLandscape: isLandscape
            )
            var visualPages = [Int]()
            if config.isFirstAvailable {
                visualPages.append(config.firstIndex)
            }
            if config.isSecondAvailable {
                visualPages.append(config.secondIndex)
            }
            guard let lowPage = visualPages.min(), let highPage = visualPages.max() else {
                return nil
            }
            return MacReaderThumbnailItem(
                primaryPage: positionPage,
                visualPages: visualPages,
                lowPage: lowPage,
                highPage: highPage
            )
        }
    }
}

struct MacReaderThumbnailStrip: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @Binding private var showsSliderPreview: Bool
    @Binding private var sliderValue: Float
    private let items: [MacReaderThumbnailItem]
    private let activeItemID: Int
    private let pageCount: Int
    private let readoutText: String
    private let isReversed: Bool
    private let previewURLs: [Int: URL]
    private let focusedTarget: FocusState<MacReaderFocusTarget?>.Binding
    private let onSelectPage: (Int) -> Void
    private let fetchPreviewURLsAction: (Int) -> Void
    private let onHeightChange: (CGFloat) -> Void

    private struct StripScrollTrigger: Equatable {
        let activeItemID: Int
        let firstItem: MacReaderThumbnailItem?
        let itemCount: Int
        let isReversed: Bool
        let roundedWidth: Int
    }

    @State private var hoveredItemID: Int?
    @State private var keyboardHighlightedID: Int?
    @State private var visibleItemIDs = [Int]()
    @State private var scrollPosition = ScrollPosition(idType: Int.self)
    @State private var stripWidth: CGFloat = 0

    init(
        showsSliderPreview: Binding<Bool>,
        sliderValue: Binding<Float>,
        items: [MacReaderThumbnailItem],
        activeItemID: Int,
        pageCount: Int,
        readoutText: String,
        isReversed: Bool,
        previewURLs: [Int: URL],
        focusedTarget: FocusState<MacReaderFocusTarget?>.Binding,
        onSelectPage: @escaping (Int) -> Void,
        fetchPreviewURLsAction: @escaping (Int) -> Void,
        onHeightChange: @escaping (CGFloat) -> Void
    ) {
        _showsSliderPreview = showsSliderPreview
        _sliderValue = sliderValue
        self.items = items
        self.activeItemID = activeItemID
        self.pageCount = pageCount
        self.readoutText = readoutText
        self.isReversed = isReversed
        self.previewURLs = previewURLs
        self.focusedTarget = focusedTarget
        self.onSelectPage = onSelectPage
        self.fetchPreviewURLsAction = fetchPreviewURLsAction
        self.onHeightChange = onHeightChange
    }

    private var usesHighContrastSurface: Bool {
        colorSchemeContrast == .increased || reduceTransparency
    }

    private var isStripFocused: Bool {
        focusedTarget.wrappedValue == .thumbnailStrip
    }

    var body: some View {
        if pageCount > 0 {
            VStack(spacing: 8) {
                if !items.isEmpty {
                    thumbnailScrollStrip
                }

                if pageCount > 1 {
                    sliderRow
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .macReaderGlassSurface(in: .rect(cornerRadius: 20, style: .continuous))
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .frame(maxWidth: 1016)
            .onGeometryChange(for: CGFloat.self, of: \.size.height, action: onHeightChange)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.readingLowerPanel)
        }
    }

    private var scrollTrigger: StripScrollTrigger {
        StripScrollTrigger(
            activeItemID: activeItemID,
            firstItem: items.first,
            itemCount: items.count,
            isReversed: isReversed,
            roundedWidth: Int(stripWidth.rounded())
        )
    }

    private var thumbnailScrollStrip: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .bottom, spacing: 12) {
                ForEach(items) { item in
                    MacReaderThumbnailTile(
                        item: item,
                        isActive: item.id == activeItemID,
                        isHovered: hoveredItemID == item.id,
                        isKeyboardHighlighted: isStripFocused && keyboardHighlightedID == item.id,
                        usesHighContrast: usesHighContrastSurface,
                        previewURLs: previewURLs,
                        onSelect: { onSelectPage(item.primaryPage) },
                        onHoverChange: { hovering in
                            hoveredItemID = hovering
                                ? item.id
                                : (hoveredItemID == item.id ? nil : hoveredItemID)
                        }
                    )
                    .id(item.id)
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal, Self.edgeFadeWidth)
            .padding(.vertical, 4)
        }
        .defaultScrollAnchor(.leading)
        .scrollPosition($scrollPosition, anchor: .center)
        .scrollIndicators(.hidden)
        .onScrollTargetVisibilityChange(idType: Int.self, threshold: 0.1) { visible in
            visibleItemIDs = visible
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
            stripWidth = width
        }
        .mask {
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [.clear, .black],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: Self.edgeFadeWidth)

                Color.black

                LinearGradient(
                    colors: [.black, .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: Self.edgeFadeWidth)
            }
        }
        .environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)
        .frame(height: 122)
        .focusable()
        .focusEffectDisabled()
        .focused(focusedTarget, equals: .thumbnailStrip)
        .onKeyPress(phases: [.down, .repeat]) { keyPress in
            handleStripKeyPress(keyPress)
        }
        .onChange(of: scrollTrigger, initial: true) { oldValue, newValue in
            guard newValue.roundedWidth > 0, newValue.itemCount > 0 else { return }
            if isStripFocused {
                keyboardHighlightedID = newValue.activeItemID
            }
            let shouldAnimate = !showsSliderPreview
                && oldValue.roundedWidth > 0
                && oldValue.activeItemID != newValue.activeItemID
                && oldValue.firstItem == newValue.firstItem
                && oldValue.itemCount == newValue.itemCount
                && oldValue.isReversed == newValue.isReversed
            scrollStrip(to: newValue.activeItemID, animated: shouldAnimate)
        }
        .onChange(of: isStripFocused) { _, focused in
            if focused {
                let initial = keyboardHighlightedID ?? activeItemID
                keyboardHighlightedID = initial
                scrollStrip(to: initial, animated: true)
            }
        }
        .onChange(of: previewRequestPages, initial: true) { _, pages in
            for page in pages where previewURLs[page] == nil {
                fetchPreviewURLsAction(page)
            }
        }
    }

    private static let edgeFadeWidth: CGFloat = 14

    static func scrollAnchor(
        for itemID: Int,
        in items: [MacReaderThumbnailItem]
    ) -> UnitPoint {
        if items.first?.id == itemID {
            return .leading
        }
        if items.last?.id == itemID {
            return .trailing
        }
        return .center
    }

    private var previewRequestPages: [Int] {
        var pages = [Int]()
        if let activeIndex = items.firstIndex(where: { $0.id == activeItemID }) {
            let lower = max(0, activeIndex - 5)
            let upper = min(items.count - 1, activeIndex + 5)
            for item in items[lower...upper] {
                pages.append(contentsOf: item.visualPages)
            }
        }
        for itemID in visibleItemIDs {
            if let item = items.first(where: { $0.id == itemID }) {
                pages.append(contentsOf: item.visualPages)
            }
        }
        return pages.removeDuplicates()
    }

    private var sliderRow: some View {
        HStack(spacing: 12) {
            Slider(
                value: $sliderValue,
                in: 1...Float(pageCount),
                label: EmptyView.init,
                onEditingChanged: { isEditing in
                    showsSliderPreview = isEditing
                }
            )
            .environment(\.layoutDirection, isReversed ? .rightToLeft : .leftToRight)
            .accessibilityLabel(.accessibilityPageSlider)
            .accessibilityValue(
                .accessibilityPageOf(current: Int(sliderValue), total: pageCount)
            )

            Text(readoutText)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .lineLimit(1)
                .environment(\.layoutDirection, .leftToRight)
                .frame(minWidth: 52, alignment: .trailing)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.readingSliderRow)
    }

    private func scrollStrip(to id: Int, animated: Bool) {
        let anchor = Self.scrollAnchor(for: id, in: items)
        if animated && !reduceMotion {
            withAnimation(.easeOut(duration: 0.2)) {
                scrollPosition.scrollTo(id: id, anchor: anchor)
            }
        } else {
            scrollPosition.scrollTo(id: id, anchor: anchor)
        }
    }

    private func handleStripKeyPress(_ keyPress: KeyPress) -> KeyPress.Result {
        guard !items.isEmpty else { return .ignored }
        let currentID = keyboardHighlightedID ?? activeItemID
        let currentIndex = items.firstIndex(where: { $0.id == currentID }) ?? 0

        switch keyPress.key {
        case .leftArrow, .rightArrow:
            let step: Int
            if keyPress.key == .leftArrow {
                step = isReversed ? 1 : -1
            } else {
                step = isReversed ? -1 : 1
            }
            let nextIndex = min(max(currentIndex + step, 0), items.count - 1)
            let nextID = items[nextIndex].id
            keyboardHighlightedID = nextID
            scrollStrip(to: nextID, animated: true)
            return .handled

        case .return, .space:
            onSelectPage(currentID)
            return .handled

        default:
            return .ignored
        }
    }
}

private struct MacReaderThumbnailTile: View {
    @Environment(\.locale) private var locale
    let item: MacReaderThumbnailItem
    let isActive: Bool
    let isHovered: Bool
    let isKeyboardHighlighted: Bool
    let usesHighContrast: Bool
    let previewURLs: [Int: URL]
    let onSelect: () -> Void
    let onHoverChange: (Bool) -> Void

    private static let activeBadgeLabel = Color(light: .white, dark: .black)

    private var singleWidth: CGFloat { isActive ? 55 : 50 }
    private var tileHeight: CGFloat { isActive ? 76 : 70 }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 2) {
                ForEach(item.visualPages, id: \.self) { page in
                    PreviewImageView(originalURL: previewURLs[page], usesCompactPlaceholder: true)
                        .frame(width: singleWidth, height: tileHeight)
                        .clipped()
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .clipShape(.rect(cornerRadius: 6, style: .continuous))
            .padding(4)
            .overlay {
                if isActive {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: 2)
                } else if isKeyboardHighlighted || isHovered {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(
                            Color.primary.opacity(isKeyboardHighlighted ? 0.75 : 0.35),
                            lineWidth: isKeyboardHighlighted ? 1.5 : 1
                        )
                }
            }

            Text(item.badgeText(locale: locale))
                .font(.caption2.weight(isActive ? .semibold : .regular))
                .monospacedDigit()
                .foregroundStyle(isActive ? Self.activeBadgeLabel : Color.secondary)
                .padding(.horizontal, 8)
                .frame(height: 18)
                .background {
                    if isActive {
                        Capsule().fill(Color.accentColor)
                    } else if usesHighContrast {
                        Capsule().fill(Color.primary.opacity(0.08))
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
        }
        .padding(3)
        .background {
            if isHovered && !isActive {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
            }
        }
        .contentShape(.rect)
        .onTapGesture(perform: onSelect)
        .onHover(perform: onHoverChange)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.accessibilityLabel)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(named: item.accessibilityLabel, onSelect)
    }
}
#endif
