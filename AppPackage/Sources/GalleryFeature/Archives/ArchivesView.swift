import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import Dependencies
import HapticsClient
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI
import SystemNotification

struct ArchivesView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(macOS) || os(visionOS)
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    #endif
    @SharedReader(.didLogin) private var didLogin: Bool

    @Bindable private var store: StoreOf<ArchivesReducer>
    /// The height of the pinned arrangement's funds-and-download footer. The footer is a safe-area bar of the column
    /// inside the toast's host, so the host's safe area does not include it, and the toast stands this much higher to
    /// clear it (T-1). Unused in the scrolling arrangement, where the footer scrolls with the grid.
    @State private var pinnedFooterHeight: CGFloat = 0
    private let gid: String
    private let galleryURL: URL?
    private let archiveURL: URL?
    private let isDetailLoading: Bool
    private let embedsNavigationStack: Bool

    init(
        store: StoreOf<ArchivesReducer>,
        gid: String,
        galleryURL: URL?,
        archiveURL: URL?,
        isDetailLoading: Bool = false,
        embedsNavigationStack: Bool = true
    ) {
        self.store = store
        self.gid = gid
        self.galleryURL = galleryURL
        self.archiveURL = archiveURL
        self.isDetailLoading = isDetailLoading
        self.embedsNavigationStack = embedsNavigationStack
    }

    // MARK: ArchiveView
    @ContentBuilder var body: some View {
        if embedsNavigationStack {
            NavigationStack {
                archiveBody
            }
        } else {
            archiveBody
        }
    }

    @ContentBuilder private var archiveBody: some View {
        if !didLogin && store.hathArchives.isEmpty {
            signedOutContent
                .navigationTitle(.archives)
        } else if let galleryURL, let archiveURL {
            loadedArchiveBody(galleryURL: galleryURL, archiveURL: archiveURL)
        } else if isDetailLoading {
            ArchivesSkeletonView()
                .navigationTitle(.archives)
        } else {
            ErrorView(error: .notFound)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(.archives)
        }
    }

    @ContentBuilder private var signedOutContent: some View {
        #if os(macOS) || os(visionOS)
        ContentUnavailableView {
            Label(.archivesLoginRequiredTitle, systemSymbol: .personCropCircle)
        } description: {
            Text(.archivesLoginRequiredDescription)
        } actions: {
            Button {
                store.send(.loginButtonTapped)
            } label: {
                Text(.RLocalizable.login)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color(light: .white, dark: .black))
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(.accentColor)
            #if os(visionOS)
            .interactiveHover(.highlight, in: .capsule)
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #else
        NotLoginView {
            store.send(.loginButtonTapped)
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        #endif
    }

    private func loadedArchiveBody(galleryURL: URL, archiveURL: URL) -> some View {
        #if os(macOS) || os(visionOS)
        macArchiveBody(galleryURL: galleryURL, archiveURL: archiveURL)
        #else
        iosArchiveBody(galleryURL: galleryURL, archiveURL: archiveURL)
        #endif
    }

    #if os(macOS) || os(visionOS)
    private func macArchiveBody(galleryURL: URL, archiveURL: URL) -> some View {
        Group {
            if !store.hathArchives.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        macBalanceStrip
                        macResolutionSection
                    }
                    .padding(16)
                }
                .scrollIndicators(.hidden)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .platformScrollEdgeEffect(.soft, for: .top)
            } else if let error = store.loadingState.failed {
                ErrorView(error: error) {
                    store.send(.fetchArchive(gid: gid, galleryURL: galleryURL, archiveURL: archiveURL))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if store.loadingState == .loading {
                ArchivesSkeletonView()
            } else {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !store.hathArchives.isEmpty {
                macDownloadFooter(archiveURL: archiveURL)
            }
        }
        .toast(
            $store.scope(\.$toast, action: \.toast),
            bottomInset: store.hathArchives.isEmpty ? 0 : pinnedFooterHeight
        )
        .navigationTitle(.archives)
    }

    @ContentBuilder private var macBalanceStrip: some View {
        let balances = Self.resolvedBalances(for: store.user)

        AdaptiveStack(hSpacing: 8, vSpacing: 8) {
            macBalancePill(
                symbol: Self.galleryPointsBalanceSymbol,
                value: balances?.galleryPoints,
                accessibilityLabel: balances.map({ .accessibilityGalleryPointsBalance(balance: $0.galleryPoints) })
            )
            macBalancePill(
                symbol: Self.creditsBalanceSymbol,
                value: balances?.credits,
                accessibilityLabel: balances.map({ .accessibilityCreditsBalance(balance: $0.credits) })
            )
        }
        .accessibilityHidden(balances == nil)
    }

    private func macBalancePill(
        symbol: SFSymbol,
        value: Int?,
        accessibilityLabel: LocalizedStringResource?
    ) -> some View {
        let pill = HStack(spacing: 6) {
            Image(systemSymbol: symbol)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            if let value {
                Text(value, format: .number)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText(value: Double(value)))
                    .animation(.default, value: value)
                    .lineLimit(1)
            } else {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color(system: .tertiaryFill))
                    .frame(width: 52, height: 14)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 32)
        .padding(.horizontal, 12)
        .background(cardSurfaceStyle, in: .rect(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .ignore)

        return Group {
            if let accessibilityLabel {
                pill.accessibilityLabel(accessibilityLabel)
            } else {
                pill
            }
        }
    }

    private var macResolutionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(.archivesResolutionSectionHeader)
                .textCase(.uppercase)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)

            MacArchiveRadioGroup(
                archives: store.hathArchives,
                selection: $store.selectedArchive,
                surfaceStyle: cardSurfaceStyle
            )

            Text(.archivesResolutionHelper)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
                .padding(.horizontal, 4)
        }
    }

    private func macDownloadFooter(archiveURL: URL) -> some View {
        VStack(spacing: 0) {
            Divider()
            MacDownloadFooterButton(
                isDisabled: store.selectedArchive == nil,
                usesOpaqueSurface: usesOpaqueSurface
            ) {
                store.send(.fetchDownloadResponse(archiveURL))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(
            GalleryInspectorView.chromeSurfaceStyle(
                reduceTransparency: reduceTransparency,
                colorSchemeContrast: colorSchemeContrast
            )
        )
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { pinnedFooterHeight = $0 }
    }

    private var usesOpaqueSurface: Bool {
        GalleryInspectorView.usesOpaqueSurface(
            reduceTransparency: reduceTransparency,
            colorSchemeContrast: colorSchemeContrast
        )
    }

    private var cardSurfaceStyle: AnyShapeStyle {
        #if os(visionOS)
        if usesOpaqueSurface {
            return AnyShapeStyle(GalleryInspectorView.inspectorSurfaceBackground)
        }
        return AnyShapeStyle(.regularMaterial)
        #else
        return AnyShapeStyle(Self.macCardFill)
        #endif
    }

    private static var macCardFill: Color {
        Color(light: .black.opacity(0.032), dark: .white.opacity(0.045))
    }
    #endif

    static var galleryPointsBalanceSymbol: SFSymbol {
        .gCircle
    }

    static var creditsBalanceSymbol: SFSymbol {
        .cCircle
    }

    static func resolvedBalances(for user: User) -> (galleryPoints: Int, credits: Int)? {
        guard let galleryPoints = user.galleryPoints.flatMap(Int.init),
              let credits = user.credits.flatMap(Int.init)
        else { return nil }
        return (galleryPoints: galleryPoints, credits: credits)
    }

    static func showsSkeleton(
        hathArchivesIsEmpty: Bool,
        loadingState: LoadingState,
        hasArchiveURL: Bool,
        isDetailLoading: Bool
    ) -> Bool {
        hathArchivesIsEmpty && (loadingState == .loading || (!hasArchiveURL && isDetailLoading))
    }

    private func iosArchiveBody(galleryURL: URL, archiveURL: URL) -> some View {
        SkeletonSwapView(
            isShowingSkeleton: Self.showsSkeleton(
                hathArchivesIsEmpty: store.hathArchives.isEmpty,
                loadingState: store.loadingState,
                hasArchiveURL: true,
                isDetailLoading: isDetailLoading
            )
        ) {
            ArchivesSkeletonView()
        } content: {
            sheetContent(archiveURL: archiveURL)
                .padding(.horizontal)
                .revealed(!store.hathArchives.isEmpty)
        }
        .overlay {
            let error = store.loadingState.failed
            ErrorView(error: error ?? .unknown) {
                store.send(.fetchArchive(gid: gid, galleryURL: galleryURL, archiveURL: archiveURL))
            }
            .animation(.default) {
                $0.visible(error != nil && store.hathArchives.isEmpty)
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .toast(
            $store.scope(\.$toast, action: \.toast),
            bottomInset: dynamicTypeSize.isAccessibilitySize ? 0 : pinnedFooterHeight
        )
        .navigationTitle(.archives)
    }

    /// The sheet has two arrangements, and the choice between them is an explicit size read rather
    /// than a `ViewThatFits(in: .vertical)`.
    ///
    /// A vertical fitting test would answer the wrong question here. It compares the *ideal* height
    /// of the pinned arrangement — the grid's full content height, since that is what a `ScrollView`
    /// reports — against the height on offer, and the pinned arrangement is designed to be taller
    /// than that: its grid scrolls, which is the whole point of the inner `ScrollView`. The test
    /// therefore flips to the fallback the moment the archives outgrow the sheet, which already
    /// happens at the default size in landscape, where the pinned layout is exactly the intended
    /// rendering. Default-size parity outranks the elegance of a measurement, so the gate is the
    /// size itself.
    ///
    /// The threshold is the accessibility boundary, the same one the grid and the cards already
    /// read: that is where a card stops sharing its row and grows to the height its own text needs,
    /// so it is also where the funds row and the download banner stop leaving the grid a usable
    /// share of the sheet.
    @ContentBuilder private func sheetContent(archiveURL: URL) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            scrollingColumn(archiveURL: archiveURL)
        } else {
            pinnedColumn(archiveURL: archiveURL)
        }
    }

    /// The designed arrangement: the grid scrolls inside the height left over, and the funds row
    /// and the download banner stay pinned below it, always on screen. Used verbatim at every size
    /// below the accessibility threshold.
    private func pinnedColumn(archiveURL: URL) -> some View {
        ScrollView {
            archiveGrid
        }
        .scrollIndicators(.hidden)
        .frame(maxHeight: .infinity, alignment: .top)
        .platformScrollEdgeEffect(.soft, for: .top)
        .safeAreaBar(edge: .bottom, spacing: 8) {
            VStack {
                funds
                downloadButton(archiveURL: archiveURL)
            }
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { pinnedFooterHeight = $0 }
        }
        .platformScrollEdgeEffect(.soft, for: .bottom)
    }

    /// Above the threshold the pinned footer is given up: it grows with the text until it owns the
    /// sheet, leaving the archives — the thing the sheet exists to choose between — as a sliver or
    /// nothing at all. Everything scrolls together instead, in reading order, so the grid keeps a
    /// full sheet to itself and the funds and the banner are one flick away.
    ///
    /// The scroll indicator is hidden, as it is on the grid's own scroll view and on every other
    /// scrolling surface of the app; the banner below the fold is one flick away, like everywhere
    /// else, and a lone visible indicator would read as a different kind of screen.
    ///
    /// 20 points between the three blocks: each already carries its own padding (16 around the
    /// funds row, 30 below the banner), so 20 lands a 36-point gap on either side of the funds row.
    /// That is enough, at these text sizes, to keep the balances from reading as one more card at
    /// the end of the grid and the banner from reading as the tail of the balances. The sheet's
    /// horizontal padding stays outside both arrangements, so nothing hugs the sheet's edge here
    /// either.
    private func scrollingColumn(archiveURL: URL) -> some View {
        ScrollView {
            VStack(spacing: 20) {
                archiveGrid
                funds
                downloadButton(archiveURL: archiveURL)
            }
        }
        .scrollIndicators(.hidden)
    }

    /// The grid of archive cards, without a scroll container of its own: the two arrangements
    /// scroll at different levels, and nesting one inside the other would leave the grid scrolling
    /// against a container that is itself scrolling.
    private var archiveGrid: some View {
        HathArchivesView(archives: store.hathArchives, selection: $store.selectedArchive)
    }

    @ContentBuilder private var funds: some View {
        let placeholderValue = 100000
        let credits = store.user.credits.flatMap(Int.init)
        let galleryPoints = store.user.galleryPoints.flatMap(Int.init)

        ArchiveFundsView(credits: credits ?? placeholderValue, galleryPoints: galleryPoints ?? placeholderValue)
            .animation(.default) {
                $0.redacted(reason: credits != nil && galleryPoints != nil ? .init() : .placeholder)
            }
            .accessibilityHidden(credits == nil || galleryPoints == nil)
    }

    private func downloadButton(archiveURL: URL) -> some View {
        DownloadButton(isDisabled: store.selectedArchive == nil) {
            store.send(.fetchDownloadResponse(archiveURL))
        }
    }
}

#if os(macOS) || os(visionOS)
// MARK: MacArchiveRadioGroup
private struct MacArchiveRadioGroup: View {
    @Dependency(\.hapticsClient) private var hapticsClient

    private let archives: [GalleryArchive.HathArchive]
    @Binding private var selection: GalleryArchive.HathArchive?
    private let surfaceStyle: AnyShapeStyle

    init(
        archives: [GalleryArchive.HathArchive],
        selection: Binding<GalleryArchive.HathArchive?>,
        surfaceStyle: AnyShapeStyle
    ) {
        self.archives = archives
        _selection = selection
        self.surfaceStyle = surfaceStyle
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(archives.enumerated()), id: \.element.id) { index, archive in
                if index > 0 {
                    Divider()
                }
                MacArchiveRadioRow(
                    archive: archive,
                    isSelected: selection == archive
                ) {
                    if archive.isValid {
                        selection = archive
                        hapticsClient.generateFeedback(.soft)
                    }
                }
            }
        }
        .background(surfaceStyle)
        .clipShape(.rect(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}

private struct MacArchiveRadioRow: View {
    @Environment(\.locale) private var locale

    private let archive: GalleryArchive.HathArchive
    private let isSelected: Bool
    private let action: () -> Void

    init(archive: GalleryArchive.HathArchive, isSelected: Bool, action: @escaping () -> Void) {
        self.archive = archive
        self.isSelected = isSelected
        self.action = action
    }

    private var siteFileSize: SiteFileSize? {
        SiteFileSize(siteText: archive.fileSize)
    }

    private var fileSizeText: String {
        siteFileSize?.formatted(locale: locale) ?? archive.fileSize
    }

    private var fileSizeSpoken: String {
        siteFileSize?.spoken(locale: locale) ?? fileSizeText
    }

    private var isFree: Bool {
        archive.isFree
    }

    private var pillBackground: Color {
        isFree ? Color.accentColor.opacity(0.15) : Color(system: .tertiaryFill)
    }

    private var pillForeground: Color {
        if !archive.isValid {
            return .secondary
        }
        if isFree {
            return .accentColor
        }
        return isSelected ? .primary : .secondary
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                radioIndicator

                VStack(alignment: .leading, spacing: 2) {
                    Text(archive.resolution.value)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(archive.isValid ? .primary : .secondary)

                    Text(fileSizeText)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(fileSizeSpoken)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(archive.price)
                    .font(.subheadline.weight(isFree || isSelected ? .semibold : .medium))
                    .foregroundStyle(pillForeground)
                    .padding(.vertical, 2)
                    .padding(.horizontal, 8)
                    .background(pillBackground, in: .capsule)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(isSelected ? Color.accentColor.opacity(0.15) : .clear)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: .rect(cornerRadius: 0))
        .disabled(!archive.isValid)
        .opacity(archive.isValid ? 1 : 0.55)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder private var radioIndicator: some View {
        if isSelected {
            ZStack {
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 16, height: 16)
                Circle()
                    .fill(Color(light: .white, dark: .black))
                    .frame(width: 6, height: 6)
            }
        } else {
            Circle()
                .strokeBorder(Color(system: .separator), lineWidth: 1.5)
                .frame(width: 16, height: 16)
        }
    }
}

private struct MacDownloadFooterButton: View {
    let isDisabled: Bool
    let usesOpaqueSurface: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemSymbol: .arrowDownCircle)
                    .accessibilityHidden(true)
                Text(.downloadToHathClient)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.body.weight(.semibold))
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
        .buttonStyle(MacArchiveDownloadButtonStyle(usesOpaqueSurface: usesOpaqueSurface))
        .disabled(isDisabled)
    }
}

/// Prominent capsule style matching `Archives-Mac` and `Archives-Vision` in both enabled and disabled
/// states without `.borderedProminent` turning disabled tinted controls into muted sage-green.
private struct MacArchiveDownloadButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    let usesOpaqueSurface: Bool

    private static let onAccentLabel = Color(light: .white, dark: .black)
    #if os(visionOS)
    private static let disabledLabel = Color.secondary
    #else
    private static let disabledFill = Color(
        light: Color(red: 0xDF / 255, green: 0xDF / 255, blue: 0xE1 / 255),
        dark: Color(red: 0x48 / 255, green: 0x48 / 255, blue: 0x48 / 255)
    )
    private static let disabledLabel = Color(
        light: Color(red: 0x6C / 255, green: 0x6C / 255, blue: 0x6F / 255),
        dark: Color(red: 0x9F / 255, green: 0x9F / 255, blue: 0x9F / 255)
    )
    #endif

    private func fillStyle(isPressed: Bool) -> AnyShapeStyle {
        if !isEnabled {
            #if os(visionOS)
            if usesOpaqueSurface {
                return AnyShapeStyle(GalleryInspectorView.inspectorSurfaceBackground)
            }
            return AnyShapeStyle(.regularMaterial)
            #else
            return AnyShapeStyle(Self.disabledFill)
            #endif
        }
        if isPressed {
            return AnyShapeStyle(Color.accentColor.opacity(0.82))
        }
        return AnyShapeStyle(Color.accentColor)
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? Self.onAccentLabel : Self.disabledLabel)
            .background(fillStyle(isPressed: configuration.isPressed), in: .capsule)
            #if os(visionOS)
            .overlay {
                if !isEnabled {
                    Capsule()
                        .strokeBorder(Color(system: .separator), lineWidth: 1)
                        .allowsHitTesting(false)
                }
            }
            #endif
            .contentShape(.capsule)
            .interactiveHover(.highlight, in: .capsule)
            .animation(.easeInOut(duration: 0.15), value: isEnabled)
    }
}
#endif

// MARK: HathArchivesView
private struct HathArchivesView: View {
    @Dependency(\.hapticsClient) private var hapticsClient
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private let archives: [GalleryArchive.HathArchive]
    @Binding private var selection: GalleryArchive.HathArchive?

    init(archives: [GalleryArchive.HathArchive], selection: Binding<GalleryArchive.HathArchive?>) {
        self.archives = archives
        _selection = selection
    }

    private var itemWidth: CGFloat {
        GalleryLayout.archiveWidth(regular: horizontalSizeClass == .regular)
    }

    /// A 150-point column cannot hold a resolution name, a file size and a price at an
    /// accessibility size, and this grid is the sheet's primary control: the two values the user
    /// is choosing between are exactly the two the narrow card drops. One column per row hands
    /// every card the sheet's whole width, which is the only width there is.
    private var gridItems: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.adaptive(minimum: itemWidth, maximum: itemWidth))]
    }

    /// The grid alone. Its caller owns the scrolling, because which container scrolls depends on
    /// the arrangement the sheet is in.
    var body: some View {
        LazyVGrid(columns: gridItems, spacing: 10) {
            ForEach(archives) { archive in
                Button {
                    if archive.isValid {
                        selection = archive
                        hapticsClient.generateFeedback(.soft)
                    }
                } label: {
                    HathArchiveGrid(
                        isSelected: selection == archive,
                        archive: archive,
                        width: itemWidth
                    )
                    .tint(.primary).multilineTextAlignment(.center)
                }
                .interactiveHover(.lift, in: .rect(cornerRadius: 10))
            }
        }
        .padding(.top, 40)
    }
}

// MARK: ArchiveFundsView
private struct ArchiveFundsView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let credits: Int
    private let galleryPoints: Int

    init(credits: Int, galleryPoints: Int) {
        self.credits = credits
        self.galleryPoints = galleryPoints
    }

    /// The two balances are a stat pair: they share a line for as long as both fit it whole, and
    /// take a line each once they do not. The pair is deliberately *not* space-between — the row
    /// is centred as a block today and stays so — and both balances are numbers, whose ideal
    /// widths are honest, so `ViewThatFits` can arbitrate this level.
    ///
    /// The coin glyphs are decorative to assistive technology: they would be announced by their
    /// symbol names beside each number, so they are hidden and the balances are read as text.
    var body: some View {
        AdaptiveStack(hSpacing: 20) {
            Label {
                Text(galleryPoints, format: .number)
                    .contentTransition(.numericText(value: Double(galleryPoints)))
                    .animation(.default, value: galleryPoints)
            } icon: {
                Image(systemSymbol: ArchivesView.galleryPointsBalanceSymbol)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(.accessibilityGalleryPointsBalance(balance: galleryPoints))
            Label {
                Text(credits, format: .number)
                    .contentTransition(.numericText(value: Double(credits)))
                    .animation(.default, value: credits)
            } icon: {
                Image(systemSymbol: ArchivesView.creditsBalanceSymbol)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(.accessibilityCreditsBalance(balance: credits))
        }
        .font(.headline.monospacedDigit()).lineLimit(balanceLineLimit).padding()
    }

    /// A balance can run to nine digits, so at the largest sizes a line of its own is still not
    /// enough for it: above the default size the cap comes off so the number wraps rather than
    /// ending in an ellipsis two digits in. Wherever one line suffices this changes nothing, the
    /// designed rendering at and below the default size included.
    private var balanceLineLimit: Int? {
        dynamicTypeSize <= .large ? 1 : nil
    }
}

// MARK: HathArchiveGrid
private struct HathArchiveGrid: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale

    private let isSelected: Bool
    private let archive: GalleryArchive.HathArchive
    private let width: CGFloat

    private var disabledColor: Color {
        .gray.opacity(0.5)
    }
    private var fileSizeColor: Color {
        !archive.isValid ? disabledColor : .gray
    }
    private var borderColor: Color {
        !archive.isValid ? disabledColor : isSelected ? .accentColor : .gray
    }
    private var foregroundColor: Color? {
        !archive.isValid ? disabledColor : nil
    }
    private var height: CGFloat {
        width / 1.5
    }

    /// The size the site gave as text, such as "26.2 MiB", is shown with its number in the reader's number format,
    /// like the gallery's own size. Text that is not a site size, such as "N/A", is shown as given.
    private var siteFileSize: SiteFileSize? {
        SiteFileSize(siteText: archive.fileSize)
    }

    private var fileSizeText: String {
        siteFileSize?.formatted(locale: locale) ?? archive.fileSize
    }

    /// VoiceOver reads the formatted count and the unit's word, as it does for every other size, not the letters of
    /// the abbreviation.
    private var fileSizeSpoken: String {
        siteFileSize?.spoken(locale: locale) ?? fileSizeText
    }

    init(isSelected: Bool, archive: GalleryArchive.HathArchive, width: CGFloat) {
        self.isSelected = isSelected
        self.archive = archive
        self.width = width
    }

    var body: some View {
        sizedCard
            .contentShape(.rect)
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(borderColor, lineWidth: 1)
            }
            .platformGlassEffect(.clear, in: .rect(cornerRadius: 10))
    }

    /// A card frozen at 150 × 100 does not clip the three lines that outgrow it — it draws them
    /// outside its own border, over the neighbouring card and over the funds row below. Above the
    /// accessibility threshold the card fills its (now single) column and takes the height its
    /// contents ask for, so the border always encloses what it is drawn around. Below it the
    /// designed card is used verbatim.
    @ContentBuilder private var sizedCard: some View {
        if dynamicTypeSize.isAccessibilitySize {
            tintedCard
                .padding(10)
                .frame(maxWidth: .infinity)
        } else {
            tintedCard
                .frame(width: width, height: height)
        }
    }

    // `foregroundColor` is optional: nil means inherit the ambient tint, so
    // apply `foregroundStyle` only when a concrete color is supplied.
    @ContentBuilder private var tintedCard: some View {
        let card = VStack(spacing: 10) {
            Text(archive.resolution.value)
                .font(.title3.bold())

            VStack {
                Text(fileSizeText)
                    .accessibilityLabel(fileSizeSpoken)
                    .fontWeight(.medium)
                    .font(.caption)

                Text(archive.price)
                    .foregroundStyle(fileSizeColor)
                    .font(.caption2)
            }
            .lineLimit(statLineLimit)
        }
        if let foregroundColor {
            card.foregroundStyle(foregroundColor)
        } else {
            card
        }
    }

    /// The size and the price are the two values the user is choosing between, so above the
    /// default size they lose their cap: a value that outgrows its line wraps instead of being
    /// abbreviated into another archive's twin. Each already owns a full-width line of the card,
    /// so a single line is what they keep wherever one is enough — the designed rendering at and
    /// below the default size included.
    private var statLineLimit: Int? {
        dynamicTypeSize <= .large ? 1 : nil
    }
}

// MARK: DownloadButton
/// A real `Button`, so VoiceOver announces the banner as one with its visible title and Voice
/// Control lists it by that title; the tap-and-long-press pair it replaced had neither a role nor
/// a name. `.disabled` carries the no-selection state as the button's own state.
private struct DownloadButton: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    // 50pt at default (.large); scales with Dynamic Type relative to the banner's text style (.headline).
    @ScaledMetric(relativeTo: .headline) private var bannerHeight: CGFloat = 50

    private var isDisabled: Bool
    private var action: () -> Void

    init(isDisabled: Bool, action: @escaping () -> Void) {
        self.isDisabled = isDisabled
        self.action = action
    }

    private var paddingInsets: EdgeInsets {
        if horizontalSizeClass == .regular {
            return .init(top: 0, leading: 0, bottom: 30, trailing: 0)
        }
        return .init(top: 0, leading: 10, bottom: 30, trailing: 10)
    }

    var body: some View {
        Button(action: action) {
            Text(.downloadToHathClient)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .frame(height: bannerHeight)
        }
        .buttonStyle(DownloadBannerStyle())
        .padding(paddingInsets)
        .disabled(isDisabled)
    }
}

/// The banner's designed rendering, drawn from the button's own state instead of a tracked
/// long-press: white on the accent colour, both at half opacity while pressed or disabled, with
/// the colour change animated. `.plain` would have dropped the pressed dimming, so the style is
/// what keeps the appearance identical to the gesture-driven original.
private struct DownloadBannerStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let isDimmed = !isEnabled || configuration.isPressed
        configuration.label
            .foregroundStyle(isDimmed ? .white.opacity(0.5) : .white)
            .animation(.default) {
                $0.background(isDimmed ? Color.accentColor.opacity(0.5) : Color.accentColor)
            }
            .clipShape(.rect(cornerRadius: 30))
            .platformGlassEffect(.regular.interactive())
            .interactiveHover(.highlight, in: .capsule)
    }
}

@MainActor private func previewArchivesView() -> some View {
    ArchivesView(
        store: .init(
            initialState: .init(hathArchives: .preview),
            reducer: ArchivesReducer.init
        ),
        gid: .init(),
        galleryURL: .mock,
        archiveURL: .mock
    )
}

#Preview("Initial") {
    previewArchivesView()
}

// The 380-point frames stand in for the sheet's height on an iPhone held in landscape, which is
// where the pinned footer used to take the whole sheet and leave the archives a sliver.
#Preview("Accessibility 3, landscape height") {
    previewArchivesView()
        .frame(height: 380)
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Accessibility 5, landscape height") {
    previewArchivesView()
        .frame(height: 380)
        .environment(\.dynamicTypeSize, .accessibility5)
}

#Preview("Accessibility 3, portrait height") {
    previewArchivesView()
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("Accessibility 5, portrait height") {
    previewArchivesView()
        .environment(\.dynamicTypeSize, .accessibility5)
}

private extension [GalleryArchive.HathArchive] {
    static let preview: Self = [
        .init(resolution: .x780, fileSize: "12 MB", gpPrice: "20"),
        .init(resolution: .x980, fileSize: "18 MB", gpPrice: "30"),
        .init(resolution: .x1280, fileSize: "24 MB", gpPrice: "40"),
        .init(resolution: .x1600, fileSize: "32 MB", gpPrice: "50"),
        .init(resolution: .x2400, fileSize: "48 MB", gpPrice: "Free"),
        .init(resolution: .original, fileSize: "N/A", gpPrice: "N/A")
    ]
}
