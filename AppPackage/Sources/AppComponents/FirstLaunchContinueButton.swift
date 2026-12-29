import AppTools
import Resources
public import SwiftUI

/// The Continue button shared by both first-launch screens (UI-SPEC C-1): a full-width, large, accent-filled glass
/// button that the hardware Return key triggers while it is enabled.
///
/// The label is white on the light accent and black on the dark one (UI-SPEC Color: white on #96D35F would be 1.8:1).
/// While the button is disabled the system's dimmed colours apply unchanged, so the label is coloured only when
/// enabled. Each screen sets `.disabled(...)` itself.
public struct FirstLaunchContinueButton: View {
    @Environment(\.isEnabled) private var isEnabled

    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        #if os(macOS)
        Button(action: action) {
            Text(.RLocalizable.ageWallContinue)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 50)
                .foregroundStyle(isEnabled ? Self.onAccentLabel : Color.primary.opacity(0.55))
        }
        .buttonStyle(MacFirstLaunchContinueButtonStyle(isEnabled: isEnabled))
        .keyboardShortcut(.defaultAction)
        #else
        Button(action: action) {
            Text(.RLocalizable.ageWallContinue)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .foregroundStyle(isEnabled ? Self.onAccentLabel : Color.secondary)
        }
        .platformGlassProminentButtonStyle()
        .interactiveHover(.highlight, in: .capsule)
        .controlSize(.large)
        .tint(.accentColor)
        .keyboardShortcut(.defaultAction)
        #endif
    }

    /// The label colour on the accent fill: white in light mode, black in dark mode.
    private static let onAccentLabel = Color(light: .white, dark: .black)
}

#if os(macOS)
private struct MacFirstLaunchContinueButtonStyle: ButtonStyle {
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var isHovering = false

    let isEnabled: Bool

    private var usesOpaqueSurface: Bool {
        colorSchemeContrast == .increased || reduceTransparency
    }

    private static let disabledFill = Color(
        light: Color(system: .gray5),
        dark: Color(system: .gray4)
    )

    private static let activeHighlight = Color(light: .black, dark: .white)

    func makeBody(configuration: Configuration) -> some View {
        let content = configuration.label
            .contentShape(.capsule)
            .background {
                if isEnabled, isHovering || configuration.isPressed {
                    Capsule()
                        .fill(Self.activeHighlight.opacity(configuration.isPressed ? 0.16 : 0.08))
                }
            }

        Group {
            if !isEnabled {
                content
                    .background(Self.disabledFill, in: .capsule)
                    .overlay {
                        if usesOpaqueSurface {
                            Capsule()
                                .strokeBorder(Color.primary.opacity(0.28), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
                    }
            } else if usesOpaqueSurface {
                content
                    .background(Color.accentColor, in: .capsule)
                    .overlay {
                        Capsule()
                            .strokeBorder(Color.primary.opacity(0.35), lineWidth: 1)
                            .allowsHitTesting(false)
                    }
            } else {
                content
                    .platformGlassEffect(.regular.tint(.accentColor).interactive(), in: .capsule)
            }
        }
        .onHover { isHovering = $0 }
    }
}
#endif

#Preview("Light") {
    VStack(spacing: 16) {
        FirstLaunchContinueButton {}
        FirstLaunchContinueButton {}
            .disabled(true)
    }
    .padding(24)
    .background(Color(system: .groupedBackground))
}

#Preview("Dark") {
    VStack(spacing: 16) {
        FirstLaunchContinueButton {}
        FirstLaunchContinueButton {}
            .disabled(true)
    }
    .padding(24)
    .background(Color(system: .groupedBackground))
    .preferredColorScheme(.dark)
}

#Preview("AX5") {
    FirstLaunchContinueButton {}
        .padding(24)
        .background(Color(system: .groupedBackground))
        .environment(\.dynamicTypeSize, .accessibility5)
}
