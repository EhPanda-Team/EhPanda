import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import PhotosUI
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct ImageSearchView: View {
    private struct TransitionKey: Equatable {
        let error: ImageSearchBannerError?
        let hasPreview: Bool
        let isLoadingPickerItem: Bool
        let isUploading: Bool
    }

    private static let errorBannerID = "imageSearchErrorBanner"
    #if os(macOS)
    private static let previewMaxWidth: CGFloat = 120
    private static let previewMaxHeight: CGFloat = 150
    #else
    private static let previewMaxWidth: CGFloat = 140
    private static let previewMaxHeight: CGFloat = 180
    #endif

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Bindable private var store: StoreOf<ImageSearchReducer>
    @State private var pickerItem: PhotosPickerItem?
    @State private var pickerLoadTask: Task<Void, Never>?
    @AccessibilityFocusState private var isErrorBannerFocused: Bool

    public init(store: StoreOf<ImageSearchReducer>) {
        self.store = store
    }

    private var transitionKey: TransitionKey {
        TransitionKey(
            error: store.error,
            hasPreview: store.previewData != nil,
            isLoadingPickerItem: store.isLoadingPickerItem,
            isUploading: store.isUploading
        )
    }

    public var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    errorSection
                    photoSection
                    optionsSection
                }
                .formStyle(.grouped)
                .platformScrollEdgeEffect(.soft, for: [.top, .bottom])
                .animation(reduceMotion ? nil : .default, value: transitionKey)
                .onChange(of: store.errorFocusTrigger) { _, _ in
                    guard store.error != nil else { return }
                    proxy.scrollTo(Self.errorBannerID, anchor: .top)
                    isErrorBannerFocused = true
                }
            }
            .navigationTitle(Text(.imageSearch))
            .toolbarTitleDisplayMode(.inline)
            #if !os(macOS)
            .toolbar {
                closeToolbar
            }
            #endif
            .safeAreaBar(edge: .bottom) {
                bottomBar
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
            }
        }
        #if os(macOS)
        .frame(minWidth: 440, idealWidth: 440, minHeight: 460, idealHeight: 540)
        #else
        .presentationDetents([.large])
        .presentationDragIndicator(.hidden)
        #endif
        .interactiveDismissDisabled(store.isUploading)
        .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchSheet)
        .onChange(of: pickerItem) { _, newItem in
            loadPickedItem(newItem)
        }
    }

    private func loadPickedItem(_ item: PhotosPickerItem?) {
        pickerLoadTask?.cancel()
        guard let item else { return }
        store.send(.pickerLoadStarted)
        pickerLoadTask = Task {
            do {
                let data = try await item.loadTransferable(type: Data.self)
                guard !Task.isCancelled else { return }
                store.send(.pickerLoadCompleted(data))
            } catch {
                guard !Task.isCancelled else { return }
                store.send(.pickerLoadFailed)
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder private var errorSection: some View {
        if let error = store.error {
            Section {
                errorBannerHeader(error)
                    .padding(.vertical, 2)
                    .id(Self.errorBannerID)
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($isErrorBannerFocused)
                    .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchErrorBanner)

                switch error {
                case .exactFileRefused:
                    errorActionButton(.imageSearchUseSimilarityScan) {
                        store.send(.enableSimilarityScanRecoveryTapped)
                    }
                    .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchEnableSimilarityButton)

                case .signedOutExHentai:
                    errorActionButton(.RLocalizable.login) {
                        store.send(.loginButtonTapped)
                    }

                case .rateLimited, .refusedFile, .networkFailed:
                    EmptyView()
                }
            }
        }
    }

    private func errorActionButton(
        _ title: LocalizedStringResource,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
        #if os(macOS)
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        #endif
        .cellRowHover()
        .disabled(store.isUploading)
    }

    @ViewBuilder private func errorBannerHeader(_ error: ImageSearchBannerError) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                errorSymbol(error)
                errorTexts(error)
            }
        } else {
            HStack(alignment: .top, spacing: 12) {
                errorSymbol(error)
                errorTexts(error)
            }
        }
    }

    private func errorSymbol(_ error: ImageSearchBannerError) -> some View {
        Image(systemSymbol: errorIconSymbol(for: error))
            .font(.title3)
            .foregroundStyle(.red)
            .accessibilityHidden(true)
    }

    private func errorTexts(_ error: ImageSearchBannerError) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let title = errorTitle(for: error) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
            }
            Text(errorDescription(for: error))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var photoSection: some View {
        Section {
            if store.isLoadingPickerItem {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 112)
            } else if let previewData = store.previewData,
                      let platformImage = PlatformImage(imageData: previewData) {
                HStack {
                    Spacer(minLength: 0)
                    Image(platformImage: platformImage)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: Self.previewMaxWidth, maxHeight: Self.previewMaxHeight)
                        .background(Color(system: .secondaryGroupedBackground))
                        .clipShape(.rect(cornerRadius: 12, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color(system: .separator), lineWidth: 0.5)
                        }
                        .accessibilityLabel(.imageSearchSelectedPhotoAccessibility)
                        .accessibilityAddTraits(.isImage)
                        .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchPreviewImage)
                    Spacer(minLength: 0)
                }

                PhotosPicker(
                    selection: $pickerItem,
                    matching: .images,
                    preferredItemEncoding: pickerEncoding
                ) {
                    Label(.imageSearchChangePhoto, systemSymbol: .photoOnRectangle)
                        .foregroundStyle(.tint)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                .cellRowHover()
                .disabled(store.isUploading)
                .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchChangePhotoButton)
            } else {
                PhotosPicker(
                    selection: $pickerItem,
                    matching: .images,
                    preferredItemEncoding: pickerEncoding
                ) {
                    VStack(spacing: 12) {
                        Image(systemSymbol: .photoBadgeMagnifyingglass)
                            .font(.title2)
                            .foregroundStyle(.tint)
                            .frame(width: 48, height: 48)
                            .background(Color(system: .tertiaryFill))
                            .clipShape(.rect(cornerRadius: 12, style: .continuous))
                            .accessibilityHidden(true)
                        Text(.imageSearchChoosePhoto)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, minHeight: 112)
                    .contentShape(.rect)
                }
                .cellRowHover()
                .disabled(store.isUploading)
                .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchChoosePhotoButton)
            }
        }
    }

    private var optionsSection: some View {
        Section {
            Toggle(.imageSearchUseSimilarityScan, isOn: $store.options.useSimilarityScan)
                .tint(.accentColor)
                #if os(macOS)
                .toggleStyle(.switch)
                .controlSize(.mini)
                #endif
                .interactiveHover(.highlight, in: SwitchTrackHoverShape())
                .disabled(store.isUploading)
                .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchSimilarityToggle)

            Toggle(.imageSearchOnlySearchCovers, isOn: $store.options.onlySearchCovers)
                .tint(.accentColor)
                #if os(macOS)
                .toggleStyle(.switch)
                .controlSize(.mini)
                #endif
                .interactiveHover(.highlight, in: SwitchTrackHoverShape())
                .disabled(store.isUploading)
                .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchCoversOnlyToggle)
        } header: {
            Text(.imageSearchOptionsHeader)
        } footer: {
            Text(.imageSearchPrivacyFooter)
        }
    }

    // MARK: - Bottom Bar & Toolbar

    @ViewBuilder private var bottomBar: some View {
        #if os(macOS)
        if store.isUploading {
            HStack(spacing: 12) {
                uploadProgressCluster
                cancelUploadButton(isFullWidth: false)
            }
        } else {
            HStack(spacing: 12) {
                Spacer(minLength: 0)
                Button(.RLocalizable.cancel) {
                    store.send(.closeButtonTapped)
                }
                .platformGlassButtonStyle()
                .interactiveHover(.highlight, in: .capsule)
                .keyboardShortcut(.cancelAction)

                startSearchButton(isFullWidth: false)
                    .keyboardShortcut(.defaultAction)
            }
        }
        #else
        if store.isUploading {
            VStack(spacing: 12) {
                uploadProgressCluster
                cancelUploadButton(isFullWidth: true)
            }
        } else {
            startSearchButton(isFullWidth: true)
                .keyboardShortcut(.return, modifiers: .command)
        }
        #endif
    }

    private var uploadProgressCluster: some View {
        let percent = Int(((store.uploadProgress ?? 0) * 100).rounded())
        return VStack(alignment: .leading, spacing: 6) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) {
                    Text(.imageSearchUploading)
                        .font(.subheadline.weight(.medium))
                    if store.uploadProgress != nil {
                        Text(verbatim: "\(percent)%")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                HStack(alignment: .firstTextBaseline) {
                    Text(.imageSearchUploading)
                        .font(.subheadline.weight(.medium))
                    Spacer(minLength: 8)
                    if store.uploadProgress != nil {
                        Text(verbatim: "\(percent)%")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if let progress = store.uploadProgress {
                ProgressView(value: progress, total: 1.0)
                    .progressViewStyle(.linear)
            } else {
                ProgressView()
                    .progressViewStyle(.linear)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(.imageSearchUploadingProgressAccessibility(percent: percent))
    }

    private func startSearchButton(isFullWidth: Bool) -> some View {
        Button {
            store.send(.searchButtonTapped)
        } label: {
            Text(.imageSearchStart)
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: isFullWidth ? .infinity : nil)
        }
        .platformGlassProminentButtonStyle()
        .interactiveHover(.highlight, in: .capsule)
        .controlSize(.large)
        .tint(.accentColor)
        .disabled(!store.canStartSearch)
        .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchStartButton)
    }

    private func cancelUploadButton(isFullWidth: Bool) -> some View {
        Button {
            store.send(.cancelUploadTapped)
        } label: {
            Text(.RLocalizable.cancel)
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: isFullWidth ? .infinity : nil)
        }
        .platformGlassButtonStyle()
        .interactiveHover(.highlight, in: .capsule)
        .controlSize(.large)
        .keyboardShortcut(.cancelAction)
        .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchCancelUploadButton)
    }

    #if !os(macOS)
    @ToolbarContentBuilder private var closeToolbar: some ToolbarContent {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            closeItem.axisBehavior(.horizontalOnly)
        } else {
            closeItem
        }
        #else
        closeItem
        #endif
    }

    private var closeItem: some ToolbarContent {
        ToolbarItem(placement: .platformTopBarLeading) {
            Button(role: .close) {
                store.send(.closeButtonTapped)
            }
            .disabled(store.isUploading)
        }
    }
    #endif

    // MARK: - Helpers

    private var pickerEncoding: PhotosPickerItem.EncodingDisambiguationPolicy {
        store.options.useSimilarityScan ? .compatible : .current
    }

    private func errorIconSymbol(for error: ImageSearchBannerError) -> SFSymbol {
        switch error {
        case .rateLimited:
            .clockBadgeExclamationmark
        case .exactFileRefused, .refusedFile:
            .photoBadgeExclamationmark
        case .networkFailed:
            .wifiExclamationmark
        case .signedOutExHentai:
            .lockCircleFill
        }
    }

    private func errorTitle(for error: ImageSearchBannerError) -> LocalizedStringResource? {
        switch error {
        case .rateLimited:
            .imageSearchRateLimitedTitle
        case .exactFileRefused, .refusedFile:
            .imageSearchRefusedFileTitle
        case .networkFailed:
            .imageSearchNetworkErrorTitle
        case .signedOutExHentai:
            nil
        }
    }

    private func errorDescription(for error: ImageSearchBannerError) -> LocalizedStringResource {
        switch error {
        case .rateLimited:
            .imageSearchRateLimitedDescription
        case .exactFileRefused:
            .imageSearchExactFileRefusedDescription
        case .refusedFile:
            .imageSearchRefusedFileDescription
        case .networkFailed:
            .imageSearchNetworkErrorDescription
        case .signedOutExHentai:
            NotLoginView.messageResource
        }
    }
}
