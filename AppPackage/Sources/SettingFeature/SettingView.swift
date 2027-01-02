import AppComponents
import AppTools
public import ComposableArchitecture
import GalleryFeature
import ReadingSettingFeature
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct SettingView: View {
    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.isPresented) private var isPresented
    @Environment(\.tabBarPlacement) private var tabBarPlacement
    #else
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    #endif
    @Bindable private var store: StoreOf<SettingReducer>

    public init(store: StoreOf<SettingReducer>) {
        self.store = store
    }

    // MARK: SettingView
    public var body: some View {
        #if os(macOS)
        macBody
        #elseif os(visionOS)
        visionBody
        #else
        iosBody
        #endif
    }

    #if os(macOS)
    private var macBody: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(
                SettingReducer.RootScreen.allCases,
                selection: $store.selectedMacScreen.sending(\.selectMacScreen)
            ) { screen in
                Label(screen.value, systemSymbol: screen.symbol)
                    .tag(screen)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(240)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            NavigationStack(path: $store.scope(\.path, action: \.path)) {
                splitRootDestination(for: store.selectedMacScreen)
                    .formStyle(.grouped)
                    .toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Color.clear
                                .frame(width: 1, height: 1)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                        .platformSharedBackgroundHidden()
                    }
            } destination: { pathStore in
                destination(pathStore)
                    .formStyle(.grouped)
                    .toolbarTitleDisplayMode(.inline)
                    .navigationSubtitle(Text(verbatim: ""))
            }
        }
        .navigationSplitViewStyle(.balanced)
        .background {
            MacSettingsWindowConfigurator()
        }
    }
    #elseif os(visionOS)
    private var visionBody: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            List(selection: $store.selectedSidebarScreen.sending(\.selectSidebarScreen)) {
                ForEach(SettingReducer.RootScreen.allCases) { screen in
                    Label(screen.value, systemSymbol: screen.symbol)
                        .tag(screen)
                        .cellRowHover(.sidebarSelection)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(320)
            .navigationTitle(.RLocalizable.setting)
            .platformScrollEdgeEffect(.soft, for: .top)
        } detail: {
            NavigationStack(path: $store.scope(\.path, action: \.path)) {
                splitRootDestination(for: store.selectedMacScreen)
                    .formStyle(.grouped)
                    .toolbarTitleDisplayMode(.inline)
            } destination: { pathStore in
                destination(pathStore)
                    .formStyle(.grouped)
                    .toolbarTitleDisplayMode(.inline)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .sheet(item: $store.scope(\.standaloneLogin, action: \.standaloneLogin)) { loginStore in
            NavigationStack {
                LoginView(store: loginStore)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) {
                                store.send(.standaloneLogin(.dismiss))
                            }
                        }
                    }
            }
            .frame(idealWidth: 640, idealHeight: 640)
            .privacyMask()
        }
    }
    #endif

    #if os(macOS) || os(visionOS)
    @ContentBuilder
    private func splitRootDestination(for screen: SettingReducer.RootScreen) -> some View {
        switch screen {
        case .account:
            AccountSettingView(store: store.scope(\.macAccount, action: \.macAccount))
                #if os(macOS)
                .navigationSubtitle(Text(verbatim: ""))
                #endif
        case .general:
            GeneralSettingView(
                store: store.scope(\.macGeneral, action: \.macGeneral),
                tagTranslatorLoadingState: store.tagTranslatorLoadingState
            )
            #if os(macOS)
            .navigationSubtitle(Text(verbatim: ""))
            #endif
        case .appearance:
            AppearanceSettingView(store: store.scope(\.macAppearance, action: \.macAppearance))
                #if os(macOS)
                .navigationSubtitle(Text(verbatim: ""))
                #endif
        case .download:
            DownloadSettingView()
                #if os(macOS)
                .navigationSubtitle(Text(verbatim: ""))
                #endif
        case .reading:
            ReadingSettingView(store: store.scope(\.macReading, action: \.macReading))
                #if os(macOS)
                .navigationSubtitle(Text(verbatim: ""))
                #endif
        case .laboratory:
            LaboratorySettingView(store: store.scope(\.macLaboratory, action: \.macLaboratory))
                #if os(macOS)
                .navigationSubtitle(Text(verbatim: ""))
                #endif
        case .about:
            AboutView(store: store.scope(\.macAbout, action: \.macAbout))
        }
    }
    #endif

    #if os(iOS)
    /// The title mode this screen is designed around, which differs by how it is presented.
    ///
    /// As a tab root the screen owns the whole tab, so its title stays prominent while the list
    /// scrolls: that is what `inlineLarge` buys, and it is the designed appearance. Inside a sheet
    /// the same mode reads wrong — the sheet already carries a title band of its own, and a title
    /// that never yields makes the sheet look like a second, competing navigation bar — so a sheet
    /// takes the ordinary large title that collapses on scroll.
    private var designedTitleDisplayMode: ToolbarTitleDisplayMode {
        isPresented ? .platformLarge : .platformInlineLarge
    }

    private var iosBody: some View {
        NavigationStack(path: $store.scope(\.path, action: \.path)) {
            ScrollView {
                VStack(spacing: dynamicTypeSize.isAccessibilitySize ? 12 : 0) {
                    ForEach(SettingReducer.RootScreen.allCases) { screen in
                        SettingRow(rowType: screen) {
                            store.send(.settingRowTapped($0))
                        }
                    }
                }
                .padding(.vertical, 40).padding(.horizontal)
            }
            .platformScrollEdgeEffect(.soft, for: .top)
            .navigationTitle(.RLocalizable.setting)
            .toolbarTitleDisplayMode(designedTitleDisplayMode)
        } destination: { pathStore in
            destination(pathStore)
        }
        .platformScrollEdgeEffect(softBottomEdge ? .soft : .automatic, for: .bottom)
        .contentMargins(.bottom, softBottomEdge ? Self.softBottomEdgeClearance : 0, for: .scrollContent)
    }

    /// Whether a bottom tab bar floats over the pages, so their scroll content fades into the soft bottom edge.
    private var softBottomEdge: Bool {
        !isPresented && tabBarPlacement == .bottomBar
    }

    /// Room under the end of every page's scroll content, pushed pages included (the margin reaches their scroll
    /// views through the environment): the soft edge fades the last points above the tab bar, and a footer that ends
    /// flush with the bar's top, like General's analytics footer, was left half under the fade.
    private static let softBottomEdgeClearance: CGFloat = 16
    #endif

    // MARK: Destinations
    @ContentBuilder
    private func destination(_ pathStore: StoreOf<SettingPath>) -> some View {
        switch pathStore.case {
        case .account(let accountStore):
            AccountSettingView(store: accountStore)

        case .general(let generalStore):
            GeneralSettingView(
                store: generalStore,
                tagTranslatorLoadingState: store.tagTranslatorLoadingState
            )

        case .appearance(let appearanceStore):
            AppearanceSettingView(store: appearanceStore)

        case .login(let loginStore):
            LoginView(store: loginStore)

        case .ehSetting(let ehSettingStore):
            EhSettingView(store: ehSettingStore)

        case .appActivityLogs(let logsStore):
            AppActivityLogsView(store: logsStore)

        case .download:
            DownloadSettingView()

        case .reading(let readingStore):
            ReadingSettingView(store: readingStore)

        case .laboratory(let laboratoryStore):
            LaboratorySettingView(store: laboratoryStore)

        case .about(let aboutStore):
            AboutView(store: aboutStore)

        case .appIcon(let appIconStore):
            AppIconView(store: appIconStore)

        case .blockedUsers(let blockedUsersStore):
            BlockedUsersView(store: blockedUsersStore)

        case .filterRules(let filterRulesStore):
            FilterRulesView(store: filterRulesStore)

        case .myTags(let myTagsStore):
            MyTagsView(store: myTagsStore)

        case .gallery(let galleryStore):
            galleryDestination(galleryStore)
        }
    }
}

#if os(iOS)
// MARK: SettingRow
/// A root row is a `Button` whose label is the row's `Label`, so it carries the button role and
/// its visible title as both the VoiceOver label and the Voice Control name; a tap gesture with a
/// long-press tracking the pressed look gave it neither. The designed pressed background is drawn
/// by ``SettingRowStyle`` from the button's own pressed state instead.
private struct SettingRow: View {
    @Environment(\.colorScheme) private var colorScheme

    private let rowType: SettingReducer.RootScreen
    private let tapAction: (SettingReducer.RootScreen) -> Void

    private var color: Color {
        colorScheme == .light ? Color(system: .darkGray) : Color(system: .lightGray)
    }

    init(rowType: SettingReducer.RootScreen, tapAction: @escaping (SettingReducer.RootScreen) -> Void) {
        self.rowType = rowType
        self.tapAction = tapAction
    }

    var body: some View {
        Button {
            tapAction(rowType)
        } label: {
            Label {
                Text(rowType.value)
                    .fontWeight(.medium)
                    .font(.title3)
                    .foregroundStyle(color)
            } icon: {
                Image(systemSymbol: rowType.symbol)
                    .font(.largeTitle)
                    .foregroundStyle(color)
                    .padding(.trailing, 20)
                    .frame(width: 45, height: 45)
            }
        }
        .buttonStyle(SettingRowStyle(color: color))
    }
}

/// The root row's designed look: full-width leading content, the row's own padding, and a tinted
/// background at a tenth of the row colour for exactly as long as the row is pressed. `.plain`
/// has no hook for that background, which is why the row was previously a gesture pair rather
/// than a `Button`; reading `isPressed` here keeps the pressed look and the tap-on-release
/// behaviour of the original while letting the row be a real control.
private struct SettingRowStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 10)
            .padding(.horizontal, 20)
            .background(configuration.isPressed ? color.opacity(0.1) : .clear)
            .clipShape(.rect(cornerRadius: 10))
            .contentShape(.rect)
            .interactiveHover(.highlight, in: .rect(cornerRadius: 10))
    }
}
#endif

// MARK: Definition
extension SettingReducer.RootScreen {
    var value: LocalizedStringResource {
        switch self {
        case .account:
            return .settingStateRouteAccount
        case .general:
            return .settingStateRouteGeneral
        case .appearance:
            return .settingStateRouteAppearance
        case .download:
            return .settingStateRouteDownload
        case .reading:
            return .settingStateRouteReading
        case .laboratory:
            return .settingStateRouteLaboratory
        case .about:
            return .settingStateRouteAbout
        }
    }
    var symbol: SFSymbol {
        switch self {
        case .account:
            return .personFill
        case .general:
            return .switch2
        case .appearance:
            return .circleRighthalfFilled
        case .download:
            return .squareAndArrowDownOnSquare
        case .reading:
            return .newspaper
        case .laboratory:
            return .testtube2
        case .about:
            return .infoCircle
        }
    }
}

#Preview("Initial") {
    SettingView(
        store: .init(initialState: .init(), reducer: SettingReducer.init)
    )
}
