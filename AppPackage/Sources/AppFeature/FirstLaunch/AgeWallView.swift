import AppComponents
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import Resources
import SwiftUI

/// The age wall (UI-SPEC C-2; AGE-18-01, D-04, D-05): the app icon, the title, the body, the approved declaration as
/// a checkbox card, Continue dimmed until it is ticked, and the footnote, always rendered.
///
/// It is a statement by the user, never a check: there is no "No", no exit, no date picker, no age and no "18+".
/// The title is a `FirstLaunchTitle`, which wraps freely and keeps a single word off its last line (UI-SPEC C-3).
struct AgeWallView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(macOS)
    @ScaledMetric(relativeTo: .title2) private var macTitleSize: CGFloat = 20
    @State private var isHoveringDeclaration = false
    #endif

    @Bindable private var store: StoreOf<FirstLaunchReducer>
    private let titleFocus: AccessibilityFocusState<FirstLaunchReducer.Step?>.Binding

    init(
        store: StoreOf<FirstLaunchReducer>,
        titleFocus: AccessibilityFocusState<FirstLaunchReducer.Step?>.Binding
    ) {
        self.store = store
        self.titleFocus = titleFocus
    }

    var body: some View {
        #if os(macOS)
        MacSetupStepLayout(mainSpacing: 20, mainBottomPadding: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(.RLocalizable.ageWallTitle)
                    .font(.system(size: macTitleSize, weight: .bold))
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused(titleFocus, equals: .ageWall)
                    .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAgeWallTitle)
                Text(.RLocalizable.ageWallBody)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
            }

            macDeclarationBox
        } bottom: {
            footnote
            Spacer(minLength: 12)
            FirstLaunchContinueButton {
                store.send(.ageWallContinue)
            }
            .disabled(!store.isDeclarationTicked)
            .accessibilityHint(.RLocalizable.ageWallContinueHint, isEnabled: !store.isDeclarationTicked)
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchContinue)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAgeWall)
        #else
        FirstLaunchPage(identifier: AccessibilityIdentifiers.firstLaunchAgeWall, compactTop: 48, regularTop: 96) {
            VStack(spacing: 0) {
                appIcon
                FirstLaunchTitle(.RLocalizable.ageWallTitle)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused(titleFocus, equals: .ageWall)
                    .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAgeWallTitle)
                    .padding(.top, 24)
                Text(.RLocalizable.ageWallBody)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
                Toggle(isOn: $store.isDeclarationTicked) {
                    Text(.RLocalizable.ageWallDeclaration)
                }
                // Named by module: SwiftUI has a checkbox toggle style of its own on macOS.
                .toggleStyle(AppComponents.CheckboxToggleStyle())
                .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchDeclaration)
                .padding(.top, 32)
                if dynamicTypeSize.isAccessibilitySize {
                    footnote
                        .padding(.top, 16)
                }
            }
        } bottom: {
            VStack(spacing: 12) {
                FirstLaunchContinueButton {
                    store.send(.ageWallContinue)
                }
                .disabled(!store.isDeclarationTicked)
                .accessibilityHint(.RLocalizable.ageWallContinueHint, isEnabled: !store.isDeclarationTicked)
                .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchContinue)
                if !dynamicTypeSize.isAccessibilitySize {
                    footnote
                }
            }
        }
        #endif
    }

    #if os(macOS)
    private var macDeclarationBox: some View {
        Toggle(isOn: $store.isDeclarationTicked) {
            Text(.RLocalizable.ageWallDeclaration)
                .font(.body)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(MacDeclarationToggleStyle(isHovering: $isHoveringDeclaration))
        .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchDeclaration)
    }
    #endif

    /// The footnote, always shown (D-04): in the bar 12pt under Continue, or at accessibility sizes, where it would
    /// add three lines to the pinned bar, the last scroll item, 16pt under the checkbox card (D-17b, UI-SPEC C-2).
    private var footnote: some View {
        Text(.RLocalizable.ageWallFootnote)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("first_launch_age_wall_footnote")
    }

    /// The app's own icon, decorative: 80pt, or 120pt at accessibility sizes.
    @ViewBuilder private var appIcon: some View {
        if let icon = PlatformImage(named: "AppIcon_Default", in: .main) {
            let side: CGFloat = dynamicTypeSize.isAccessibilitySize ? 120 : 80
            Image(platformImage: icon)
                .resizable()
                .scaledToFit()
                .frame(width: side, height: side)
                .clipShape(.rect(cornerRadius: 18, style: .continuous))
                .accessibilityHidden(true)
                .accessibilityIgnoresInvertColors()
        }
    }
}

#if os(macOS)
private struct MacDeclarationToggleStyle: ToggleStyle {
    @Binding var isHovering: Bool

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Toggle(isOn: configuration.$isOn) {
                    configuration.label
                }
                .labelsHidden()
                .toggleStyle(.checkbox)
                .tint(.accentColor)
                .allowsHitTesting(false)
                .padding(.top, 2)

                configuration.label
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isHovering ? MacSetupColors.hoverFill : MacSetupColors.boxFill,
                in: .rect(cornerRadius: 10, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color(system: .separator), lineWidth: 1)
            }
            .contentShape(.rect(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) {
                configuration.label
            }
        }
    }
}
#endif
