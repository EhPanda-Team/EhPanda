#if os(macOS) || os(visionOS)
import AppComponents
import AppLaunchAutomationClient
import AppModels
import AppTools
import ComposableArchitecture
import CookieClient
import ImageColors
import Kingfisher
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
import Sharing
import SwiftUI

struct MacHeroAmbientColors: Equatable {
    let primary: Color
    let secondary: Color
}

// MARK: MacGalleryAmbientWash
struct MacGalleryAmbientWash: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    let colors: MacHeroAmbientColors?
    let scrollOffset: CGFloat

    private static let washHeight: CGFloat = 320

    var body: some View {
        let lightTop = Color(red: 0xEA / 255, green: 0xE2 / 255, blue: 0xE4 / 255)
        let lightMid = Color(red: 0xF4 / 255, green: 0xEF / 255, blue: 0xEF / 255)
        let darkTop = Color(red: 0x38 / 255, green: 0x2F / 255, blue: 0x33 / 255)
        let darkMid = Color(red: 0x29 / 255, green: 0x24 / 255, blue: 0x27 / 255)

        let baseTop = colorScheme == .dark ? darkTop : lightTop
        let baseMid = colorScheme == .dark ? darkMid : lightMid
        let usesReducedEffect = colorSchemeContrast == .increased || reduceTransparency
        let accentOpacity: Double = usesReducedEffect
            ? 0.08
            : (colorScheme == .dark ? 0.26 : 0.20)
        let ambientOpacity: Double = usesReducedEffect
            ? 0.0
            : (colorScheme == .dark ? 0.09 : 0.06)
        let primaryTint = colors?.primary ?? Color(red: 0.72, green: 0.48, blue: 0.54)
        let secondaryTint = colors?.secondary ?? Color(red: 0.48, green: 0.60, blue: 0.54)
        let overscroll = max(0, -scrollOffset)
        let scrollShift = max(0, scrollOffset)

        ZStack(alignment: .top) {
            if ambientOpacity > 0 {
                LinearGradient(
                    colors: [
                        primaryTint.opacity(ambientOpacity),
                        secondaryTint.opacity(ambientOpacity * 0.85)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .white, location: 0),
                            .init(color: .white.opacity(0.65), location: 0.55),
                            .init(color: .white.opacity(0.25), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }

            ZStack {
                LinearGradient(
                    stops: [
                        .init(color: baseTop, location: 0),
                        .init(color: baseMid.opacity(0.78), location: 0.5),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                RadialGradient(
                    colors: [primaryTint.opacity(accentOpacity), .clear],
                    center: UnitPoint(x: 0.12, y: 0.16),
                    startRadius: 10,
                    endRadius: 360
                )

                RadialGradient(
                    colors: [secondaryTint.opacity(accentOpacity * 0.9), .clear],
                    center: UnitPoint(x: 0.88, y: 0.22),
                    startRadius: 10,
                    endRadius: 380
                )
            }
            .frame(height: Self.washHeight + overscroll)
            .frame(maxWidth: .infinity)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .white, location: 0),
                        .init(color: .white, location: 0.65),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .offset(y: -scrollShift)
            .opacity(scrollShift >= Self.washHeight ? 0 : 1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: colors)
    }
}

// MARK: MacGalleryHeroHeader
struct MacGalleryHeroHeader: View {
    private struct HeaderHeroVisibility: Equatable {
        let id: ReaderHeroID?
        let isMounted: Bool
    }

    #if DEBUG
    @Dependency(\.appLaunchAutomationClient) private var appLaunchAutomationClient
    #endif
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.heroMountedRegistry) private var heroMountedRegistry
    @Environment(\.readerHeroNamespace) private var readerHeroNamespace
    #if os(macOS)
    @Environment(\.controlActiveState) private var controlActiveState
    #endif
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.locale) private var locale
    @SharedReader(.didLogin) private var didLogin: Bool
    @SharedReader(.user) private var user: User
    @SharedReader(.setting) private var setting: Setting
    @SharedReader(.favoriteMarks) private var favoriteMarks: [String: FavoriteMark]

    let gallery: Gallery
    let galleryDetail: GalleryDetail
    let downloadBadge: DownloadBadge?
    let downloadNeedsRepair: Bool
    let downloadFolders: [String]
    let isPreparingDownload: Bool
    let canDownload: Bool
    let displayJapaneseTitle: Bool
    let showFullTitle: Bool
    let showFullTitleAction: () -> Void
    let downloadAction: () -> Void
    let downloadToFolderAction: (String) -> Void
    let manageFoldersAction: () -> Void
    let createDefaultFolderAction: () -> Void
    let favorAction: (Int) -> Void
    let unfavorAction: () -> Void
    let changeCategoryAction: (Int) -> Void
    let openFavoriteCategoryPickerAction: () -> Void
    let readingProgress: Int
    let isReaderOnScreen: Bool
    let navigateReadingAction: () -> Void
    let readButtonFocus: AccessibilityFocusState<Bool>.Binding
    let favoriteButtonFocus: AccessibilityFocusState<Bool>.Binding
    let navigateUploaderAction: () -> Void
    let copyTextAction: (String) -> Void
    let userRating: Int
    let showUserRating: Bool
    let showUserRatingAction: () -> Void
    let updateRatingAction: (Int) -> Void
    let confirmRatingAction: (Int) -> Void
    let findSimilarAction: () -> Void
    let onHeroTitleVisibilityChange: (Bool) -> Void
    var isDetailLoading = false
    var onExtractedColorsChange: (MacHeroAmbientColors?) -> Void = { _ in }
    var macOpenDownloadMenuRequestID = 0
    var macOpenFavoriteMenuRequestID = 0

    @ScaledMetric(relativeTo: .title2) private var displayTitleSize: CGFloat = 19
    @ScaledMetric(relativeTo: .title2) private var userRatingSymbolSize: CGFloat = 24
    @State private var showsMacDownloadFolderPopover = false
    @State private var showsMacFavoriteCategoryPopover = false
    @State private var isCoverVisible = true
    @State private var isReadPillVisible = true
    @State private var ratingViewWidth: CGFloat = 0

    private var readerHeaderHeroID: ReaderHeroID? {
        gallery.gid.isEmpty ? nil : .headerCover(gid: gallery.gid)
    }

    private static let coverSize = CGSize(width: 144, height: 204)
    private static let coverCornerRadius: CGFloat = 10

    private var title: String {
        GalleryHeroHelper.displayTitle(
            gallery: gallery,
            galleryDetail: galleryDetail,
            displayJapaneseTitle: displayJapaneseTitle
        )
    }

    private var originalTitle: String {
        GalleryHeroHelper.originalTitle(gallery: gallery, galleryDetail: galleryDetail)
    }

    private var japaneseTitle: String? {
        GalleryHeroHelper.japaneseTitle(gallery: gallery, galleryDetail: galleryDetail)
    }

    private var favoriteStatus: GalleryFavoriteStatus {
        GalleryFavoriteStatus(mark: favoriteMarks[gallery.gid], gallery: gallery, galleryDetail: galleryDetail)
    }

    private var isFavorited: Bool { favoriteStatus.isFavorited }
    private var currentFavoriteSlot: Int? { favoriteStatus.slot }

    private var currentFavoriteCategoryName: String? {
        if let slot = currentFavoriteSlot, (0...9).contains(slot) {
            return user.getFavoriteCategory(index: slot)
        }
        if let name = favoriteStatus.siteCategoryName, !name.isEmpty {
            return name
        }
        return nil
    }

    private var favoriteColor: Color {
        Defaults.FavoriteColor.color(at: currentFavoriteSlot) ?? Color.accentColor
    }

    private var isRatingEnabled: Bool {
        #if DEBUG
        if let route = appLaunchAutomationClient.current()?.captureRoute, case .detail = route {
            return true
        }
        #endif
        return didLogin
    }

    private var readPageCount: Int {
        galleryDetail.pageCount > 0 ? galleryDetail.pageCount : gallery.pageCount
    }

    private var readButtonAccessibilityValue: String {
        ReadProgress.accessibilityValue(page: readingProgress, pageCount: readPageCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 20) {
                heroCover

                VStack(alignment: .leading, spacing: 8) {
                    eyebrowRow

                    titleView

                    if let uploader = gallery.uploader, !uploader.isEmpty {
                        Button(uploader, action: navigateUploaderAction)
                            .buttonStyle(.plain)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.tint)
                            .lineLimit(1)
                            .interactiveHover(.highlight, in: HoverTextCapsule())
                    }

                    if isDetailLoading {
                        SkeletonContainer(suppressesAccessibilityContainer: true) {
                            MacStatsRailSkeletonView()
                        }
                        .padding(.top, 2)
                    } else {
                        statsRail
                            .padding(.top, 2)
                    }

                    Spacer(minLength: 4)

                    actionPillRail
                }
                .frame(minHeight: Self.coverSize.height, alignment: .topLeading)
            }

            if showUserRating {
                HStack {
                    RatingView(rating: Float(userRating) / 2)
                        .font(.system(size: userRatingSymbolSize))
                        .foregroundStyle(
                            galleryDetail.userRatingTint.map({ AnyShapeStyle($0.color) })
                                ?? AnyShapeStyle(.foreground)
                        )
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                            ratingViewWidth = width
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    updateRatingAction(
                                        GalleryReducer.ratingValue(
                                            locationX: value.location.x,
                                            width: ratingViewWidth,
                                            layoutDirection: layoutDirection
                                        )
                                    )
                                }
                                .onEnded { value in
                                    confirmRatingAction(
                                        GalleryReducer.ratingValue(
                                            locationX: value.location.x,
                                            width: ratingViewWidth,
                                            layoutDirection: layoutDirection
                                        )
                                    )
                                }
                        )
                }
                .padding(.leading, Self.coverSize.width + 20)
                .transition(reduceMotion ? .identity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 16)
    }

    // MARK: Hero Cover
    private var heroCover: some View {
        KFImage(gallery.coverURL)
            .placeholder {
                Color(system: .gray5)
                    .overlay {
                        ProgressView()
                            .accessibilityHidden(true)
                    }
            }
            .onSuccess { result in
                guard let cgImage = PlatformImage(native: result.image).cgImageValue else { return }
                Task.detached(priority: .utility) {
                    let colors = ImageColors.colors(from: cgImage, quality: .lowest)
                    await MainActor.run {
                        let ambient = colors.map {
                            MacHeroAmbientColors(primary: $0.primary, secondary: $0.secondary)
                        }
                        onExtractedColorsChange(ambient)
                    }
                }
            }
            .fade(duration: 0.25)
            .resizable()
            .scaledToFill()
            .frame(width: Self.coverSize.width, height: Self.coverSize.height)
            .background(Color(system: colorScheme == .dark ? .gray5 : .secondaryBackground))
            .clipShape(.rect(cornerRadius: Self.coverCornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Self.coverCornerRadius, style: .continuous)
                    .strokeBorder(.primary.opacity(0.12), lineWidth: 1)
            }
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.45 : 0.16),
                radius: 14,
                y: 6
            )
            .accessibilityHidden(true)
            .onGeometryChange(for: Bool.self) { geometry in
                guard let viewport = geometry.bounds(of: .scrollView(axis: .vertical)) else { return true }
                return viewport.intersects(CGRect(origin: .zero, size: geometry.size))
            } action: { isVisible in
                isCoverVisible = isVisible
            }
            .platformMatchedTransitionSource(
                id: isCoverVisible ? readerHeaderHeroID : nil,
                in: readerHeroNamespace,
                clipShape: .rect(cornerRadius: Self.coverCornerRadius, style: .continuous),
                tracksVisibility: false
            )
    }

    // MARK: Metadata Stack
    private var eyebrowRow: some View {
        HStack(alignment: .center, spacing: 8) {
            CategoryLabel(
                text: gallery.category.value,
                color: gallery.color(host: setting.galleryHost),
                textStyle: .caption,
                insets: .init(top: 3, leading: 7, bottom: 3, trailing: 7),
                cornerRadius: 4,
                fillsHeight: true
            )

            if isDetailLoading {
                SkeletonContainer(suppressesAccessibilityContainer: true) {
                    SkeletonPill(width: 84, height: 20, relativeTo: .caption, usesSecondaryFill: true)
                }
            } else {
                languagePill
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var languagePill: some View {
        let languageName = String(localized: galleryDetail.language.value)
        let abbr = galleryDetail.language.abbreviation
        let text: String = (galleryDetail.language == .invalid || galleryDetail.language == .other)
            ? languageName
            : String(localized: .galleryLanguageWithAbbr(languageName, abbr))
        return HStack(spacing: 4) {
            Image(systemSymbol: .globe)
                .font(.caption2)
                .imageScale(.small)
                .accessibilityHidden(true)
            Text(text)
                .font(.caption.weight(.medium))
                .lineLimit(1)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .frame(maxHeight: .infinity)
        .background(Color(system: .tertiaryFill), in: .capsule)
        .accessibilityElement(children: .combine)
    }

    private var titleView: some View {
        Button(action: showFullTitleAction) {
            Text(title)
                .font(.system(size: displayTitleSize, weight: .bold))
                .lineSpacing(3)
                .multilineTextAlignment(.leading)
                .foregroundStyle(.primary)
                .tint(.primary)
                .lineLimit(showFullTitle ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .buttonStyle(.plain)
        .interactiveHover(.highlight, in: HoverTextButtonShape())
        .contextMenu {
            GalleryTitleCopyMenu(
                originalTitle: originalTitle,
                japaneseTitle: japaneseTitle,
                forAccessibilityActions: false,
                copyTextAction: copyTextAction
            )
        }
        .accessibilityActions {
            GalleryTitleCopyMenu(
                originalTitle: originalTitle,
                japaneseTitle: japaneseTitle,
                forAccessibilityActions: true,
                copyTextAction: copyTextAction
            )
        }
        .onGeometryChange(for: Bool.self) { geometry in
            guard let viewport = geometry.bounds(of: .scrollView(axis: .vertical)) else { return true }
            return viewport.intersects(CGRect(origin: .zero, size: geometry.size))
        } action: { isVisible in
            onHeroTitleVisibilityChange(isVisible)
        }
    }

    private var statsRail: some View {
        let ratingText = galleryDetail.rating.formatted(
            .number.locale(locale).precision(.fractionLength(2)).grouping(.never)
        )
        let ratingsLabel = String(localized: .ratingsCount(count: galleryDetail.ratingCount))
        let fileSizeDisplay = galleryDetail.fileSize.formatted(locale: locale)
            .trimmingCharacters(in: .whitespaces)
        let fileSizeSpoken = [
            galleryDetail.fileSize.formattedCount(locale: locale),
            galleryDetail.fileSize.spokenUnit()
        ]
        .compactMap({ $0 })
        .joined(separator: " ")

        return ScrollView(.horizontal) {
            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    RatingView(rating: galleryDetail.rating)
                        .font(.caption)
                        .foregroundStyle(.orange)

                    Text(.galleryRatingWithCount(ratingText, ratingsLabel))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .accessibilityLabel(ratingsLabel)
                }
                .accessibilityElement(children: .combine)

                statsHairline

                Text(.RLocalizable.pages(count: galleryDetail.pageCount))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                statsHairline

                Text(fileSizeDisplay)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .accessibilityLabel(fileSizeSpoken)

                statsHairline

                Text(.galleryFavoritedStat(count: galleryDetail.favoritedCount))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .scrollIndicators(.hidden)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var statsHairline: some View {
        Rectangle()
            .fill(Color(system: .separator))
            .frame(width: 1, height: 12)
            .accessibilityHidden(true)
    }

    // MARK: 5-Button Action Pill Rail
    private var actionPillRail: some View {
        PlatformGlassEffectContainer(spacing: 6) {
            FlowLayout(spacing: 6, lineSpacing: 6) {
                readPill
                downloadPill
                favoritePill
                ratePill
                findSimilarPill
            }
        }
    }

    private var readPill: some View {
        Button(action: navigateReadingAction) {
            Label(.RLocalizable.read, systemSymbol: .bookFill)
                .font(.callout.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 4)
                .frame(minHeight: 24)
                .contentShape(.capsule)
        }
        .platformGlassProminentButtonStyle()
        .buttonBorderShape(.capsule)
        .interactiveHover(.highlight, in: .capsule)
        .onGeometryChange(for: Bool.self) { geometry in
            guard let viewport = geometry.bounds(of: .scrollView(axis: .vertical)) else { return true }
            return viewport.intersects(CGRect(origin: .zero, size: geometry.size))
        } action: { isVisible in
            isReadPillVisible = isVisible
        }
        .platformMatchedTransitionSource(
            id: (!isCoverVisible && isReadPillVisible) ? readerHeaderHeroID : nil,
            in: readerHeroNamespace,
            tracksVisibility: false
        )
        .onChange(
            of: HeaderHeroVisibility(
                id: readerHeaderHeroID,
                isMounted: isCoverVisible || isReadPillVisible
            ),
            initial: true
        ) { oldValue, newValue in
            if let oldID = oldValue.id, oldID != newValue.id {
                heroMountedRegistry?.setMounted(oldID, isMounted: false)
            }
            if let newID = newValue.id {
                heroMountedRegistry?.setMounted(newID, isMounted: newValue.isMounted)
            }
        }
        .accessibilityValue(readButtonAccessibilityValue)
        .accessibilityFocused(readButtonFocus)
    }

    private var downloadPill: some View {
        let isDisabled = !canDownload || isPreparingDownload
        let tint = GalleryHeroHelper.downloadButtonTint(badge: downloadBadge)
        let title = downloadPillTitle
        let symbol = downloadPillSymbol
        let labelColor: Color = if !canDownload {
            .secondary
        } else if downloadBadge == nil {
            .primary
        } else {
            tint
        }

        return Group {
            if let ring = GalleryHeroHelper.downloadRing(badge: downloadBadge) {
                Button(action: downloadAction) {
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .stroke(tint.opacity(0.22), lineWidth: 2)
                            Circle()
                                .trim(from: 0, to: ring.fraction)
                                .stroke(tint, style: .init(lineWidth: 2, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Image(systemSymbol: downloadBadge?.status == .inactive ? .playFill : .pauseFill)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(tint)
                        }
                        .frame(width: 16, height: 16)
                        .accessibilityHidden(true)

                        Text(title)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 4)
                    .frame(minHeight: 24)
                    .contentShape(.capsule)
                }
                .platformGlassButtonStyle(.regular.interactive())
                .buttonBorderShape(.capsule)
                .interactiveHover(.highlight, in: .capsule)
            } else if downloadBadge == nil {
                Button {
                    showsMacDownloadFolderPopover.toggle()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemSymbol: symbol)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(labelColor)
                            .symbolEffect(.pulse, isActive: isPreparingDownload && reduceMotion)
                        Text(title)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(canDownload ? .primary : .secondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 4)
                    .frame(minHeight: 24)
                    .contentShape(.capsule)
                }
                .platformGlassButtonStyle(.regular.interactive())
                .buttonBorderShape(.capsule)
                .interactiveHover(.highlight, in: .capsule)
            } else {
                Button(action: downloadAction) {
                    HStack(spacing: 6) {
                        Image(systemSymbol: symbol)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(labelColor)
                        Text(title)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(canDownload ? .primary : .secondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 4)
                    .frame(minHeight: 24)
                    .contentShape(.capsule)
                }
                .platformGlassButtonStyle(.regular.interactive())
                .buttonBorderShape(.capsule)
                .interactiveHover(.highlight, in: .capsule)
            }
        }
        .disabled(isDisabled)
        .accessibilityLabel(
            GalleryHeroHelper.downloadButtonAccessibilityLabel(
                canDownload: canDownload,
                isPreparingDownload: isPreparingDownload,
                badge: downloadBadge,
                needsRepair: downloadNeedsRepair
            )
        )
        .onChange(of: macOpenDownloadMenuRequestID) { _, newValue in
            guard newValue > 0 else { return }
            showsMacDownloadFolderPopover = true
        }
        .popover(
            isPresented: $showsMacDownloadFolderPopover,
            attachmentAnchor: .rect(.bounds),
            arrowEdge: .bottom
        ) {
            macDownloadFolderPopoverContent
        }
    }

    private var downloadPillTitle: LocalizedStringResource {
        switch downloadBadge?.status {
        case .queued, .active:
            return .galleryPauseShort
        case .inactive:
            return .galleryResumeShort
        case .completed:
            return .galleryDownloadedShort
        case .updateAvailable:
            return .galleryUpdateShort
        case .error:
            return downloadNeedsRepair ? .galleryRepairShort : .galleryRetryShort
        case nil:
            return .galleryDownloadShort
        }
    }

    private var downloadPillSymbol: SFSymbol {
        GalleryHeroHelper.downloadIconSymbol(badge: downloadBadge, needsRepair: downloadNeedsRepair)
    }

    private var favoritePill: some View {
        Group {
            if isFavorited {
                Button(action: unfavorAction) {
                    favoritePillLabel(symbol: .heartFill, tint: didLogin ? favoriteColor : .secondary)
                }
                .contextMenu {
                    favoriteCategoryMenuItems
                }
                .accessibilityLabel(.RLocalizable.removeFromFavorites)
                .modifier(OptionalAccessibilityValueModifier(value: currentFavoriteCategoryName))
                .accessibilityAddTraits(.isSelected)
                .accessibilityFocused(favoriteButtonFocus)
                .accessibilityActions {
                    if didLogin {
                        Button(.accessibilityChangeFavoriteCategory, action: openFavoriteCategoryPickerAction)
                    }
                }
            } else {
                Button {
                    showsMacFavoriteCategoryPopover.toggle()
                } label: {
                    favoritePillLabel(symbol: .heart, tint: didLogin ? .primary : .secondary)
                }
                .accessibilityLabel(.RLocalizable.addToFavorites)
            }
        }
        .platformGlassButtonStyle(.regular.interactive())
        .buttonBorderShape(.capsule)
        .interactiveHover(.highlight, in: .capsule)
        .disabled(!didLogin)
        .onChange(of: macOpenFavoriteMenuRequestID) { _, newValue in
            guard newValue > 0 else { return }
            showsMacFavoriteCategoryPopover = true
        }
        .popover(
            isPresented: $showsMacFavoriteCategoryPopover,
            attachmentAnchor: .rect(.bounds),
            arrowEdge: .bottom
        ) {
            macFavoriteCategoryPopoverContent
        }
    }

    private func favoritePillLabel(symbol: SFSymbol, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemSymbol: symbol)
                .font(.callout.weight(.medium))
                .foregroundStyle(tint)
            Text(.galleryFavoriteShort)
                .font(.callout.weight(.medium))
                .foregroundStyle(didLogin ? .primary : .secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 4)
        .frame(minHeight: 24)
        .contentShape(.capsule)
    }

    private var favoriteCategoryMenuItems: some View {
        GalleryFavoritesCategoryMenuItems(
            user: user,
            behavior: .changeAllowingRemoval(currentFavoriteSlot)
        ) { slot in
            if slot == currentFavoriteSlot {
                unfavorAction()
            } else {
                changeCategoryAction(slot)
            }
        }
    }

    private var ratePill: some View {
        let title: LocalizedStringResource = galleryDetail.userRating > 0
            ? .editRating
            : .galleryRateShort
        let rateEnabled = isRatingEnabled && !isDetailLoading
        return Button(action: showUserRatingAction) {
            HStack(spacing: 6) {
                Image(systemSymbol: galleryDetail.userRating > 0 ? .starFill : .star)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(rateEnabled ? .primary : .secondary)
                Text(title)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(rateEnabled ? .primary : .secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 4)
            .frame(minHeight: 24)
            .contentShape(.capsule)
        }
        .platformGlassButtonStyle(.regular.interactive())
        .buttonBorderShape(.capsule)
        .interactiveHover(.highlight, in: .capsule)
        .disabled(!rateEnabled)
    }

    private var findSimilarPill: some View {
        let findSimilarEnabled = !isDetailLoading
        return Button(action: findSimilarAction) {
            HStack(spacing: 6) {
                Image(systemSymbol: .photoOnRectangleAngled)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(findSimilarEnabled ? .primary : .secondary)
                Text(.findSimilar)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(findSimilarEnabled ? .primary : .secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 4)
            .frame(minHeight: 24)
            .contentShape(.capsule)
        }
        .platformGlassButtonStyle(.regular.interactive())
        .buttonBorderShape(.capsule)
        .interactiveHover(.highlight, in: .capsule)
        .disabled(!findSimilarEnabled)
    }

    // MARK: Command Popovers
    private var macDownloadFolderPopoverContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            if downloadFolders.isEmpty {
                Text(.noFolders)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
            } else {
                ForEach(downloadFolders, id: \.self) { folder in
                    Button {
                        showsMacDownloadFolderPopover = false
                        downloadToFolderAction(folder)
                    } label: {
                        Label(folder, systemSymbol: .folder)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(MacHeroPopoverRowButtonStyle())
                }
            }
            Divider()
                .padding(.vertical, 4)
            if downloadFolders.isEmpty {
                Button(action: createDefaultFolderAction) {
                    Label(.RLocalizable.createDefaultFolder, systemSymbol: .folderBadgePlus)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(MacHeroPopoverRowButtonStyle())
            }
            Button {
                showsMacDownloadFolderPopover = false
                manageFoldersAction()
            } label: {
                Label(.RLocalizable.menuManageFolders, systemSymbol: .folderBadgeGearshape)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(MacHeroPopoverRowButtonStyle())
        }
        .padding(8)
        .frame(minWidth: 200)
    }

    private var macFavoriteCategoryPopoverContent: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(0..<10, id: \.self) { slot in
                Button {
                    showsMacFavoriteCategoryPopover = false
                    switch GalleryHeroHelper.favoriteCategorySelection(
                        slot: slot,
                        isFavorited: isFavorited,
                        currentSlot: currentFavoriteSlot
                    ) {
                    case .add(let selectedSlot):
                        favorAction(selectedSlot)
                    case .changeCategory(let selectedSlot):
                        changeCategoryAction(selectedSlot)
                    case .remove:
                        unfavorAction()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Defaults.FavoriteColor.color(at: slot) ?? .accentColor)
                            .frame(width: 8, height: 8)
                        Text(user.getFavoriteCategory(index: slot))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if isFavorited && currentFavoriteSlot == slot {
                            Image(systemSymbol: .checkmark)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tint)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(MacHeroPopoverRowButtonStyle())
            }
        }
        .padding(8)
        .frame(minWidth: 200)
    }
}

private struct MacHeroPopoverRowButtonStyle: ButtonStyle {
    @State private var isHovering = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Color.primary.opacity(
                    configuration.isPressed ? 0.14 : (isHovering ? 0.08 : 0)
                ),
                in: .rect(cornerRadius: 6, style: .continuous)
            )
            .contentShape(.rect(cornerRadius: 6, style: .continuous))
            .interactiveHover(.highlight, in: .rect(cornerRadius: 6, style: .continuous))
            .onHover { hovering in
                isHovering = hovering
            }
    }
}

struct MacGalleryToolbarTitle: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let title: String
    let isHidden: Bool

    var body: some View {
        Text(title)
            .font(.headline.weight(.semibold))
            .foregroundStyle(.primary)
            .lineLimit(1)
            .truncationMode(.tail)
            .opacity(isHidden ? 0 : 1)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isHidden)
            .accessibilityHidden(isHidden)
    }
}

/// Sizes a localized tag namespace column to at least `minWidth`, expanding up to `maxWidth` only when needed.
struct NamespaceColumnLayout: Layout {
    let minWidth: CGFloat
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else {
            return CGSize(width: minWidth, height: 0)
        }
        let ideal = subview.sizeThatFits(.unspecified)
        let columnWidth = min(max(ideal.width, minWidth), maxWidth)
        let measured = subview.sizeThatFits(ProposedViewSize(width: columnWidth, height: proposal.height))
        return CGSize(width: columnWidth, height: measured.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = subviews.first else { return }
        subview.place(
            at: CGPoint(x: bounds.maxX, y: bounds.minY),
            anchor: .topTrailing,
            proposal: ProposedViewSize(width: bounds.width, height: bounds.height)
        )
    }

    func explicitAlignment(
        of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) -> CGFloat? {
        guard let subview = subviews.first else { return nil }
        let dimensions = subview.dimensions(in: ProposedViewSize(width: bounds.width, height: bounds.height))
        return bounds.minY + dimensions[guide]
    }
}
#endif
