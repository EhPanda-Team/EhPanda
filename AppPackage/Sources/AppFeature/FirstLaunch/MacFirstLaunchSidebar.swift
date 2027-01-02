#if os(macOS) || os(visionOS)
import AppTools
import Resources
import SFSafeSymbols
import SwiftUI

enum MacSetupColors {
    static let onAccentLabel = Color(light: .white, dark: .black)

    static let contentPaneBackground = Color(
        light: .white,
        dark: Color(red: 36 / 255, green: 36 / 255, blue: 36 / 255)
    )

    static let boxFill = Color(
        light: .black.opacity(0.031),
        dark: .white.opacity(0.031)
    )

    static let controlSurface = Color(
        light: .white,
        dark: Color(red: 30 / 255, green: 30 / 255, blue: 30 / 255)
    )

    static let controlBorder = Color(
        light: .black.opacity(0.25),
        dark: .white.opacity(0.25)
    )

    static let hoverFill = Color.primary.opacity(0.04)
    static let activeBadgeFill = Color.accentColor.opacity(0.15)
}

struct MacFirstLaunchSidebar: View {
    let step: FirstLaunchReducer.Step

    @ScaledMetric(relativeTo: .headline) private var appNameSize: CGFloat = 16
    @ScaledMetric(relativeTo: .caption) private var macCheckmarkSize: CGFloat = 10.5
    @ScaledMetric(relativeTo: .subheadline) private var visionCheckmarkSize: CGFloat = 13

    private var isAgeStep: Bool {
        step == .ageWall
    }

    private var progressText: String {
        String(localized: isAgeStep ? .firstLaunchStep1Of2 : .firstLaunchStep2Of2)
    }

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: 44)

            VStack(alignment: .leading, spacing: 20) {
                appHeader
                stepChecklist
            }
            .padding(.top, 8)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)

            Spacer(minLength: 0)

            HStack {
                Text(verbatim: progressText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .accessibilityHidden(true)
        }
        .frame(width: 215)
        .frame(maxHeight: .infinity)
        .background(Color(system: .secondaryBackground))
        #else
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 24) {
                appHeader
                stepChecklist
            }
            .padding(.top, 32)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)

            Spacer(minLength: 0)

            HStack {
                Text(verbatim: progressText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
            .accessibilityHidden(true)
        }
        .frame(width: 320)
        .frame(maxHeight: .infinity)
        .background(.regularMaterial)
        #endif
    }

    private var appHeader: some View {
        VStack(alignment: .leading, spacing: Self.headerSpacing) {
            sidebarAppIcon
            VStack(alignment: .leading, spacing: Self.titleSpacing) {
                #if os(macOS)
                Text(verbatim: "EhPanda")
                    .font(.system(size: appNameSize, weight: .bold))
                    .foregroundStyle(.primary)
                Text(.firstLaunch)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                #else
                Text(verbatim: "EhPanda")
                    .font(.title.bold())
                    .foregroundStyle(.primary)
                Text(.firstLaunch)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                #endif
            }
        }
    }

    @ViewBuilder private var sidebarAppIcon: some View {
        #if os(macOS)
        MacFirstLaunchAppIcon(size: 52)
        #else
        if let icon = PlatformImage(named: "AppIcon_Default", in: .main) {
            Image(platformImage: icon)
                .resizable()
                .scaledToFit()
                .frame(width: 64, height: 64)
                .clipShape(.rect(cornerRadius: 64 * 0.225, style: .continuous))
                .accessibilityHidden(true)
                .accessibilityIgnoresInvertColors()
        }
        #endif
    }

    private var stepChecklist: some View {
        VStack(alignment: .leading, spacing: Self.checklistSpacing) {
            stepRow(
                number: "1",
                title: .firstLaunchStepAgeConfirmation,
                state: isAgeStep ? .active : .completed
            )
            stepRow(
                number: "2",
                title: .firstLaunchStepAnalytics,
                state: isAgeStep ? .upcoming : .active
            )
        }
        .accessibilityElement(children: .contain)
    }

    private enum StepRowState {
        case active
        case completed
        case upcoming

        var statusResource: LocalizedStringResource {
            switch self {
            case .active: .firstLaunchStepCurrent
            case .completed: .firstLaunchStepCompleted
            case .upcoming: .firstLaunchStepUpcoming
            }
        }
    }

    private func stepRow(
        number: String,
        title: LocalizedStringResource,
        state: StepRowState
    ) -> some View {
        HStack(spacing: Self.rowSpacing) {
            stepBadge(number: number, state: state)
            Text(title)
                .font(state == .active ? .body.weight(.semibold) : .body)
                .foregroundStyle(state == .active ? .primary : .secondary)
        }
        .padding(.vertical, Self.rowVerticalPadding)
        .padding(.horizontal, Self.rowHorizontalPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            state == .active ? MacSetupColors.activeBadgeFill : .clear,
            in: .rect(cornerRadius: Self.rowCornerRadius, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            String(
                localized: .firstLaunchStepAnnouncement(
                    progressText,
                    String(localized: title),
                    String(localized: state.statusResource)
                )
            )
        )
    }

    @ViewBuilder
    private func stepBadge(number: String, state: StepRowState) -> some View {
        let side = Self.badgeSize
        let numberFont: Font = Self.isVision ? .callout.bold() : .subheadline.bold()
        let upcomingFont: Font = Self.isVision ? .callout.weight(.medium) : .subheadline.weight(.medium)
        let checkmarkSize = Self.isVision ? visionCheckmarkSize : macCheckmarkSize

        switch state {
        case .active:
            Circle()
                .fill(Color.accentColor)
                .frame(width: side, height: side)
                .overlay {
                    Text(verbatim: number)
                        .font(numberFont)
                        .foregroundStyle(MacSetupColors.onAccentLabel)
                }
        case .completed:
            Circle()
                .fill(Color.accentColor)
                .frame(width: side, height: side)
                .overlay {
                    Image(systemSymbol: .checkmark)
                        .font(.system(size: checkmarkSize, weight: .bold))
                        .foregroundStyle(MacSetupColors.onAccentLabel)
                }
        case .upcoming:
            Circle()
                .strokeBorder(MacSetupColors.controlBorder, lineWidth: 1)
                .frame(width: side, height: side)
                .overlay {
                    Text(verbatim: number)
                        .font(upcomingFont)
                        .foregroundStyle(.secondary)
                }
        }
    }

    #if os(macOS)
    private static let isVision = false
    private static let headerSpacing: CGFloat = 10
    private static let titleSpacing: CGFloat = 2
    private static let checklistSpacing: CGFloat = 4
    private static let rowSpacing: CGFloat = 10
    private static let rowVerticalPadding: CGFloat = 8
    private static let rowHorizontalPadding: CGFloat = 10
    private static let rowCornerRadius: CGFloat = 8
    private static let badgeSize: CGFloat = 20
    #else
    private static let isVision = true
    private static let headerSpacing: CGFloat = 12
    private static let titleSpacing: CGFloat = 4
    private static let checklistSpacing: CGFloat = 8
    private static let rowSpacing: CGFloat = 12
    private static let rowVerticalPadding: CGFloat = 10
    private static let rowHorizontalPadding: CGFloat = 12
    private static let rowCornerRadius: CGFloat = 12
    private static let badgeSize: CGFloat = 28
    #endif
}

struct MacSetupStepLayout<Content: View, Bottom: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let mainSpacing: CGFloat
    private let mainBottomPadding: CGFloat
    private let content: Content
    private let bottom: Bottom

    init(
        mainSpacing: CGFloat,
        mainBottomPadding: CGFloat,
        @ViewBuilder content: () -> Content,
        @ViewBuilder bottom: () -> Bottom
    ) {
        self.mainSpacing = mainSpacing
        self.mainBottomPadding = mainBottomPadding
        self.content = content()
        self.bottom = bottom()
    }

    var body: some View {
        VStack(spacing: 0) {
            #if os(macOS)
            VStack(alignment: .leading, spacing: mainSpacing) {
                content
            }
            .padding(.top, 28)
            .padding(.horizontal, 28)
            .padding(.bottom, mainBottomPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            #else
            ScrollView {
                VStack(alignment: .leading, spacing: mainSpacing) {
                    content
                }
                .padding(.top, 40)
                .padding(.horizontal, 48)
                .padding(.bottom, mainBottomPadding)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            #endif

            Rectangle()
                .fill(Color(system: .separator))
                .frame(height: 1)

            #if os(macOS)
            HStack(spacing: 12) {
                bottom
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 51)
            #else
            HStack(spacing: 16) {
                bottom
            }
            .padding(.horizontal, 48)
            .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? 16 : 10)
            .frame(maxWidth: .infinity, minHeight: 84)
            #endif
        }
    }
}

#if os(visionOS)
struct VisionSetupContinueButton: View {
    @Environment(\.isEnabled) private var isEnabled

    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(.RLocalizable.ageWallContinue)
                .font(.headline)
                .foregroundStyle(isEnabled ? MacSetupColors.onAccentLabel : Color.secondary)
                .padding(.horizontal, 16)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .interactiveHover(.highlight, in: .capsule)
        .controlSize(.large)
        .tint(.accentColor)
        .keyboardShortcut(.defaultAction)
    }
}
#endif
#endif
