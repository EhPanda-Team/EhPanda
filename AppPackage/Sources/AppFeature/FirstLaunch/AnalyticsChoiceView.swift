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
        #if os(macOS) || os(visionOS)
        MacSetupStepLayout(mainSpacing: Self.setupMainSpacing, mainBottomPadding: Self.setupBottomPadding) {
            VStack(alignment: .leading, spacing: Self.headerSpacing) {
                Text(.RLocalizable.consentTitle)
                    #if os(macOS)
                    .font(.system(size: macTitleSize, weight: .bold))
                    #else
                    .font(.largeTitle.bold())
                    #endif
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

            setupLevelsBox
        } bottom: {
            setupPrivacyLink
            Spacer(minLength: 12)
            #if os(macOS)
            FirstLaunchContinueButton {
                if let level = store.selectedLevel {
                    store.send(.analyticsContinue(level))
                }
            }
            .disabled(store.selectedLevel == nil)
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchContinue)
            #else
            VisionSetupContinueButton {
                if let level = store.selectedLevel {
                    store.send(.analyticsContinue(level))
                }
            }
            .disabled(store.selectedLevel == nil)
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchContinue)
            #endif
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

    #if os(macOS) || os(visionOS)
    #if os(macOS)
    private static let setupMainSpacing: CGFloat = 16
    private static let setupBottomPadding: CGFloat = 16
    private static let headerSpacing: CGFloat = 8
    private static let boxCornerRadius: CGFloat = 10
    private static let rowVerticalPadding: CGFloat = 10
    private static let rowHorizontalPadding: CGFloat = 16
    private static let radioSize: CGFloat = 16
    private static let radioDotSize: CGFloat = 6
    #else
    private static let setupMainSpacing: CGFloat = 24
    private static let setupBottomPadding: CGFloat = 24
    private static let headerSpacing: CGFloat = 10
    private static let boxCornerRadius: CGFloat = 16
    private static let rowVerticalPadding: CGFloat = 14
    private static let rowHorizontalPadding: CGFloat = 20
    private static let radioSize: CGFloat = 22
    private static let radioDotSize: CGFloat = 8
    #endif

    @ViewBuilder private var setupPrivacyLink: some View {
        if let url = URL(string: String(localized: .RConstant.contactPrivacyPolicy)) {
            Link(destination: url) {
                HStack(spacing: 4) {
                    Text(.RLocalizable.consentPrivacyLink)
                    Image(systemSymbol: .arrowUpForward)
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
                #if os(macOS)
                .font(.callout.weight(.medium))
                .foregroundStyle(Color.accentColor)
                .underline(isHoveringPrivacyLink)
                #else
                .font(.body.weight(.medium))
                .foregroundStyle(Color.accentColor)
                #endif
            }
            #if os(macOS)
            .pointerStyle(.link)
            .onHover { isHoveringPrivacyLink = $0 }
            #else
            .tint(.accentColor)
            .interactiveHover(.highlight, in: HoverTextCapsule())
            #endif
            .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchPrivacyLink)
        }
    }

    private var setupLevelsBox: some View {
        VStack(spacing: 0) {
            ForEach(Array(AnalyticsLevel.allCases.enumerated()), id: \.element) { index, level in
                if index > 0 {
                    Rectangle()
                        .fill(Color(system: .separator))
                        .frame(height: 1)
                }
                setupLevelRow(level)
            }
        }
        #if os(macOS)
        .background(MacSetupColors.boxFill, in: .rect(cornerRadius: Self.boxCornerRadius, style: .continuous))
        #else
        .background(.regularMaterial, in: .rect(cornerRadius: Self.boxCornerRadius, style: .continuous))
        #endif
        .clipShape(.rect(cornerRadius: Self.boxCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Self.boxCornerRadius, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
        }
        #if os(macOS)
        .focusSection()
        #endif
        .onKeyPress(.upArrow) {
            moveSelection(by: -1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            moveSelection(by: 1)
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(.RLocalizable.consentTitle)
    }

    private func setupLevelRow(_ level: AnalyticsLevel) -> some View {
        let isSelected = store.selectedLevel == level
        #if os(macOS)
        let isHovered = hoveredLevel == level
        let unselectedRadioFill = MacSetupColors.controlSurface
        #else
        let isHovered = false
        let unselectedRadioFill = Color(system: .tertiaryFill)
        #endif

        return Button {
            store.send(.binding(.set(\.selectedLevel, level)))
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(isSelected ? Color.accentColor : unselectedRadioFill)
                    .frame(width: Self.radioSize, height: Self.radioSize)
                    .overlay {
                        if isSelected {
                            Circle()
                                .fill(MacSetupColors.onAccentLabel)
                                .frame(width: Self.radioDotSize, height: Self.radioDotSize)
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
                        #if os(macOS)
                        .font(.system(size: macDescriptionSize))
                        #else
                        .font(.subheadline)
                        #endif
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(1.5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Self.rowVerticalPadding)
            .padding(.horizontal, Self.rowHorizontalPadding)
            .background(
                isSelected ? MacSetupColors.activeBadgeFill : (isHovered ? MacSetupColors.hoverFill : .clear)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        #if os(macOS)
        .onHover { isHovering in
            hoveredLevel = isHovering ? level : (hoveredLevel == level ? nil : hoveredLevel)
        }
        #else
        .interactiveHover(.highlight, in: .rect)
        #endif
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(AccessibilityIdentifiers.firstLaunchLevel(level.rawValue))
    }

    private func moveSelection(by offset: Int) {
        if let target = Self.nextAnalyticsLevel(from: store.selectedLevel, offset: offset) {
            store.send(.binding(.set(\.selectedLevel, target)))
        }
    }
    #endif

    /// Returns the next analytics level when stepping by `offset` with wraparound, or the edge case on `nil`.
    nonisolated static func nextAnalyticsLevel(
        from current: AnalyticsLevel?,
        offset: Int
    ) -> AnalyticsLevel? {
        let levels = AnalyticsLevel.allCases
        guard !levels.isEmpty else { return nil }
        if let current, let index = levels.firstIndex(of: current) {
            let nextIndex = (index + offset % levels.count + levels.count) % levels.count
            return levels.indices.contains(nextIndex) ? levels[nextIndex] : nil
        }
        return offset < 0 ? levels.last : levels.first
    }

    /// Opens the website's privacy page in the default browser. Its hit area is 44pt tall while the layout keeps
    /// the text's own height, so the 8pt and 16pt gaps around it read as the spec draws them.
    @ViewBuilder private var privacyLink: some View {
        if let url = URL(string: String(localized: .RConstant.contactPrivacyPolicy)) {
            Link(destination: url) {
                HStack(spacing: 4) {
                    Text(.RLocalizable.consentPrivacyLink)
                    Image(systemSymbol: .arrowUpForward)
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
