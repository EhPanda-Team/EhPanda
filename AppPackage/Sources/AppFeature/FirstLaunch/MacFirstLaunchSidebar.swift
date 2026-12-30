#if os(macOS)
import AppTools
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
    @ScaledMetric(relativeTo: .caption) private var checkmarkSize: CGFloat = 10.5

    private var isAgeStep: Bool {
        step == .ageWall
    }

    private var progressText: String {
        String(localized: isAgeStep ? .firstLaunchStep1Of2 : .firstLaunchStep2Of2)
    }

    var body: some View {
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
            }
            .padding(.horizontal, 16)
            .frame(height: 52)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
        }
        .frame(width: 215)
        .frame(maxHeight: .infinity)
        .background(Color(system: .secondaryBackground))
    }

    private var appHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            MacFirstLaunchAppIcon(size: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "EhPanda")
                    .font(.system(size: appNameSize, weight: .bold))
                    .foregroundStyle(.primary)
                Text(.firstLaunch)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var stepChecklist: some View {
        VStack(alignment: .leading, spacing: 4) {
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
        HStack(spacing: 10) {
            stepBadge(number: number, state: state)
            Text(title)
                .font(state == .active ? .body.weight(.semibold) : .body)
                .foregroundStyle(state == .active ? .primary : .secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            state == .active ? MacSetupColors.activeBadgeFill : .clear,
            in: .rect(cornerRadius: 8, style: .continuous)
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
        switch state {
        case .active:
            Circle()
                .fill(Color.accentColor)
                .frame(width: 20, height: 20)
                .overlay {
                    Text(verbatim: number)
                        .font(.subheadline.bold())
                        .foregroundStyle(MacSetupColors.onAccentLabel)
                }
        case .completed:
            Circle()
                .fill(Color.accentColor)
                .frame(width: 20, height: 20)
                .overlay {
                    Image(systemSymbol: .checkmark)
                        .font(.system(size: checkmarkSize, weight: .bold))
                        .foregroundStyle(MacSetupColors.onAccentLabel)
                }
        case .upcoming:
            Circle()
                .strokeBorder(MacSetupColors.controlBorder, lineWidth: 1)
                .frame(width: 20, height: 20)
                .overlay {
                    Text(verbatim: number)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
        }
    }
}

struct MacSetupStepLayout<Content: View, Bottom: View>: View {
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
            VStack(alignment: .leading, spacing: mainSpacing) {
                content
            }
            .padding(.top, 28)
            .padding(.horizontal, 28)
            .padding(.bottom, mainBottomPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            Rectangle()
                .fill(Color(system: .separator))
                .frame(height: 1)

            HStack(spacing: 12) {
                bottom
            }
            .padding(.horizontal, 28)
            .frame(height: 51)
            .frame(maxWidth: .infinity)
        }
    }
}
#endif
