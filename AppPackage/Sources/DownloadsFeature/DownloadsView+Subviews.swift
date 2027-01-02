import AppComponents
import AppModels
import AppTools
import ComposableArchitecture
import GalleryListComponents
import Kingfisher
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import SwiftUI
import SystemNotification
import TagTranslationFeature

struct DownloadInspectorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Bindable private var store: StoreOf<DownloadInspectorReducer>

    init(store: StoreOf<DownloadInspectorReducer>) {
        self.store = store
    }

    var body: some View {
        #if os(macOS)
        macPopoverBody
        #else
        iosBody
        #endif
    }

    #if os(macOS)
    private var macPopoverBody: some View {
        Group {
            switch store.loadingState {
            case .loading where store.inspection == nil:
                DownloadInspectorSkeletonView()

            case .failed(let error) where store.inspection == nil:
                ErrorView(error: error, action: { store.send(.loadInspection) })
                    .padding(16)

            default:
                if let inspection = store.inspection {
                    macPopoverContent(inspection: inspection)
                }
            }
        }
        .frame(width: 340)
        .frame(maxHeight: 420)
        .toast($store.scope(\.$toast, action: \.toast))
        .onExitCommand(perform: dismiss.callAsFunction)
    }

    private func macPopoverContent(inspection: DownloadInspection) -> some View {
        let isPauseResumeDisabled = !inspection.download.canTogglePause
        let isRetryPagesDisabled = !inspection.canRetryPages
        let isVerifyImagesDisabled = !inspection.canVerifyImages || store.isVerifyingImages

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                KFImage(inspection.coverURL)
                    .placeholder {
                        Color(system: .gray5)
                    }
                    .resizable()
                    .scaledToFill()
                    .frame(width: 34, height: 48)
                    .clipShape(.rect(cornerRadius: 5, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(inspection.download.gallery.displayTitle(
                        prefersJapanese: store.setting.displayJapaneseTitle
                    ))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                    Text(.downloadStatusProgress(
                        completed: inspection.download.badge.progress.completedPageCount,
                        total: inspection.download.badge.progress.displayPageCount
                    ))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 12)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(DownloadPageStatus.inspectorSummaryOrder, id: \.self) { status in
                        let pages = inspection.pages.filter({ $0.status == status })
                        DownloadInspectorPageGroupRow(
                            status: status,
                            pages: pages,
                            isCompactMac: true
                        )
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.automatic)
            .platformScrollEdgeEffect(.soft, for: .top)

            Divider()

            let pauseResumeButton = macActionButton(
                title: inspection.download.inspectorPauseResumeTitle,
                symbol: inspection.download.inspectorPauseResumeSymbol,
                isDisabled: isPauseResumeDisabled
            ) {
                store.send(.toggleDownloadPause)
            }
            let retryButton = macActionButton(
                title: .retryShort,
                symbol: .arrowClockwise,
                isDisabled: isRetryPagesDisabled
            ) {
                store.send(.retryPages(inspection.retryablePageIndices))
            }
            let verifyButton = macVerifyButton(isDisabled: isVerifyImagesDisabled)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    pauseResumeButton
                    retryButton
                    verifyButton
                }
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        pauseResumeButton
                        retryButton
                    }
                    verifyButton
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }

    private func macVerifyButton(isDisabled: Bool) -> some View {
        Button {
            store.send(.verifyImages)
        } label: {
            HStack(spacing: 4) {
                if store.isVerifyingImages {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemSymbol: .checkmarkShield)
                }
                Text(.verifyShort)
            }
            .font(.caption.weight(.medium))
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 5)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 28)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .disabled(isDisabled)
        .interactiveHover(.highlight, in: .capsule)
        .accessibilityLabel(store.isVerifyingImages ? .verifyingImages : .verifyImages)
    }

    private func macActionButton(
        title: LocalizedStringResource,
        symbol: SFSymbol,
        isDisabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemSymbol: symbol)
                .font(.caption.weight(.medium))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 5)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 28)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .disabled(isDisabled)
        .interactiveHover(.highlight, in: .capsule)
    }
    #endif

    private var iosBody: some View {
        Group {
            switch store.loadingState {
            case .loading where store.inspection == nil:
                DownloadInspectorSkeletonView()

            case .failed(let error) where store.inspection == nil:
                ErrorView(error: error, action: { store.send(.loadInspection) })

            default:
                List {
                    if let inspection = store.inspection {
                        Section {
                            GalleryDetailCell(
                                gallery: inspection.download.gallery,
                                coverSource: .static(inspection.coverURL),
                                translateAction: {
                                    store.tagTranslator.lookup(
                                        word: $0,
                                        returnOriginal: !store.setting.translateTags
                                    )
                                },
                                downloadBadge: inspection.download.badge
                            )
                            .listRowInsets(.init(top: 10, leading: 10, bottom: 10, trailing: 10))
                            .listRowBackground(Color.clear)
                        }

                        Section {
                            ForEach(DownloadPageStatus.inspectorSummaryOrder, id: \.self) { status in
                                let pages = inspection.pages.filter({ $0.status == status })
                                DownloadInspectorPageGroupRow(
                                    status: status,
                                    pages: pages
                                )
                            }
                        }

                        let isPauseResumeDisabled = !inspection.download.canTogglePause
                        let isRetryPagesDisabled = !inspection.canRetryPages
                        let isVerifyImagesDisabled =
                            !inspection.canVerifyImages || store.isVerifyingImages
                        Section(.actions) {
                            Button {
                                store.send(.toggleDownloadPause)
                            } label: {
                                Label(
                                    inspection.download.inspectorPauseResumeTitle,
                                    systemSymbol: inspection.download.inspectorPauseResumeSymbol
                                )
                                .disabledActionForegroundStyle(isPauseResumeDisabled)
                            }
                            .cellRowHover()
                            .disabled(isPauseResumeDisabled)

                            Button {
                                store.send(.retryPages(inspection.retryablePageIndices))
                            } label: {
                                // Neutral on purpose, and it is the accessibility reading too. Under
                                // D-SSOT-08 this action sends the WHOLE page set wherever the record
                                // carries an operation-level failure, so most of what it sends never
                                // failed — "Retry Failed Pages" described neither that behavior nor
                                // the failed-only selection outside that shape.
                                Label(
                                    .retryPages,
                                    systemSymbol: .arrowClockwise
                                )
                                .disabledActionForegroundStyle(isRetryPagesDisabled)
                            }
                            .cellRowHover()
                            .disabled(isRetryPagesDisabled)

                            Button {
                                store.send(.verifyImages)
                            } label: {
                                DownloadInspectorVerificationActionLabel(
                                    isVerifying: store.isVerifyingImages,
                                    isDisabled: isVerifyImagesDisabled,
                                    reduceMotion: reduceMotion
                                )
                            }
                            .cellRowHover()
                            .disabled(isVerifyImagesDisabled)
                        }
                    }
                }
                .platformInsetGroupedListStyle()
            }
        }
        .platformScrollEdgeEffect(.soft, for: .top)
        .toast($store.scope(\.$toast, action: \.toast))
        .navigationTitle(.downloadStatus)
        .toolbarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close, action: dismiss.callAsFunction)
            }
        }
    }
}

private struct DownloadInspectorSkeletonView: View {
    var body: some View {
        SkeletonContainer {
            #if os(macOS)
            macSkeleton
            #else
            iosSkeleton
            #endif
        }
    }

    #if os(macOS)
    private var macSkeleton: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                SkeletonBlock(.rect(cornerRadius: 5, style: .continuous))
                    .frame(width: 34, height: 48)

                VStack(alignment: .leading, spacing: 3) {
                    SkeletonTextLine(.subheadline, widthFraction: 0.88)
                    SkeletonTextLine(.caption, width: 96, usesSecondaryFill: true)
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 12)

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                ForEach(0..<3, id: \.self) { index in
                    pageGroupRow(index: index, isCompactMac: true)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
    }
    #else
    private var iosSkeleton: some View {
        List {
            Section {
                HStack(spacing: 10) {
                    SkeletonCover(style: .standard)

                    VStack(alignment: .leading, spacing: 6) {
                        SkeletonTextLine(.headline, widthFraction: 0.88)
                        SkeletonTextLine(.subheadline, widthFraction: 0.56, usesSecondaryFill: true)
                    }
                }
                .listRowInsets(.init(top: 10, leading: 10, bottom: 10, trailing: 10))
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(0..<3, id: \.self) { index in
                    pageGroupRow(index: index, isCompactMac: false)
                }
            }
        }
        .platformInsetGroupedListStyle()
    }
    #endif

    private func pageGroupRow(index: Int, isCompactMac: Bool) -> some View {
        HStack(alignment: .top, spacing: isCompactMac ? 10 : 12) {
            SkeletonCircle(size: isCompactMac ? 18 : 24, usesSecondaryFill: true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    SkeletonPill(
                        width: summaryPillWidth(for: index),
                        height: isCompactMac ? 16 : 18,
                        cornerRadius: 5,
                        relativeTo: isCompactMac ? .subheadline : .body
                    )
                    Spacer(minLength: 8)
                    SkeletonCircle(size: isCompactMac ? 12 : 14, usesSecondaryFill: true)
                }

                SkeletonTextLine(
                    isCompactMac ? .caption : .callout,
                    widthFraction: pageRangeWidthFraction(for: index),
                    usesSecondaryFill: true
                )
            }
        }
        .padding(.vertical, isCompactMac ? 2 : 4)
    }

    private func summaryPillWidth(for index: Int) -> CGFloat {
        switch index {
        case 0: 112
        case 1: 96
        default: 84
        }
    }

    private func pageRangeWidthFraction(for index: Int) -> CGFloat {
        switch index {
        case 0: 0.62
        case 1: 0.48
        default: 0.36
        }
    }
}

private struct DownloadInspectorVerificationActionLabel: View {
    let isVerifying: Bool
    let isDisabled: Bool
    let reduceMotion: Bool

    private var title: LocalizedStringResource {
        isVerifying
            ? .verifyingImages
            : .verifyImages
    }

    private var progressAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
    }

    var body: some View {
        HStack {
            Label(title, systemSymbol: .checkmarkShield)
                .frame(maxWidth: .infinity, alignment: .leading)

            ProgressView()
                .controlSize(.small)
                .animation(.default) {
                    // The spinner's arrival grows from 85 % as it fades in. Under Reduce Motion the
                    // scale is dropped and the fade alone carries the transition (D-29).
                    $0.visible(isVerifying)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.85)))
                }
                .frame(width: 20, height: 20)
        }
        .disabledActionForegroundStyle(isDisabled)
    }
}

struct DownloadInspectorPageGroupRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let status: DownloadPageStatus
    let pages: [DownloadPageInspection]
    var isCompactMac = false

    private var countAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.2)
    }

    private var pageNumbersText: String {
        let indices = pages.map(\.index).sorted()
        guard !indices.isEmpty else {
            return String(localized: .noPages)
        }
        return Self.formattedPageRanges(indices)
    }

    var body: some View {
        HStack(alignment: .top, spacing: isCompactMac ? 10 : 12) {
            Image(systemSymbol: status.symbol)
                .foregroundStyle(status.tintColor)
                .font(isCompactMac ? .subheadline : .title3)
                .labelReservedIconWidth(isCompactMac ? 18 : 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(status.summaryTitle(count: pages.count))
                    .font(isCompactMac ? .subheadline.weight(.semibold) : .body.weight(.medium))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(countAnimation, value: pages.count)

                Text(pageNumbersText)
                    .font(isCompactMac ? .caption : .callout)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(pages.isEmpty ? .secondary : .primary)
                    .lineLimit(nil)
                    .textSelection(.enabled)
                    .animation(countAnimation, value: pageNumbersText)
            }
        }
        .padding(.vertical, isCompactMac ? 2 : 4)
        .accessibilityElement(children: .combine)
    }

    private static func formattedPageRanges(_ indices: [Int]) -> String {
        var ranges = [String]()
        var rangeStart: Int?
        var previous: Int?

        func appendCurrentRange() {
            guard let start = rangeStart,
                  let end = previous
            else { return }
            ranges.append(start == end ? "\(start)" : "\(start)-\(end)")
        }

        for index in indices {
            if let last = previous, index == last + 1 {
                previous = index
                continue
            }
            appendCurrentRange()
            rangeStart = index
            previous = index
        }
        appendCurrentRange()

        return ranges.joined(separator: ", ")
    }
}

private extension DownloadPageStatus {
    static let inspectorSummaryOrder: [Self] = [
        .downloaded,
        .pending,
        .failed
    ]

    func summaryTitle(count: Int) -> LocalizedStringResource {
        switch self {
        case .pending:
            return .pending(count: count)
        case .downloaded:
            return .downloaded(count: count)
        case .failed:
            return .failed(count: count)
        }
    }

    var symbol: SFSymbol {
        switch self {
        case .pending: .clock
        case .downloaded: .checkmarkCircle
        case .failed: .exclamationmarkCircle
        }
    }

    var tintColor: Color {
        switch self {
        case .pending: .primary
        case .downloaded: .accentColor
        case .failed: .red
        }
    }
}

private extension DownloadedGallery {
    var inspectorPauseResumeTitle: LocalizedStringResource {
        displayStatus == .inactive
            ? .resume
            : .pause
    }

    var inspectorPauseResumeSymbol: SFSymbol {
        displayStatus == .inactive ? .playFill : .pauseFill
    }
}

private extension View {
    @ContentBuilder
    func disabledActionForegroundStyle(_ isDisabled: Bool) -> some View {
        if isDisabled {
            foregroundStyle(.secondary)
        } else {
            self
        }
    }
}

// MARK: DownloadInspectorView Previews
private func previewInspection(
    displayStatus: DownloadDisplayStatus,
    downloaded: [Int] = [],
    pending: [Int] = [],
    failed: [Int] = []
) -> DownloadInspection {
    let groups: [(status: DownloadPageStatus, pages: [Int])] = [
        (.downloaded, downloaded), (.pending, pending), (.failed, failed)
    ]
    // A page counts as complete in the manifest only when its relative path is non-empty, so the
    // header cell's badge stays consistent with the page groups listed underneath it.
    let manifestPages = groups.reduce(into: [Int: String]()) { result, group in
        for page in group.pages {
            result[page] = group.status == .downloaded ? "\(page).jpg" : ""
        }
    }
    return .init(
        download: .init(
            manifest: .init(
                gid: "1", host: .ehentai, token: "", title: "Sample Download", jpnTitle: nil,
                category: .doujinshi, language: .english, remoteCoverURL: nil,
                uploader: "Anonymous", tags: [], postedDate: .now, rating: 4.5,
                pages: manifestPages
            ),
            folderURL: .mock, folderName: "[1] Sample Download",
            localCoverURL: nil, localPageURLs: [:], modificationDate: .now,
            displayStatus: displayStatus
        ),
        pages: groups
            .flatMap { group in
                group.pages.map({ DownloadPageInspection(index: $0, status: group.status) })
            }
            .sorted(by: { $0.index < $1.index })
    )
}

// The empty `gid` is load-bearing: `onPresented` bails out on it, so the hand-built inspection below
// survives instead of being replaced by a client fetch. Previews never send it anyway — the store is
// built here rather than presented by `DownloadsReducer` — but the guard keeps that independent.
@MainActor private func previewInspectorStore(
    inspection: DownloadInspection?,
    loadingState: LoadingState = .idle,
    isVerifyingImages: Bool = false
) -> StoreOf<DownloadInspectorReducer> {
    .init(
        initialState: {
            var state = DownloadInspectorReducer.State()
            state.inspection = inspection
            state.loadingState = loadingState
            state.isVerifyingImages = isVerifyingImages
            return state
        }(),
        reducer: DownloadInspectorReducer.init
    )
}

#Preview("Downloading") {
    NavigationStack {
        DownloadInspectorView(
            store: previewInspectorStore(
                inspection: previewInspection(
                    displayStatus: .active,
                    downloaded: Array(1...12),
                    pending: Array(13...20) + [22],
                    failed: [21, 23, 24]
                )
            )
        )
    }
}

#Preview("Completed") {
    NavigationStack {
        DownloadInspectorView(
            store: previewInspectorStore(
                inspection: previewInspection(displayStatus: .completed, downloaded: Array(1...24))
            )
        )
    }
}

#Preview("Verifying") {
    NavigationStack {
        DownloadInspectorView(
            store: previewInspectorStore(
                inspection: previewInspection(displayStatus: .completed, downloaded: Array(1...24)),
                isVerifyingImages: true
            )
        )
    }
}

#Preview("Loading") {
    NavigationStack {
        DownloadInspectorView(
            store: previewInspectorStore(inspection: nil, loadingState: .loading)
        )
    }
}

#Preview("Load failed") {
    NavigationStack {
        DownloadInspectorView(
            store: previewInspectorStore(inspection: nil, loadingState: .failed(.notFound))
        )
    }
}

struct DownloadListRow: View {
    @SharedReader(.tagTranslator) private var tagTranslator: TagTranslator
    @SharedReader(.setting) private var setting: Setting
    let download: DownloadedGallery
    let rowFocus: AccessibilityFocusState<String?>.Binding
    var selectionMark: GallerySelectionMark?
    /// `nil` while selecting, when no tap reads.
    let readAction: (() -> Void)?
    /// The `Select` of the row's VoiceOver actions, `nil` while selecting and where there is no select mode.
    var selectAction: (() -> Void)?
    var readerHeroID: ReaderHeroID?
    let openAction: () -> Void

    var body: some View {
        Button(action: openAction) {
            GalleryDetailCell(
                gallery: download.gallery,
                coverSource: .static(download.coverURL),
                translateAction: {
                    tagTranslator.lookup(word: $0, returnOriginal: !setting.translateTags)
                },
                downloadBadge: download.badge,
                selectionMark: selectionMark,
                readerHeroID: readerHeroID
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        // Match GalleryList's neutral button foreground; the cell's styles are hierarchical.
        .foregroundStyle(.primary)
        #if os(macOS)
        .buttonStyle(.plain)
        #else
        .buttonStyle(.borderless)
        #endif
        // Under the read interaction, so VoiceOver offers Select right after Read.
        .accessibilityActions {
            if let selectAction {
                Button(.RLocalizable.myTagsSelect, action: selectAction)
            }
        }
        .modifier(GalleryReadInteraction(detailAction: openAction, readAction: readAction))
        .accessibilityFocused(rowFocus, equals: download.id)
        .cellRowHover()
    }
}
