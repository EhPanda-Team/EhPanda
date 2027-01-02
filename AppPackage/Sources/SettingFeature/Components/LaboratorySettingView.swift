import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import Resources
import SFSafeSymbols
import Sharing
import SwiftUI

struct LaboratorySettingView: View {
    private let store: StoreOf<LaboratorySettingReducer>
    @Shared(.setting) private var setting: Setting

    init(store: StoreOf<LaboratorySettingReducer>) {
        self.store = store
    }

    var body: some View {
        Form {
            Section {
                LaboratoryOptionRow.bypassSNIFiltering(isOn: Binding($setting.bypassSNIFiltering))
                    .listRowInsets(.top, 16)
                    .listRowInsets(.bottom, 18)
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .navigationTitle(.laboratory)
        // Pushed from the Setting root, whose designed mode is `inlineLarge`, an automatic title resolves to the
        // inline one, and while a launch route builds the stack the mode is not settled yet, so it flips between
        // captures. Laboratory is a short page whose title is its heading: it always shows the large title.
        .toolbarTitleDisplayMode(.platformLarge)
        .onChange(of: setting.bypassSNIFiltering) { _, newValue in
            store.send(.bypassSNIFilteringChanged(newValue))
        }
    }
}

/// One option of the Laboratory page: a native switch carrying the option's title, a description, and a line that
/// says what turning it on costs. The switch is the only control; the rest is text read after it.
///
/// At the default text sizes the switch row is one line: the symbol tile, the title and the switch. The tile scales
/// with the title (capped at 56 pt), so at an accessibility size a title beside it would leave about 150 pt for the
/// title on a 393 pt phone; there the first line holds the tile and the switch alone and the title gets its own
/// full-width line below. The switch stays the one native `Toggle` in both layouts: at accessibility sizes it hides
/// its label (the label stays its accessibility name) and the visible title is a separate text that VoiceOver skips.
struct LaboratoryOptionRow: View {
    @Binding private var isOn: Bool
    private let title: LocalizedStringResource
    private let explanation: LocalizedStringResource
    private let cost: LocalizedStringResource
    private let symbol: SFSymbol

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .headline) private var scaledTile: CGFloat = 32

    private static let maxTile: CGFloat = 56
    private static let cornerRatio: CGFloat = 0.25
    private static let glyphRatio: CGFloat = 0.72
    /// Vision Pro draws its coloured symbol tiles solid with a white glyph, and its hairlines in white.
    private static let isVision: Bool = {
        #if os(visionOS)
        true
        #else
        ProcessInfo.processInfo.isiOSAppOnVision
        #endif
    }()

    init(
        isOn: Binding<Bool>, title: LocalizedStringResource, explanation: LocalizedStringResource,
        cost: LocalizedStringResource, symbol: SFSymbol
    ) {
        _isOn = isOn
        self.title = title
        self.explanation = explanation
        self.cost = cost
        self.symbol = symbol
    }

    /// The Bypass SNI Filtering option.
    static func bypassSNIFiltering(isOn: Binding<Bool>) -> Self {
        Self(
            isOn: isOn, title: .bypassSniFiltering, explanation: .bypassSniFilteringDescription,
            cost: .bypassSniFilteringCost, symbol: .theatermasksFill
        )
    }

    private var tile: CGFloat {
        min(scaledTile, Self.maxTile)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if dynamicTypeSize.isAccessibilitySize {
                accessibilityHeader
                    .padding(.bottom, 2)
            } else {
                AppToggle(isOn: $isOn) {
                    HStack(spacing: 12) {
                        symbolTile
                        titleText
                    }
                }
            }
            Text(explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            divider
            Text(cost)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    /// The tile and the switch on one line, centred on each other, and the title under them at the full row width.
    private var accessibilityHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                symbolTile
                Spacer(minLength: 12)
                AppToggle(isOn: $isOn) {
                    Text(title)
                }
                .labelsHidden()
            }
            titleText
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
        }
    }

    private var titleText: some View {
        Text(title)
            .font(.headline)
    }

    private var symbolTile: some View {
        Image(systemSymbol: symbol)
            .resizable()
            .scaledToFit()
            .frame(width: tile * Self.glyphRatio, height: tile * Self.glyphRatio)
            .foregroundStyle(Self.isVision ? Color.white : Color(system: .purple))
            .frame(width: tile, height: tile)
            .background(
                Self.isVision ? Color(system: .purple) : Color(system: .purple).opacity(0.15),
                in: .rect(cornerRadius: tile * Self.cornerRatio)
            )
            .accessibilityHidden(true)
    }

    @ViewBuilder private var divider: some View {
        if Self.isVision {
            Divider()
                .overlay(Color.white.opacity(0.2))
        } else {
            Divider()
        }
    }
}

#Preview("Initial") {
    NavigationStack {
        LaboratorySettingView(
            store: .init(initialState: .init(), reducer: LaboratorySettingReducer.init)
        )
    }
}

#Preview("Accessibility 5") {
    NavigationStack {
        LaboratorySettingView(
            store: .init(initialState: .init(), reducer: LaboratorySettingReducer.init)
        )
    }
    .environment(\.dynamicTypeSize, .accessibility5)
}
