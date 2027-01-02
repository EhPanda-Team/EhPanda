import AppComponents
public import AppModels
import SFSafeSymbols
public import SwiftUI

public struct DownloadBadgeLabel: View {
    private let badge: DownloadBadge

    public init(badge: DownloadBadge) {
        self.badge = badge
    }

    public var body: some View {
        HStack(spacing: 4) {
            Image(systemSymbol: badge.symbol)
                .font(.caption.bold())
            Text(progressText)
                .font(.caption.bold().monospacedDigit())
                .contentTransition(.numericText())
                .lineLimit(1)
                .animation(.default, value: badge.progress.displayCompletedPageCount)
                .environment(\.layoutDirection, .leftToRight)
        }
        .foregroundStyle(badge.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badge.color.opacity(0.15))
        .clipShape(.capsule)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var progressText: LocalizedStringResource {
        .downloadBadgeProgress(
            completed: badge.progress.displayCompletedPageCount,
            total: badge.progress.displayPageCount
        )
    }

    private var statusText: LocalizedStringResource {
        switch badge.status {
        case .queued:
            return .downloadBadgeQueued
        case .active:
            return .downloadBadgeDownloading
        case .inactive:
            return .downloadBadgePaused
        case .completed:
            return .downloadBadgeDownloaded
        case .updateAvailable:
            return .downloadBadgeUpdateAvailable
        case .error:
            return .downloadBadgeNeedsAttention
        }
    }

    /// Internal rather than private so `DownloadBadgeAccessibilityTests` reads the exact string VoiceOver speaks.
    var accessibilityText: String {
        if badge.status == .queued, let position = badge.waitingPosition {
            return String(
                localized: LocalizedStringResource.downloadBadgeQueuedPositionAccessibility(
                    position: position,
                    completed: badge.progress.displayCompletedPageCount,
                    total: badge.progress.displayPageCount
                )
            )
        }
        let progress = LocalizedStringResource.downloadBadgeProgressAccessibility(
            completed: badge.progress.displayCompletedPageCount,
            total: badge.progress.displayPageCount
        )
        return [String(localized: statusText), String(localized: progress)].joined(separator: " ")
    }
}
