import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
import ComposableArchitecture
import CookieClient
import ImageLimitFeature
import Resources
import SFSafeSymbols
import Sharing
import SwiftUI
import SystemNotification

struct AccountSettingView: View {
    @Bindable private var store: StoreOf<AccountSettingReducer>
    @Shared(.setting) private var setting: Setting
    @SharedReader(.didLogin) private var didLogin: Bool

    init(store: StoreOf<AccountSettingReducer>) {
        self.store = store
    }

    // MARK: AccountSettingView
    var body: some View {
        Form {
            Section {
                Picker(.website, selection: $store.galleryHost.sending(\.galleryHostChanged)) {
                    ForEach(GalleryHost.allCases) {
                        Text($0.rawValue).tag($0)
                    }
                }
                #if os(macOS)
                .pickerStyle(.menu)
                #else
                .pickerStyle(.segmented)
                .labelsHidden()
                #endif

                AccountSection(
                    galleryHost: setting.galleryHost,
                    showNewDawnGreeting: Binding($setting.showNewDawnGreeting),
                    bypassSNIFiltering: setting.bypassSNIFiltering,
                    loginAction: { store.send(.delegate(.pushLogin)) },
                    logoutDialogAction: { store.send(.logoutButtonTapped) },
                    logoutConfirmationDialog: $store.scope(
                        \.$confirmationDialog, action: \.confirmationDialog
                    ),
                    openHostSettingsAction: { store.send(.delegate(.pushEhSetting)) },
                    manageTagsAction: { store.send(.delegate(.pushMyTags)) }
                )
            }
            if didLogin {
                AccountImageLimitSection(
                    store: store.scope(\.imageLimit, action: \.imageLimit),
                    host: setting.galleryHost
                )
            }
            // Shown signed in and signed out: blocking is local to the device and needs no account (UI-SPEC C-10).
            Section {
                BlockedUsersRow(action: { store.send(.delegate(.pushBlockedUsers)) })
                FilterRulesRow(action: { store.send(.delegate(.pushFilterRules)) })
            }
            CookieSection(
                ehCookiesState: $store.ehCookiesState,
                exCookiesState: $store.exCookiesState,
                copyAction: { store.send(.copyCookies($0)) }
            )
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .toast($store.scope(\.$toast, action: \.toast))
        .navigationTitle(.account)
    }
}

// MARK: AccountSection
private struct AccountSection: View {
    @SharedReader(.didLogin) private var didLogin: Bool
    @Binding private var showNewDawnGreeting: Bool
    private let galleryHost: GalleryHost
    private let bypassSNIFiltering: Bool
    private let loginAction: () -> Void
    private let logoutDialogAction: () -> Void
    private let logoutConfirmationDialog:
        Binding<Store<ConfirmationDialogState<AccountSettingReducer.Dialog>, AccountSettingReducer.Dialog>?>
    private let openHostSettingsAction: () -> Void
    private let manageTagsAction: () -> Void

    init(
        galleryHost: GalleryHost,
        showNewDawnGreeting: Binding<Bool>, bypassSNIFiltering: Bool,
        loginAction: @escaping () -> Void,
        logoutDialogAction: @escaping () -> Void,
        logoutConfirmationDialog:
            Binding<Store<ConfirmationDialogState<AccountSettingReducer.Dialog>, AccountSettingReducer.Dialog>?>,
        openHostSettingsAction: @escaping () -> Void,
        manageTagsAction: @escaping () -> Void
    ) {
        self.galleryHost = galleryHost
        _showNewDawnGreeting = showNewDawnGreeting
        self.bypassSNIFiltering = bypassSNIFiltering
        self.loginAction = loginAction
        self.logoutDialogAction = logoutDialogAction
        self.logoutConfirmationDialog = logoutConfirmationDialog
        self.openHostSettingsAction = openHostSettingsAction
        self.manageTagsAction = manageTagsAction
    }

    var body: some View {
        if !didLogin {
            Button(action: loginAction) {
                Text(.RLocalizable.login)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            .foregroundStyle(.tint)
            #endif
            .cellRowHover()
        } else {
            Button(role: .destructive, action: logoutDialogAction) {
                Text(.logout)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.plain)
            .foregroundStyle(.red)
            #endif
            .confirmationDialog(logoutConfirmationDialog)
            .cellRowHover()
            Group {
                if !bypassSNIFiltering {
                    Button(action: manageTagsAction) {
                        Text(.myTags)
                            .withArrow()
                            .contentShape(.rect)
                    }
                    #if os(macOS)
                    .buttonStyle(.plain)
                    #endif
                    .cellRowHover()
                }
                Button(action: openHostSettingsAction) {
                    Text(.hostSettings(galleryHost.rawValue))
                        .withArrow()
                        .contentShape(.rect)
                }
                #if os(macOS)
                .buttonStyle(.plain)
                #endif
                .cellRowHover()
                AppToggle(.showNewDawnGreeting, isOn: $showNewDawnGreeting)
            }
            .foregroundStyle(.primary)
        }
    }
}

// MARK: BlockedUsersRow
/// The row that opens the Blocked Users list, with how many names it holds before the chevron, 0 included (C-10).
///
/// It is one element: the visible title is its label, so Voice Control can name it, and the count is its value, so
/// VoiceOver reads "Blocked Users, 2" as a title and a number rather than two texts.
private struct BlockedUsersRow: View {
    @SharedReader(.blockedCommentUsers) private var blockedUsers: [BlockedCommentUser]
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(.RLocalizable.blockedUsers)
                Spacer()
                Text(blockedUsers.count, format: .number)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .withArrow()
            .contentShape(.rect)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
        .foregroundStyle(.primary)
        .accessibilityLabel(.RLocalizable.blockedUsers)
        .accessibilityValue(blockedUsers.count.formatted(.number))
        .accessibilityIdentifier(AccessibilityIdentifiers.settingBlockedUsers)
        .cellRowHover()
    }
}

private struct FilterRulesRow: View {
    @SharedReader(.siteFilterRules) private var siteFilterRules: SiteFilterRules
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack {
                Text(.filterRules)
                Spacer()
                Text(siteFilterRules.rules.count, format: .number)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .withArrow()
            .contentShape(.rect)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        #endif
        .foregroundStyle(.primary)
        .accessibilityLabel(.filterRules)
        .accessibilityValue(siteFilterRules.rules.count.formatted(.number))
        .accessibilityIdentifier(AccessibilityIdentifiers.settingFilterRules)
        .cellRowHover()
    }
}

// MARK: CookieSection
private struct CookieSection: View {
    @Binding private var ehCookiesState: CookiesState
    @Binding private var exCookiesState: CookiesState
    private let copyAction: (GalleryHost) -> Void

    init(
        ehCookiesState: Binding<CookiesState>,
        exCookiesState: Binding<CookiesState>,
        copyAction: @escaping (GalleryHost) -> Void
    ) {
        _ehCookiesState = ehCookiesState
        _exCookiesState = exCookiesState
        self.copyAction = copyAction
    }

    var body: some View {
        Section(GalleryHost.ehentai.rawValue) {
            CookieRow(cookieState: $ehCookiesState.memberID)
            CookieRow(cookieState: $ehCookiesState.passHash)
            copyCookiesRow(for: .ehentai)
        }
        Section(GalleryHost.exhentai.rawValue) {
            CookieRow(cookieState: $exCookiesState.igneous)
            CookieRow(cookieState: $exCookiesState.memberID)
            CookieRow(cookieState: $exCookiesState.passHash)
            copyCookiesRow(for: .exhentai)
        }
    }

    @ViewBuilder
    private func copyCookiesRow(for host: GalleryHost) -> some View {
        #if os(macOS)
        HStack {
            Spacer()
            Button(.copyCookies) {
                copyAction(host)
            }
        }
        #else
        Button(.copyCookies) {
            copyAction(host)
        }
        .foregroundStyle(.tint)
        .font(.subheadline)
        .cellRowHover()
        #endif
    }
}

// MARK: CookieRow
private struct CookieRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var layoutDirection
    @Binding private var cookieState: CookieState

    init(cookieState: Binding<CookieState>) {
        _cookieState = cookieState
    }

    /// A title-and-value row whose priorities are inverted above the default size
    /// (Phase 16 finding #24).
    ///
    /// The value is the whole point of the row: a credential fragment the user came here to read
    /// off, reproduced nowhere else in the app — the copy button next to it puts it on the
    /// pasteboard but never shows it. On one line it is also the half with no floor, so as the key
    /// beside it wraps to four lines the thirty-two-character hash is ellipsised down to three
    /// characters. Above the default size the pair therefore stops sharing a line: the key takes
    /// the first, with the validity glyph still trailing it, and the value takes the whole width
    /// underneath and wraps for as many lines as it needs.
    ///
    /// Wrapping is what the vertical axis buys — a single-line field would still scroll its text
    /// out of sight at these widths — and it is why the accessibility branch cannot inherit the
    /// designed row's trailing alignment either: a value that starts flush right and wraps reads as
    /// a ragged block, so it anchors leading like the key above it.
    ///
    /// The 8-point gap keeps the key and its value reading as one pair, well inside the form row's
    /// own vertical margins; the horizontal margins are the row's own and are untouched, so neither
    /// line moves closer to the edge than the designed row already sits.
    var body: some View {
        row
            // The vertical-axis field's return key inserts a line break instead of dismissing the
            // keyboard. A cookie value never contains one, and the reducer's echo guard trims
            // spaces only, so a stray break would be written to the jar and bounce straight back as
            // a reload that replaces what is being typed. Filtering here rather than inside the
            // accessibility branch keeps one rule for both layouts: the single-line field below the
            // default size cannot produce a break, so there the filter never fires.
            .onChange(of: cookieState.editingText) {
                let singleLine = cookieState.editingText.filter({ !$0.isNewline })
                if singleLine != cookieState.editingText {
                    cookieState.editingText = singleLine
                }
            }
    }

    @ContentBuilder private var row: some View {
        #if os(macOS)
        HStack(spacing: 8) {
            keyLabel
            Spacer(minLength: 16)
            TextField(
                text: $cookieState.editingText,
                prompt: Text(cookieState.value.placeholder)
            ) {
                Text(verbatim: cookieState.key)
            }
            .labelsHidden()
            .textFieldStyle(.roundedBorder)
            .frame(maxWidth: 220)
            .submitLabel(.done)
            .autocorrectionDisabled(true)
            .multilineTextAlignment(layoutDirection == .rightToLeft ? .leading : .trailing)
            .environment(\.layoutDirection, .leftToRight)

            validityGlyph
        }
        #else
        if dynamicTypeSize <= .large {
            HStack {
                keyLabel

                TextField(
                    text: $cookieState.editingText,
                    prompt: Text(cookieState.value.placeholder)
                ) {
                    Text(verbatim: cookieState.key)
                }
                .labelsHidden()
                .submitLabel(.done)
                .autocorrectionDisabled(true)
                .multilineTextAlignment(layoutDirection == .rightToLeft ? .leading : .trailing)
                .platformTextInputAutocapitalization(nil)
                .environment(\.layoutDirection, .leftToRight)

                validityGlyph
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    keyLabel
                    Spacer()
                    validityGlyph
                }

                TextField(
                    text: $cookieState.editingText,
                    prompt: Text(cookieState.value.placeholder),
                    axis: .vertical
                ) {
                    Text(verbatim: cookieState.key)
                }
                .labelsHidden()
                .autocorrectionDisabled(true)
                .platformTextInputAutocapitalization(nil)
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.layoutDirection, .leftToRight)
            }
        }
        #endif
    }

    /// The cookie's name, carrying the validity that the glyph beside it shows sighted users.
    ///
    /// The state lives here rather than on the field or on a combined row: an `accessibilityValue`
    /// on the `TextField` would replace the cookie text it exists to read out, and folding the
    /// field into one combined element would take away its editing role. So the field stays a
    /// plain text field, the glyph is kept out of the accessibility tree, and the key announces
    /// "valid" or "invalid" as its value — the same fact the glyph's shape and colour convey.
    private var keyLabel: some View {
        Text(cookieState.key)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityValue(validityValue)
    }

    private var validityValue: LocalizedStringResource {
        cookieState.isValidForDisplay ? .accessibilityCookieValid : .accessibilityCookieInvalid
    }

    private var validityGlyph: some View {
        Image(systemSymbol: cookieState.isValidForDisplay ? .checkmarkCircle : .xmarkCircle)
            .foregroundStyle(cookieState.isValidForDisplay ? .accentColor : .red)
            .accessibilityHidden(true)
    }
}

extension CookieState {
    /// A cookie row displays valid only when the jar holds a non-empty, non-invalid value.
    /// Missing (`None`), expired, and `mystery` values render as invalid so signed-out rows
    /// never display a green valid checkmark.
    var isValidForDisplay: Bool {
        !value.isInvalid && !value.rawValue.trimmingCharacters(in: .whitespaces).isEmpty
    }
}

#Preview("Initial") {
    NavigationStack {
        AccountSettingView(
            store: .init(initialState: .init(), reducer: AccountSettingReducer.init)
        )
    }
}

// Sample values only: a seven-digit member id and a thirty-two-character hash, the two shapes the
// screen actually shows — the short one still reads whole at XXL, the long one does not.
extension CookieState {
    fileprivate static var previewMemberID: Self {
        .init(key: "ipb_member_id", value: .init(rawValue: "1234567", localizedString: ""))
    }
    fileprivate static var previewPassHash: Self {
        .init(key: "ipb_pass_hash", value: .init(rawValue: "0a1b2c3d4e5f60718293a4b5c6d7e8f9", localizedString: ""))
    }
}

#Preview("Cookie rows, default size") {
    @Previewable @State var memberID = CookieState.previewMemberID
    @Previewable @State var passHash = CookieState.previewPassHash

    NavigationStack {
        Form {
            Section(GalleryHost.ehentai.rawValue) {
                CookieRow(cookieState: $memberID)
                CookieRow(cookieState: $passHash)
            }
        }
    }
    .environment(\.dynamicTypeSize, .large)
}

#Preview("Cookie rows, AX5") {
    @Previewable @State var memberID = CookieState.previewMemberID
    @Previewable @State var passHash = CookieState.previewPassHash

    NavigationStack {
        Form {
            Section(GalleryHost.ehentai.rawValue) {
                CookieRow(cookieState: $memberID)
                CookieRow(cookieState: $passHash)
            }
        }
    }
    .environment(\.dynamicTypeSize, .accessibility5)
}
