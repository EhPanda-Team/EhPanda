import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import Foundation
import Resources
import SFSafeSymbols
import SwiftUI

/// The analytics choice (UI-SPEC C-3; CONSENT-18-01, D-06a to D-06g): a neutral symbol, the title, the intro, the
/// Privacy Policy link, then the three levels in the order Minimal, Basic, Full, none selected, and Continue dimmed
/// until one is picked.
///
/// The intro is `consent.body` and `consent.footer` as one paragraph in one `Text` (D-06g, owner decision); both
/// strings stay as approved and only the separator between them depends on the language. A build that reports
/// crashes ends the paragraph with `consent.crash_reports` (owner decision, 2026-11-30). Basic carries the
/// "Recommended" label but is not pre-selected (D-06f). Nothing sits under the cards. The title is a
/// `FirstLaunchTitle`, which wraps freely and keeps a single word off its last line (UI-SPEC C-3).
struct AnalyticsChoiceView: View {
    #if os(macOS)
    @ScaledMetric(relativeTo: .title2) private var macTitleSize: CGFloat = 20
    @ScaledMetric(relativeTo: .callout) private var macDescriptionSize: CGFloat = 11.5
    @State private var isHoveringPrivacyLink = false
    @State private var hoveredLevel: AnalyticsLevel?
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
        MacSetupStepLayout(mainSpacing: 16, mainBottomPadding: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(.RLocalizable.consentTitle)
                    .font(.system(size: macTitleSize, weight: .bold))
                    .foregroundStyle(.primary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused(titleFocus, equals: .analyticsChoice)
                    .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAnalyticsTitle)
                Text(verbatim: Self.intro)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAnalyticsIntro)
            }

            macLevelsBox
        } bottom: {
            macPrivacyLink
            Spacer(minLength: 12)
            FirstLaunchContinueButton {
                if let level = store.selectedLevel {
                    store.send(.analyticsContinue(level))
                }
            }
            .disabled(store.selectedLevel == nil)
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchContinue)
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAnalyticsChoice)
        #else
        FirstLaunchPage(
            identifier: AccessibilityIdentifiers.firstLaunchAnalyticsChoice, compactTop: 32, regularTop: 72
        ) {
            VStack(spacing: 0) {
                Image(systemSymbol: .chartBarXaxis)
                    .font(.largeTitle)
                    .imageScale(.large)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                FirstLaunchTitle(.RLocalizable.consentTitle)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused(titleFocus, equals: .analyticsChoice)
                    .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAnalyticsTitle)
                    .padding(.top, 16)
                Text(verbatim: Self.intro)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchAnalyticsIntro)
                    .padding(.top, 8)
                privacyLink
                    .padding(.top, 8)
                levels
                    .padding(.top, 16)
            }
        } bottom: {
            FirstLaunchContinueButton {
                if let level = store.selectedLevel {
                    store.send(.analyticsContinue(level))
                }
            }
            .disabled(store.selectedLevel == nil)
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchContinue)
        }
        #endif
    }

    #if os(macOS)
    @ViewBuilder private var macPrivacyLink: some View {
        if let url = URL(string: String(localized: .RConstant.contactPrivacyPolicy)) {
            Link(destination: url) {
                HStack(spacing: 4) {
                    Text(.RLocalizable.consentPrivacyLink)
                    Image(systemSymbol: .arrowUpRight)
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
                .font(.callout.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .underline(isHoveringPrivacyLink)
            }
            .pointerStyle(.link)
            .onHover { isHoveringPrivacyLink = $0 }
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchPrivacyLink)
        }
    }

    private var macLevelsBox: some View {
        VStack(spacing: 0) {
            ForEach(Array(AnalyticsLevel.allCases.enumerated()), id: \.element) { index, level in
                if index > 0 {
                    Rectangle()
                        .fill(Color(system: .separator))
                        .frame(height: 1)
                }
                macLevelRow(level)
            }
        }
        .background(MacSetupColors.boxFill, in: .rect(cornerRadius: 10, style: .continuous))
        .clipShape(.rect(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
        }
        .focusSection()
        .onKeyPress(.upArrow) {
            moveMacSelection(by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveMacSelection(by: 1)
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(.RLocalizable.consentTitle)
    }

    private func macLevelRow(_ level: AnalyticsLevel) -> some View {
        let isSelected = store.selectedLevel == level
        let isHovered = hoveredLevel == level

        return Button {
            store.send(.binding(.set(\.selectedLevel, level)))
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(isSelected ? Color.accentColor : MacSetupColors.controlSurface)
                    .frame(width: 16, height: 16)
                    .overlay {
                        if isSelected {
                            Circle()
                                .fill(MacSetupColors.onAccentLabel)
                                .frame(width: 6, height: 6)
                        } else {
                            Circle()
                                .strokeBorder(MacSetupColors.controlBorder, lineWidth: 1)
                        }
                    }
                    .padding(.top, 2)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(level.name)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                        if level == .basic {
                            Text(.RLocalizable.consentLevelRecommended)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                                .padding(.vertical, 2)
                                .padding(.horizontal, 8)
                                .background(Color(system: .tertiaryFill), in: .capsule)
                        }
                    }
                    Text(level.levelDescription)
                        .font(.system(size: macDescriptionSize))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(
                isSelected ? MacSetupColors.activeBadgeFill : (isHovered ? MacSetupColors.hoverFill : .clear)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovering in
            hoveredLevel = isHovering ? level : (hoveredLevel == level ? nil : hoveredLevel)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchLevel(level.rawValue))
    }

    private func moveMacSelection(by offset: Int) {
        let levels = AnalyticsLevel.allCases
        let target: AnalyticsLevel?
        if let current = store.selectedLevel, let index = levels.firstIndex(of: current) {
            let nextIndex = (index + offset + levels.count) % levels.count
            target = levels.indices.contains(nextIndex) ? levels[nextIndex] : nil
        } else {
            target = offset < 0 ? levels.last : levels.first
        }
        if let target {
            store.send(.binding(.set(\.selectedLevel, target)))
        }
    }
    #endif

    /// Opens the website's privacy page in the default browser. Its hit area is 44pt tall while the layout keeps
    /// the text's own height, so the 8pt and 16pt gaps around it read as the spec draws them.
    @ViewBuilder private var privacyLink: some View {
        if let url = URL(string: String(localized: .RConstant.contactPrivacyPolicy)) {
            Link(destination: url) {
                HStack(spacing: 4) {
                    Text(.RLocalizable.consentPrivacyLink)
                    Image(systemSymbol: .arrowUpRight)
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .padding(.vertical, Self.linkHitPadding)
                .contentShape(.rect)
                .padding(.vertical, -Self.linkHitPadding)
            }
            .interactiveHover(.highlight, in: HoverTextCapsule())
            // A link takes the tint, the accent; the spec keeps the accent for selection (UI-SPEC Color).
            .tint(.primary)
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchPrivacyLink)
        }
    }

    private var levels: some View {
        VStack(spacing: 12) {
            ForEach(AnalyticsLevel.allCases, id: \.self) { level in
                ChoiceCard(
                    level.name,
                    description: level.levelDescription,
                    label: level == .basic ? .RLocalizable.consentLevelRecommended : nil,
                    isSelected: store.selectedLevel == level
                ) {
                    store.send(.binding(.set(\.selectedLevel, level)))
                }
                .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchLevel(level.rawValue))
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(.RLocalizable.consentTitle)
    }

    /// Half of what the link's hit area adds to a footnote line to reach 44pt.
    private static let linkHitPadding: CGFloat = 14

    /// `consent.body`, `consent.footer` and, in a build that reports crashes, `consent.crash_reports`, as one
    /// paragraph in the app's language.
    private static var intro: String {
        intro(
            body: String(localized: .RLocalizable.consentBody),
            footer: String(localized: .RLocalizable.consentFooter),
            crashReports: AppInfo.sentryDSN == nil ? nil : String(localized: .RLocalizable.consentCrashReports),
            languageCode: ResolvedAppLanguage.code
        )
    }

    /// The intro's sentences in order, joined by ``introSeparator(languageCode:)``.
    ///
    /// The crash reports sentence comes last, after the footer, so that the footer's "change this in Settings" cannot
    /// read as covering crash reports, which have no setting (owner decision, 2026-11-30). It is left out when
    /// `crashReports` is `nil`: a build from source has no crash reporting DSN and never sends a report, so its
    /// screen must not say it does.
    nonisolated static func intro(
        body: String,
        footer: String,
        crashReports: String?,
        languageCode: String?
    ) -> String {
        var sentences = [body, footer]
        if let crashReports {
            sentences.append(crashReports)
        }
        return sentences.joined(separator: introSeparator(languageCode: languageCode))
    }

    /// What joins the intro's sentences (D-06g): one space in en, de and ko; nothing in ja, zh-Hans and zh-Hant,
    /// whose sentences end in full-width punctuation.
    nonisolated static func introSeparator(languageCode: String?) -> String {
        switch languageCode {
        case "ja", "zh":
            ""
        default:
            " "
        }
    }
}

private extension AnalyticsLevel {
    var name: LocalizedStringResource {
        switch self {
        case .minimal: .RLocalizable.consentLevelMinimal
        case .basic: .RLocalizable.consentLevelBasic
        case .full: .RLocalizable.consentLevelFull
        }
    }

    var levelDescription: LocalizedStringResource {
        switch self {
        case .minimal: .RLocalizable.consentLevelMinimalDescription
        case .basic: .RLocalizable.consentLevelBasicDescription
        case .full: .RLocalizable.consentLevelFullDescription
        }
    }
}
