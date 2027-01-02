import AppComponents
public import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import Resources
import SFSafeSymbols
public import SwiftUI

public struct AccountImageLimitSection: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Bindable private var store: StoreOf<ImageLimitReducer>
    private let host: GalleryHost

    public init(
        store: StoreOf<ImageLimitReducer>,
        host: GalleryHost
    ) {
        self.store = store
        self.host = host
    }

    public var body: some View {
        Section {
            sectionContent
        } header: {
            sectionHeader
        } footer: {
            sectionFooter
        }
    }

    private var sectionHeader: some View {
        HStack(spacing: 8) {
            Text(.imageLimitSectionTitle)
            if store.isRefreshing {
                ProgressView()
                    .controlSize(.mini)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitSection)
    }

    @ViewBuilder private var sectionFooter: some View {
        if case .ipBased = store.loadedStatus?.mode {
            Text(.imageLimitModeIpFootnote)
        }
    }

    @ViewBuilder private var sectionContent: some View {
        switch store.loadState {
        case .idle, .loading:
            HStack(spacing: 10) {
                ProgressView()
                Text(.RLocalizable.loading)
                    .foregroundStyle(.secondary)
            }

        case .failed:
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemSymbol: .exclamationmarkTriangle)
                        .foregroundStyle(.red)
                        .accessibilityHidden(true)
                    Text(.imageLimitFetchFailed)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    store.send(.refresh(host: host))
                } label: {
                    Text(.RLocalizable.retry)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                }
                #if os(macOS)
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                #endif
                .cellRowHover()
                .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitRetryButton)
            }

        case .loaded(let status):
            viewingLimitRow(for: status.mode)
            balanceRow(
                symbol: .gCircle,
                title: .imageLimitGalleryPoints,
                value: status.balances.galleryPoints,
                identifier: AccessibilityIdentifiers.imageLimitGalleryPointsRow
            )
            balanceRow(
                symbol: .cCircle,
                title: .imageLimitCredits,
                value: status.balances.credits,
                identifier: AccessibilityIdentifiers.imageLimitCreditsRow
            )
            if let offer = status.mode.purchaseOffer {
                purchaseActionRow(status: status, offer: offer)
            }
        }
    }

    @ViewBuilder
    private func viewingLimitRow(for mode: ImageLimitMode) -> some View {
        switch mode {
        case .accountBased(let used, let limit, _):
            let fraction = mode.clampedProgressFraction ?? 0
            VStack(alignment: .leading, spacing: 8) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(.imageLimitRowTitle)
                        usageNumbersText(used: used, limit: limit)
                    }
                } else {
                    AdaptiveStack(hSpaceBetween: true) {
                        Text(.imageLimitRowTitle)
                        usageNumbersText(used: used, limit: limit)
                    }
                }
                ProgressView(value: fraction, total: 1.0)
                    .progressViewStyle(.linear)
                    .tint(progressTint(for: mode.severity))
                    .animation(reduceMotion ? nil : .default, value: fraction)
                    .accessibilityHidden(true)
                severityBadge(for: mode.severity)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(.imageLimitRowTitle)
            .accessibilityValue(
                usageAccessibilityValue(
                    used: used,
                    limit: limit,
                    severity: mode.severity
                )
            )
            .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitUsageRow)

        case .ipBased(let isRestricted, _):
            modeSummaryRow(
                symbol: isRestricted ? .exclamationmarkTriangleFill : .checkmarkCircleFill,
                tint: isRestricted ? .red : .green,
                value: isRestricted ? .imageLimitModeIpRestricted : .imageLimitModeIpUnrestricted
            )

        case .unlimited:
            modeSummaryRow(
                symbol: .infinity,
                tint: .secondary,
                value: .imageLimitModeUnlimited
            )
        }
    }

    private func usageNumbersText(used: Int, limit: Int) -> some View {
        Text(.imageLimitUsageNumbers(used: used, limit: limit))
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .contentTransition(.numericText())
            .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder
    private func severityBadge(for severity: ImageLimitSeverity?) -> some View {
        switch severity {
        case .nearLimit:
            HStack(spacing: 6) {
                Image(systemSymbol: .exclamationmarkCircleFill)
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)
                Text(.imageLimitNearLimitBadge)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orange)
            }
        case .limitReached:
            HStack(spacing: 6) {
                Image(systemSymbol: .exclamationmarkTriangleFill)
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
                Text(.imageLimitOverLimitBadge)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.red)
            }
        case .normal, nil:
            EmptyView()
        }
    }

    private func modeSummaryRow(
        symbol: SFSymbol,
        tint: Color,
        value: LocalizedStringResource
    ) -> some View {
        AdaptiveStack(hSpaceBetween: true) {
            Text(.imageLimitRowTitle)
            HStack(spacing: 6) {
                Image(systemSymbol: symbol)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)
                Text(value)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(.imageLimitRowTitle)
        .accessibilityValue(value)
        .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitUsageRow)
    }

    private func balanceRow(
        symbol: SFSymbol,
        title: LocalizedStringResource,
        value: Int,
        identifier: String
    ) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    balanceLabel(symbol: symbol, title: title)
                    balanceValueText(value)
                }
            } else {
                AdaptiveStack(hSpaceBetween: true) {
                    balanceLabel(symbol: symbol, title: title)
                    balanceValueText(value)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value.formatted(.number))
        .accessibilityIdentifier(identifier)
    }

    private func balanceLabel(
        symbol: SFSymbol,
        title: LocalizedStringResource
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemSymbol: symbol)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(title)
        }
    }

    private func balanceValueText(_ value: Int) -> some View {
        Text(value, format: .number)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .contentTransition(.numericText())
    }

    private func purchaseActionRow(
        status: ImageLimitStatus,
        offer: ImageLimitPurchaseOffer
    ) -> some View {
        let isActionEnabled = status.isPurchaseAffordable
            && !store.isPreparingPurchase
            && !store.isPurchasing
        let buttonTitle: LocalizedStringResource = offer.kind == .resetLimit
            ? .imageLimitResetButton
            : .imageLimitUnlockButton

        return VStack(alignment: .leading, spacing: 6) {
            Button {
                store.send(.purchaseButtonTapped)
            } label: {
                HStack(spacing: 8) {
                    Text(buttonTitle)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    if store.isPreparingPurchase || store.isPurchasing {
                        ProgressView()
                            .controlSize(.small)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            #if os(macOS)
            .buttonStyle(.bordered)
            #else
            .buttonStyle(.plain)
            .foregroundStyle(isActionEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            #endif
            .cellRowHover()
            .disabled(!isActionEnabled)
            .confirmationDialog(
                $store.scope(\.$confirmationDialog, action: \.confirmationDialog)
            )
            .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitPurchaseButton)

            if status.hasInsufficientFunds {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemSymbol: .exclamationmarkTriangleFill)
                        .foregroundStyle(.red)
                        .accessibilityHidden(true)
                    Text(.imageLimitInsufficientFunds)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitInsufficientFundsReason)
            }
        }
    }

    private func progressTint(for severity: ImageLimitSeverity?) -> Color {
        switch severity {
        case .nearLimit:
            .orange
        case .limitReached:
            .red
        case .normal, nil:
            .accentColor
        }
    }

    private func usageAccessibilityValue(
        used: Int,
        limit: Int,
        severity: ImageLimitSeverity?
    ) -> String {
        let base = String(localized: .imageLimitAccessibilityProgress(used: used, limit: limit))
        switch severity {
        case .nearLimit:
            return "\(base), \(String(localized: .imageLimitNearLimitBadge))"
        case .limitReached:
            return "\(base), \(String(localized: .imageLimitOverLimitBadge))"
        case .normal, nil:
            return base
        }
    }
}
