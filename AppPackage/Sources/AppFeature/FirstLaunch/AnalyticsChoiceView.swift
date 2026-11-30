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
    }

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
