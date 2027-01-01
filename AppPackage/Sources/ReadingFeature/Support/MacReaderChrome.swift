import AppComponents
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import ReadingSettingFeature
import Resources
import SFSafeSymbols
import SwiftUI

/// Selects whether the macOS reader runs as a Stage 1 in-window overlay or Stage 2 standalone window.
public enum MacReaderPresentationMode: Equatable, Sendable {
    case inWindow
    case standaloneWindow
}

#if os(macOS)
enum MacReaderReadout {
    static func compact(pages: [Int], total: Int) -> String {
        if pages.count >= 2, let first = pages.first, let last = pages.last {
            return "\(first)-\(last) / \(total)"
        }
        return "\(pages.first ?? 1) / \(total)"
    }
}

enum MacReaderFocusTarget: Hashable {
    case canvas
    case closeButton
    case dualPageButton
    case liveTextButton
    case settingsButton
    case thumbnailStrip
}

struct MacReaderTitleCapsule: View {
    let galleryTitle: String
    let readoutText: String

    var body: some View {
        MaxWidthHuggingLayout(maxWidth: 420) {
            VStack(alignment: .leading, spacing: 1) {
                Text(galleryTitle)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Text(readoutText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .accessibilityIdentifier(AccessibilityIdentifiers.readingPageIndicator)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .frame(minHeight: 40)
            .fixedSize(horizontal: false, vertical: true)
            .macReaderGlassSurface(in: .capsule)
        }
    }
}

struct MacReaderToolbarActionButtons: View {
    private let isDualPageActive: Bool
    private let canToggleDualPage: Bool
    private let isLiveTextEnabled: Bool
    @Binding private var exceptCover: Bool
    @Binding private var readingSettingStore: StoreOf<ReadingSettingReducer>?
    private let focusedTarget: FocusState<MacReaderFocusTarget?>.Binding
    private let toggleDualPageAction: () -> Void
    private let toggleLiveTextAction: () -> Void
    private let openSettingsAction: () -> Void

    init(
        isDualPageActive: Bool,
        canToggleDualPage: Bool,
        isLiveTextEnabled: Bool,
        exceptCover: Binding<Bool>,
        readingSettingStore: Binding<StoreOf<ReadingSettingReducer>?>,
        focusedTarget: FocusState<MacReaderFocusTarget?>.Binding,
        toggleDualPageAction: @escaping () -> Void,
        toggleLiveTextAction: @escaping () -> Void,
        openSettingsAction: @escaping () -> Void
    ) {
        self.isDualPageActive = isDualPageActive
        self.canToggleDualPage = canToggleDualPage
        self.isLiveTextEnabled = isLiveTextEnabled
        _exceptCover = exceptCover
        _readingSettingStore = readingSettingStore
        self.focusedTarget = focusedTarget
        self.toggleDualPageAction = toggleDualPageAction
        self.toggleLiveTextAction = toggleLiveTextAction
        self.openSettingsAction = openSettingsAction
    }

    var body: some View {
        PlatformGlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                MacReaderToolbarCircleButton(
                    title: .dualPageMode,
                    symbol: isDualPageActive ? .bookFill : .book,
                    isSelected: isDualPageActive,
                    focusTarget: .dualPageButton,
                    focusedTarget: focusedTarget,
                    action: toggleDualPageAction
                )
                .disabled(!canToggleDualPage)
                .contextMenu {
                    Toggle(.showCoverAlone, isOn: $exceptCover)
                        .disabled(!isDualPageActive)
                }

                MacReaderToolbarCircleButton(
                    title: .liveText,
                    symbol: .textViewfinder,
                    isSelected: isLiveTextEnabled,
                    focusTarget: .liveTextButton,
                    focusedTarget: focusedTarget,
                    action: toggleLiveTextAction
                )

                MacReaderToolbarCircleButton(
                    title: .readingSettings,
                    symbol: .gearshape,
                    isSelected: readingSettingStore != nil,
                    focusTarget: .settingsButton,
                    focusedTarget: focusedTarget,
                    action: openSettingsAction
                )
                .popover(
                    isPresented: Binding($readingSettingStore),
                    attachmentAnchor: .rect(.bounds),
                    arrowEdge: .bottom
                ) {
                    if let settingsStore = readingSettingStore {
                        ReadingSettingView(store: settingsStore, isPopover: true)
                            .privacyMask()
                    }
                }
            }
        }
    }
}

struct MacReaderTopBar: View {
    private let galleryTitle: String
    private let readoutText: String
    private let isDualPageActive: Bool
    private let canToggleDualPage: Bool
    private let isLiveTextEnabled: Bool
    private let showsCloseButton: Bool
    private let isFullScreen: Bool
    private let fullScreenTopClearance: CGFloat
    @Binding private var exceptCover: Bool
    @Binding private var readingSettingStore: StoreOf<ReadingSettingReducer>?
    private let focusedTarget: FocusState<MacReaderFocusTarget?>.Binding
    private let dismissAction: () -> Void
    private let exitFullScreenAction: () -> Void
    private let toggleDualPageAction: () -> Void
    private let toggleLiveTextAction: () -> Void
    private let openSettingsAction: () -> Void

    static func leadingInset(isFullScreen: Bool) -> CGFloat {
        isFullScreen ? 14 : 80
    }

    static func topInset(isFullScreen: Bool, fullScreenTopClearance: CGFloat) -> CGFloat {
        isFullScreen ? fullScreenTopClearance + 8 : 6
    }

    init(
        galleryTitle: String,
        readoutText: String,
        isDualPageActive: Bool,
        canToggleDualPage: Bool,
        isLiveTextEnabled: Bool,
        showsCloseButton: Bool = true,
        isFullScreen: Bool = false,
        fullScreenTopClearance: CGFloat = 0,
        exceptCover: Binding<Bool>,
        readingSettingStore: Binding<StoreOf<ReadingSettingReducer>?>,
        focusedTarget: FocusState<MacReaderFocusTarget?>.Binding,
        dismissAction: @escaping () -> Void,
        exitFullScreenAction: @escaping () -> Void = {},
        toggleDualPageAction: @escaping () -> Void,
        toggleLiveTextAction: @escaping () -> Void,
        openSettingsAction: @escaping () -> Void
    ) {
        self.galleryTitle = galleryTitle
        self.readoutText = readoutText
        self.isDualPageActive = isDualPageActive
        self.canToggleDualPage = canToggleDualPage
        self.isLiveTextEnabled = isLiveTextEnabled
        self.showsCloseButton = showsCloseButton
        self.isFullScreen = isFullScreen
        self.fullScreenTopClearance = fullScreenTopClearance
        _exceptCover = exceptCover
        _readingSettingStore = readingSettingStore
        self.focusedTarget = focusedTarget
        self.dismissAction = dismissAction
        self.exitFullScreenAction = exitFullScreenAction
        self.toggleDualPageAction = toggleDualPageAction
        self.toggleLiveTextAction = toggleLiveTextAction
        self.openSettingsAction = openSettingsAction
    }

    var body: some View {
        PlatformGlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if isFullScreen {
                    MacReaderTrafficLightsView(
                        onClose: dismissAction,
                        onExitFullScreen: exitFullScreenAction
                    )
                    .frame(
                        width: MacReaderTrafficLightsView.groupSize.width,
                        height: MacReaderTrafficLightsView.groupSize.height
                    )
                    .padding(.trailing, 2)
                }

                if showsCloseButton {
                    MacReaderToolbarCircleButton(
                        title: .close,
                        symbol: .xmark,
                        isSelected: false,
                        focusTarget: .closeButton,
                        focusedTarget: focusedTarget,
                        action: dismissAction
                    )
                }

                MacReaderTitleCapsule(
                    galleryTitle: galleryTitle,
                    readoutText: readoutText
                )

                Spacer(minLength: 16)

                MacReaderToolbarActionButtons(
                    isDualPageActive: isDualPageActive,
                    canToggleDualPage: canToggleDualPage,
                    isLiveTextEnabled: isLiveTextEnabled,
                    exceptCover: $exceptCover,
                    readingSettingStore: $readingSettingStore,
                    focusedTarget: focusedTarget,
                    toggleDualPageAction: toggleDualPageAction,
                    toggleLiveTextAction: toggleLiveTextAction,
                    openSettingsAction: openSettingsAction
                )
            }
            .padding(
                .top,
                Self.topInset(
                    isFullScreen: isFullScreen,
                    fullScreenTopClearance: fullScreenTopClearance
                )
            )
            .padding(.leading, Self.leadingInset(isFullScreen: isFullScreen))
            .padding(.trailing, 16)
        }
    }
}

private struct MacReaderToolbarCircleButton: View {
    @Environment(\.controlActiveState) private var controlActiveState
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let title: LocalizedStringResource
    let symbol: SFSymbol
    let isSelected: Bool
    let focusTarget: MacReaderFocusTarget
    let focusedTarget: FocusState<MacReaderFocusTarget?>.Binding
    let action: () -> Void

    private var selectedSymbolColor: Color {
        if colorSchemeContrast == .increased || reduceTransparency {
            return Color(light: .white, dark: .black)
        }
        return controlActiveState == .inactive ? .primary : .white
    }

    var body: some View {
        Button(action: action) {
            Image(systemSymbol: symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(isSelected ? selectedSymbolColor : Color.primary)
                .frame(width: 36, height: 36)
                .contentShape(.circle)
        }
        .buttonStyle(MacReaderCircleButtonStyle(isSelected: isSelected))
        .focused(focusedTarget, equals: focusTarget)
        .accessibilityLabel(title)
        .accessibilityInputLabels([String(localized: title)])
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .help(title)
    }
}

private struct MaxWidthHuggingLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        let cappedWidth = proposal.width.map({ min($0, maxWidth) }) ?? maxWidth
        return subview.sizeThatFits(
            ProposedViewSize(width: cappedWidth, height: proposal.height)
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        guard let subview = subviews.first else { return }
        subview.place(
            at: bounds.origin,
            anchor: .topLeading,
            proposal: ProposedViewSize(bounds.size)
        )
    }
}

private struct MacReaderCircleButtonStyle: ButtonStyle {
    @State private var isHovering = false
    let isSelected: Bool

    private var highlightColor: Color {
        isSelected ? Color(light: .black, dark: .white) : Color.primary
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                if isHovering || configuration.isPressed {
                    Circle()
                        .fill(highlightColor.opacity(configuration.isPressed ? 0.16 : 0.08))
                }
            }
            .macReaderGlassSurface(
                in: .circle,
                isInteractive: true,
                tint: isSelected ? .accentColor : nil
            )
            .onHover { isHovering = $0 }
    }
}

struct MacReaderGlassSurfaceModifier<SurfaceShape: InsettableShape>: ViewModifier {
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    let shape: SurfaceShape
    let isInteractive: Bool
    let tint: Color?

    private var usesOpaqueContrastSurface: Bool {
        colorSchemeContrast == .increased || reduceTransparency
    }

    func body(content: Content) -> some View {
        if usesOpaqueContrastSurface {
            content
                .background(tint ?? Color(system: .secondaryBackground), in: shape)
                .overlay {
                    shape.strokeBorder(Color.primary.opacity(0.35), lineWidth: 1)
                        .allowsHitTesting(false)
                }
        } else {
            let baseGlass: PlatformGlass = isInteractive ? .regular.interactive() : .regular
            let styledGlass = tint.map({ baseGlass.tint($0) }) ?? baseGlass
            content.platformGlassEffect(styledGlass, in: shape)
        }
    }
}

extension View {
    func macReaderGlassSurface<SurfaceShape: InsettableShape>(
        in shape: SurfaceShape,
        isInteractive: Bool = false,
        tint: Color? = nil
    ) -> some View {
        modifier(
            MacReaderGlassSurfaceModifier(
                shape: shape,
                isInteractive: isInteractive,
                tint: tint
            )
        )
    }
}

#endif
