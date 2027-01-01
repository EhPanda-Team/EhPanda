import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import FeedbackFeature
import Resources
import SwiftUI
import SystemNotification

struct AboutView: View {
    @Bindable private var store: StoreOf<AboutReducer>

    init(store: StoreOf<AboutReducer>) {
        self.store = store
    }

    private var version: String {
        [
            String(localized: .version),
            AppInfo.version, "(\(AppInfo.build))"
        ]
        .joined(separator: " ")
    }

    #if os(macOS)
    static func macNavigationTitle(
        appName: String = String(localized: .ehPanda),
        version: String = AppInfo.version,
        build: String = AppInfo.build
    ) -> String {
        "\(appName) \(version) (\(build))"
    }
    #endif

    var body: some View {
        Form {
            if store.isFeedbackAvailable {
                feedbackSection
            }
            #if os(visionOS)
            Section {
                ForEach(contacts) { contact in
                    LinkRow(destination: contact.destination, title: Text(contact.text))
                }
            } header: {
                if !store.isFeedbackAvailable {
                    visionVersionHeader
                }
            }
            #else
            Section {
                ForEach(contacts) { contact in
                    LinkRow(destination: contact.destination, title: Text(contact.text))
                }
            }
            #endif
            Section(.specialThanks) {
                ForEach(specialThanks) { specialThank in
                    LinkRow(destination: specialThank.destination, title: Text(specialThank.text))
                }
            }
            if store.codeContributors?.isEmpty != true {
                Section(.codeContributors) {
                    featuredContributorRows
                }
            }
            Section(.translationContributors) {
                ForEach(Self.translationContributors) { translationContributor in
                    LinkRow(
                        destination: translationContributor.destination,
                        title: Text(translationContributor.text)
                    )
                }
            }
            Section(.acknowledgements) {
                ForEach(acknowledgements) { acknowledgement in
                    LinkRow(destination: acknowledgement.destination, title: Text(acknowledgement.text))
                }
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .sheet(item: $store.scope(\.$feedback, action: \.feedback)) { feedbackStore in
            FeedbackSheet(store: feedbackStore)
                #if os(visionOS)
                .frame(idealWidth: 640, minHeight: 500)
                #endif
        }
        .toast($store.scope(\.$toast, action: \.toast))
        #if os(macOS)
        .navigationTitle(Text(verbatim: Self.macNavigationTitle()))
        #else
        .navigationTitle(.ehPanda)
        #endif
        .toolbar {
            #if os(iOS)
            // The large subtitle slot is iOS only; Phase 26 and Phase 33 design where the copyright and version go.
            ToolbarItem(placement: .largeSubtitle) {
                VStack(alignment: .leading) {
                    Text(.Constant.copyright)
                    Text(version)
                }
                .foregroundStyle(.gray)
                .font(.caption2.bold())
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }
            #endif
        }
    }

    private var feedbackSection: some View {
        Section {
            Button {
                store.send(.feedbackTapped)
            } label: {
                Text(.feedbackAboutRow)
                    .fontWeight(.medium)
                    .withArrow()
                    .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            #endif
            .foregroundStyle(.primary)
            .accessibilityIdentifier(AccessibilityIdentifiers.aboutFeedbackRow)
            .cellRowHover()
        } header: {
            #if os(visionOS)
            visionVersionHeader
            #endif
        } footer: {
            Text(.feedbackAboutFooter)
        }
    }

    #if os(visionOS)
    private var visionVersionHeader: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(.Constant.copyright)
            Text(version)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
        .textCase(nil)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
    }
    #endif

    // MARK: Code level contributors
    @ViewBuilder
    private var featuredContributorRows: some View {
        if let contributors = store.codeContributors {
            ForEach(contributors) { contributor in
                LinkRow(destination: contributor.htmlURL, title: Text(verbatim: contributor.login))
            }
        } else if let error = store.codeContributorsLoadingState.failed {
            ErrorView(error: error, action: { store.send(.fetchCodeContributors) })
        } else {
            ProgressView()
                #if os(macOS)
                .controlSize(.small)
                #endif
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: Contacts
    private let contacts: [AboutLink] = {[
        .init(
            urlString: String(localized: .Constant.contactWebsite),
            text: .website
        ),
        .init(
            urlString: String(localized: .Constant.contactGitHub),
            text: .Constant.contactGitHubLink
        ),
        .init(
            urlString: String(localized: .Constant.contactDiscord),
            text: .Constant.contactDiscordLink
        ),
        .init(
            urlString: String(localized: .Constant.contactTelegram),
            text: .Constant.contactTelegramLink
        )
    ]}()

    // MARK: Special thanks
    private let specialThanks: [AboutLink] = {[
        .init(
            urlString: String(localized: .Constant.specialThanksTaylorlannisterLink),
            text: .Constant.specialThanksTaylorlannister
        ),
        .init(
            urlString: nil,
            text: .Constant.specialThanksLuminescentYq
        ),
        .init(
            urlString: String(localized: .Constant.specialThanksCaxerxLink),
            text: .Constant.specialThanksCaxerx
        ),
        .init(
            urlString: String(localized: .Constant.specialThanksHonjowLink),
            text: .Constant.specialThanksHonjow
        )
    ]}()

    // MARK: Translation contributors
    /// The fixed Translation Contributors list. Internal so `AboutReducerTests` can pin
    /// `AboutReducer.translationContributorLogins` against it.
    static let translationContributors: [AboutLink] = [
        .init(
            urlString: String(localized: .Constant.translationContributorNebulosaCatLink),
            text: .Constant.translationContributorNebulosaCat
        ),
        .init(
            urlString: String(localized: .Constant.translationContributorPaulHaeusslerLink),
            text: .Constant.translationContributorPaulHaeussler
        ),
        .init(
            urlString: String(localized: .Constant.translationContributorCaxerxLink),
            text: .Constant.translationContributorCaxerx
        ),
        .init(
            urlString: String(localized: .Constant.translationContributorNeKoOuOLink),
            text: .Constant.translationContributorNeKoOuO
        )
    ]

    // MARK: Acknowledgements
    private let acknowledgements: [AboutLink] = {[
        .init(
            urlString: String(localized: .Constant.acknowledgementKannaLink),
            text: .Constant.acknowledgementKanna
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementColorfulXLink),
            text: .Constant.acknowledgementColorfulX
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementKingfisherLink),
            text: .Constant.acknowledgementKingfisher
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementUiImageColorsLink),
            text: .Constant.acknowledgementUiImageColors
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementSfSafeSymbolsLink),
            text: .Constant.acknowledgementSfSafeSymbols
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementSwiftMarkdownLink),
            text: .Constant.acknowledgementSwiftMarkdown
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementSystemNotificationLink),
            text: .Constant.acknowledgementSystemNotification
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementEhTagTranslationDatabaseLink),
            text: .Constant.acknowledgementEhTagTranslationDatabase
        ),
        .init(
            urlString: String(localized: .Constant.acknowledgementTcaLink),
            text: .Constant.acknowledgementTca
        )
    ]}()
}

// MARK: LinkRow
private struct LinkRow: View {
    let destination: URL?
    let title: Text

    var body: some View {
        Group {
            let title = title
                .fontWeight(.medium)

            if let destination {
                Link(destination: destination) {
                    title.withExternalLinkArrow()
                }
                .cellRowHover()
            } else {
                title
            }
        }
        .foregroundStyle(.primary)
    }
}

// MARK: Definition
struct AboutLink: Identifiable {
    var id: String { urlString ?? text.key }

    /// The page the row opens, or `nil` for a row that only names its subject.
    let urlString: String?
    let text: LocalizedStringResource

    var destination: URL? { urlString.flatMap({ URL(string: $0) }) }
}

#Preview("Initial") {
    var state = AboutReducer.State()
    state.codeContributors = ["aalberrty", "xioxin"].enumerated().compactMap({ offset, login in
        URL(string: "https://github.com/\(login)").map({ url in
            GitHubContributor(id: offset, login: login, htmlURL: url, accountType: "User")
        })
    })
    return NavigationStack {
        AboutView(store: Store(initialState: state, reducer: AboutReducer.init))
    }
}
