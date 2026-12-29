import AppTools
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SwiftUI

/// Selects whether the macOS reader runs as a Stage 1 in-window overlay or Stage 2 standalone window.
public enum MacReaderPresentationMode: Equatable, Sendable {
    case inWindow
    case standaloneWindow
}

#if os(macOS)
enum MacReaderFocusTarget: Hashable {
    case canvas
    case closeButton
    case thumbnailsButton
    case dualPageButton
    case liveTextButton
    case settingsButton
    case thumbnailStrip
}

struct MacReaderTopBar: View {
    @Environment(\.controlActiveState) private var controlActiveState
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let presentationMode: MacReaderPresentationMode
    private let galleryTitle: String
    private let subtitle: String
    private let showsThumbnailStrip: Bool
    private let isDualPageActive: Bool
    private let canToggleDualPage: Bool
    private let isLiveTextEnabled: Bool
    @Binding private var exceptCover: Bool
    private let focusedTarget: FocusState<MacReaderFocusTarget?>.Binding
    private let dismissAction: () -> Void
    private let toggleThumbnailStripAction: () -> Void
    private let toggleDualPageAction: () -> Void
    private let toggleLiveTextAction: () -> Void
    private let openSettingsAction: () -> Void
    private let onHoverChange: (Bool) -> Void

    init(
        presentationMode: MacReaderPresentationMode,
        galleryTitle: String,
        subtitle: String,
        showsThumbnailStrip: Bool,
        isDualPageActive: Bool,
        canToggleDualPage: Bool,
        isLiveTextEnabled: Bool,
        exceptCover: Binding<Bool>,
        focusedTarget: FocusState<MacReaderFocusTarget?>.Binding,
        dismissAction: @escaping () -> Void,
        toggleThumbnailStripAction: @escaping () -> Void,
        toggleDualPageAction: @escaping () -> Void,
        toggleLiveTextAction: @escaping () -> Void,
        openSettingsAction: @escaping () -> Void,
        onHoverChange: @escaping (Bool) -> Void
    ) {
        self.presentationMode = presentationMode
        self.galleryTitle = galleryTitle
        self.subtitle = subtitle
        self.showsThumbnailStrip = showsThumbnailStrip
        self.isDualPageActive = isDualPageActive
        self.canToggleDualPage = canToggleDualPage
        self.isLiveTextEnabled = isLiveTextEnabled
        _exceptCover = exceptCover
        self.focusedTarget = focusedTarget
        self.dismissAction = dismissAction
        self.toggleThumbnailStripAction = toggleThumbnailStripAction
        self.toggleDualPageAction = toggleDualPageAction
        self.toggleLiveTextAction = toggleLiveTextAction
        self.openSettingsAction = openSettingsAction
        self.onHoverChange = onHoverChange
    }

    var body: some View {
        PlatformGlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if presentationMode == .inWindow {
                    toolbarCircleButton(
                        title: .close,
                        symbol: .xmark,
                        isSelected: false,
                        focusTarget: .closeButton,
                        action: dismissAction
                    )
                }

                titleCapsule

                Spacer(minLength: 16)

                HStack(spacing: 8) {
                    toolbarCircleButton(
                        title: .thumbnails,
                        symbol: .squareGrid2x2,
                        isSelected: showsThumbnailStrip,
                        focusTarget: .thumbnailsButton,
                        action: toggleThumbnailStripAction
                    )

                    toolbarCircleButton(
                        title: .dualPageMode,
                        symbol: isDualPageActive ? .bookFill : .book,
                        isSelected: isDualPageActive,
                        focusTarget: .dualPageButton,
                        action: toggleDualPageAction
                    )
                    .disabled(!canToggleDualPage)
                    .contextMenu {
                        Toggle(.showCoverAlone, isOn: $exceptCover)
                            .disabled(!isDualPageActive)
                    }

                    toolbarCircleButton(
                        title: .liveText,
                        symbol: .textViewfinder,
                        isSelected: isLiveTextEnabled,
                        focusTarget: .liveTextButton,
                        action: toggleLiveTextAction
                    )

                    toolbarCircleButton(
                        title: .readingSettings,
                        symbol: .gearshape,
                        isSelected: false,
                        focusTarget: .settingsButton,
                        action: openSettingsAction
                    )
                }
            }
            .padding(.top, 12)
            .padding(.leading, 80)
            .padding(.trailing, 16)
            .onHover(perform: onHoverChange)
        }
    }

    private var selectedSymbolColor: Color {
        if colorSchemeContrast == .increased || reduceTransparency {
            return Color(light: .white, dark: .black)
        }
        return controlActiveState == .inactive ? .primary : .white
    }

    private var titleCapsule: some View {
        MaxWidthHuggingLayout(maxWidth: 420) {
            VStack(alignment: .leading, spacing: 1) {
                Text(galleryTitle)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .accessibilityIdentifier(AccessibilityIdentifiers.readingPageIndicator)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .fixedSize(horizontal: false, vertical: true)
            .macReaderGlassSurface(in: .capsule)
        }
    }

    private func toolbarCircleButton(
        title: LocalizedStringResource,
        symbol: SFSymbol,
        isSelected: Bool,
        focusTarget: MacReaderFocusTarget,
        action: @escaping () -> Void
    ) -> some View {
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
