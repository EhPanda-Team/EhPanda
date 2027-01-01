public import AppModels
import AppTools
import AutomationIdentifiers
public import Foundation
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// Compact scrollable header shown above image search results without displaying any filename.
public struct ImageSearchHeader: View {
    #if os(macOS)
    private static let thumbnailSize = CGSize(width: 44, height: 58)
    #else
    private static let thumbnailSize = CGSize(width: 48, height: 64)
    #endif

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let previewData: Data?
    private let options: ImageSearchOptions
    private let editAction: () -> Void

    public init(
        previewData: Data?,
        options: ImageSearchOptions,
        editAction: @escaping () -> Void
    ) {
        self.previewData = previewData
        self.options = options
        self.editAction = editAction
    }

    public var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center, spacing: 12) {
                        thumbnail
                        titleText
                    }
                    if hasActiveOptions {
                        optionChips
                    }
                    editButton(isFullWidth: true)
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    thumbnail
                    VStack(alignment: .leading, spacing: 6) {
                        titleText
                        if hasActiveOptions {
                            optionChips
                        }
                    }
                    Spacer(minLength: 8)
                    editButton(isFullWidth: false)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(system: .secondaryGroupedBackground))
        .clipShape(.rect(cornerRadius: 16, style: .continuous))
    }

    private var hasActiveOptions: Bool {
        options.useSimilarityScan || options.onlySearchCovers
    }

    @ViewBuilder private var thumbnail: some View {
        Group {
            if let previewData,
               let platformImage = PlatformImage(imageData: previewData) {
                Image(platformImage: platformImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemSymbol: .photo)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(system: .tertiaryFill))
            }
        }
        .frame(width: Self.thumbnailSize.width, height: Self.thumbnailSize.height)
        .clipped()
        .clipShape(.rect(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color(system: .separator), lineWidth: 0.5)
        }
        .accessibilityHidden(true)
    }

    private var titleText: some View {
        Text(.imageSearchResultsTitle)
            .font(.headline)
            .foregroundStyle(.primary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var optionChips: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) {
                chipLabels
            }
            VStack(alignment: .leading, spacing: 4) {
                chipLabels
            }
        }
    }

    @ViewBuilder private var chipLabels: some View {
        if options.useSimilarityScan {
            optionChip(.imageSearchUseSimilarityScan)
        }
        if options.onlySearchCovers {
            optionChip(.imageSearchOnlySearchCovers)
        }
    }

    private func optionChip(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color(system: .tertiaryFill))
            .clipShape(.capsule)
    }

    private func editButton(isFullWidth: Bool) -> some View {
        Button(action: editAction) {
            Text(.imageSearchNoHitsAction)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: isFullWidth ? .infinity : nil, minHeight: 28)
        }
        .frame(minWidth: 44, minHeight: 44)
        .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
        .interactiveHover(.highlight, in: .capsule)
        .accessibilityLabel(.imageSearchNoHitsAction)
        .accessibilityIdentifier(AccessibilityIdentifiers.imageSearchEditButton)
    }
}
