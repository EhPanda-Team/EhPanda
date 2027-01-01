import AppComponents
import AppModels
import AppTools
import AutomationIdentifiers
public import ComposableArchitecture
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct ReaderImageLimitView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    private let pageNumber: Int
    private let isSignedIn: Bool
    @Bindable private var store: StoreOf<ImageLimitReducer>
    private let presentsConfirmationDialog: Bool
    private let onPurchaseTapped: () -> Void
    private let onReloadTapped: () -> Void

    public init(
        pageNumber: Int,
        isSignedIn: Bool,
        store: StoreOf<ImageLimitReducer>,
        presentsConfirmationDialog: Bool = true,
        onPurchaseTapped: @escaping () -> Void,
        onReloadTapped: @escaping () -> Void
    ) {
        self.pageNumber = pageNumber
        self.isSignedIn = isSignedIn
        self.store = store
        self.presentsConfirmationDialog = presentsConfirmationDialog
        self.onPurchaseTapped = onPurchaseTapped
        self.onReloadTapped = onReloadTapped
    }

    private var usesOpaqueContrastChrome: Bool {
        colorSchemeContrast == .increased || reduceTransparency
    }

    private var activeOffer: ImageLimitPurchaseOffer? {
        guard isSignedIn else { return nil }
        return store.loadedStatus?.mode.purchaseOffer
    }

    private var isPurchaseEnabled: Bool {
        guard isSignedIn, let status = store.loadedStatus else { return false }
        return status.isPurchaseAffordable
            && !store.isPreparingPurchase
            && !store.isPurchasing
    }

    public var body: some View {
        VStack(spacing: 0) {
            #if os(macOS)
            macContent
            #else
            standardContent
            #endif
        }
        .animation(reduceMotion ? nil : .default, value: store.loadState)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.readerImageLimitView)
    }

    #if os(macOS)
    private var macContent: some View {
        VStack(spacing: 12) {
            Text(pageNumber.description)
                .font(.title3.bold())
                .foregroundStyle(.secondary)
            Image(systemSymbol: .gaugeWithDotsNeedle67percent)
                .font(.title)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(AppError.imageLimitReached.localizedDescription)
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            guidanceView
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    actionButtons
                }
                VStack(spacing: 10) {
                    actionButtons
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 420)
    }
    #else
    private var standardContent: some View {
        ViewThatFits(in: .vertical) {
            VStack(spacing: 16) {
                pageHeader
                Image(systemSymbol: .gaugeWithDotsNeedle67percent)
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                titleAndGuidance
                VStack(spacing: 12) {
                    actionButtons
                }
            }
            VStack(spacing: 12) {
                pageHeader
                titleAndGuidance
                VStack(spacing: 10) {
                    actionButtons
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 380)
    }

    private var pageHeader: some View {
        Text(pageNumber.description)
            .font(.largeTitle.bold())
            .foregroundStyle(.gray)
    }

    private var titleAndGuidance: some View {
        VStack(spacing: 8) {
            Text(AppError.imageLimitReached.localizedDescription)
                .font(.headline)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            guidanceView
        }
    }
    #endif

    @ViewBuilder private var guidanceView: some View {
        if !isSignedIn {
            Text(.imageLimitReaderSignedOutNote)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            switch store.loadState {
            case .idle, .loading:
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text(.RLocalizable.loading)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

            case .failed:
                Text(.imageLimitFetchFailed)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

            case .loaded(let status):
                if status.hasInsufficientFunds {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemSymbol: .exclamationmarkTriangleFill)
                            .foregroundStyle(.red)
                            .accessibilityHidden(true)
                        Text(.imageLimitInsufficientFunds)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(AccessibilityIdentifiers.imageLimitInsufficientFundsReason)
                } else if status.isPurchaseAffordable {
                    Text(.imageLimitReaderSolutionSignedIn)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(.imageLimitReaderUnavailableNote)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder private var actionButtons: some View {
        if let offer = activeOffer {
            purchaseButton(offer: offer)
        }
        reloadButton
    }

    private func purchaseButton(offer: ImageLimitPurchaseOffer) -> some View {
        let title: LocalizedStringResource = offer.kind == .resetLimit
            ? .imageLimitResetButton
            : .imageLimitUnlockButton

        let confirmationDialog = presentsConfirmationDialog
            ? $store.scope(\.$confirmationDialog, action: \.confirmationDialog)
            : .constant(nil)

        return Button(action: onPurchaseTapped) {
            HStack(spacing: 8) {
                Text(title)
                    .fixedSize(horizontal: false, vertical: true)
                if store.isPreparingPurchase || store.isPurchasing {
                    ProgressView()
                        .controlSize(.small)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .contentShape(.capsule)
        }
        .modifier(CapsuleProminentButtonChrome(usesOpaqueChrome: usesOpaqueContrastChrome))
        .interactiveHover(.highlight, in: .capsule)
        .disabled(!isPurchaseEnabled)
        .accessibilityIdentifier(AccessibilityIdentifiers.readerImageLimitPurchaseButton)
        .confirmationDialog(confirmationDialog)
    }

    private var reloadButton: some View {
        Button(action: onReloadTapped) {
            Label(.RLocalizable.reload, systemSymbol: .arrowClockwise)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .contentShape(.capsule)
        }
        .modifier(CapsuleSecondaryButtonChrome(usesOpaqueChrome: usesOpaqueContrastChrome))
        .interactiveHover(.highlight, in: .capsule)
        .accessibilityIdentifier(AccessibilityIdentifiers.readerImageLimitReloadButton)
    }
}

private struct CapsuleProminentButtonChrome: ViewModifier {
    let usesOpaqueChrome: Bool

    func body(content: Content) -> some View {
        if usesOpaqueChrome {
            content
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .overlay(
                    Capsule()
                        .strokeBorder(Color(system: .separator), lineWidth: 1)
                )
        } else {
            content
                .platformGlassProminentButtonStyle()
                .buttonBorderShape(.capsule)
        }
    }
}

private struct CapsuleSecondaryButtonChrome: ViewModifier {
    let usesOpaqueChrome: Bool

    func body(content: Content) -> some View {
        if usesOpaqueChrome {
            content
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .background(Color(system: .secondaryBackground), in: .capsule)
                .overlay(
                    Capsule()
                        .strokeBorder(Color(system: .separator), lineWidth: 1)
                )
        } else {
            content
                .platformGlassButtonStyle()
                .buttonBorderShape(.capsule)
        }
    }
}
