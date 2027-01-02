public import AppModels
import AppTools
import CasePathsCore
public import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

public struct LoadingView: View {
    private let title: LocalizedStringResource

    public init(title: LocalizedStringResource? = nil) {
        self.title = title ?? .loading
    }

    public var body: some View {
        ProgressView(title)
            .padding(.vertical, 14)
            .padding(.horizontal, 20)
            .platformGlassEffect(in: .rect(cornerRadius: 14))
    }
}

public nonisolated extension LocalizedStringResource.RLocalizable {
    static var loading: LocalizedStringResource { .loading }
}

/// The row under a gallery list that fetches the next page: a spinner while loading, a retry glyph once a fetch
/// failed, nothing otherwise.
///
/// The whole row is the retry control, not the glyph alone: a List row activates its Button wherever it is tapped,
/// and the grid gives the row the same reach, so a pointer highlight over the row promises exactly what a tap does.
public struct FetchMoreFooter: View {
    private let loadingState: LoadingState
    private let isSkipCapped: Bool
    private let retryAction: (() -> Void)?
    private let loadMoreAction: (() -> Void)?

    public init(loadingState: LoadingState, retryAction: (() -> Void)?) {
        self.init(loadingState: loadingState, isSkipCapped: false, retryAction: retryAction, loadMoreAction: nil)
    }

    public init(
        loadingState: LoadingState,
        isSkipCapped: Bool,
        retryAction: (() -> Void)?,
        loadMoreAction: (() -> Void)?
    ) {
        self.loadingState = loadingState
        self.isSkipCapped = isSkipCapped
        self.retryAction = retryAction
        self.loadMoreAction = loadMoreAction
    }

    public var body: some View {
        if isSkipCapped, loadingState == .idle {
            SkipCapFooter(action: loadMoreAction)
        } else {
            fetchMoreStatus
        }
    }

    private var fetchMoreStatus: some View {
        Button {
            retryAction?()
        } label: {
            Label(.RLocalizable.retry, systemSymbol: .exclamationmarkArrowTrianglehead2ClockwiseRotate90)
                .labelStyle(.iconOnly)
                .foregroundStyle(.red)
                .imageScale(.large)
                .frame(maxWidth: .infinity, minHeight: 50)
                .contentShape(.rect)
        }
        .animation(.default) {
            $0.visible(loadingState.is(\.failed))
        }
        .overlay {
            ProgressView()
                .animation(.default) {
                    $0.visible(loadingState == .loading)
                }
        }
    }
}

private struct SkipCapFooter: View {
    let action: (() -> Void)?

    var body: some View {
        VStack(spacing: 6) {
            Text(.RLocalizable.galleryListSkipCapFooterNote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
            Button {
                action?()
            } label: {
                Label(.RLocalizable.galleryListLoadMore, systemSymbol: .arrowDownCircle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.tint)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .interactiveHover(.highlight, in: .rect(cornerRadius: 12))
            .accessibilityHint(.RLocalizable.galleryListSkipCapFooterNote)
        }
        .padding(.vertical, 10)
    }
}

public struct FilteredEmptyView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isActionFocused: Bool
    private let kind: FilteredEmptyKind?
    private let description: LocalizedStringResource?
    private let action: (() -> Void)?
    private let headingFocus: AccessibilityFocusState<Bool>.Binding?

    public init(
        kind: FilteredEmptyKind?,
        description: LocalizedStringResource? = nil,
        headingFocus: AccessibilityFocusState<Bool>.Binding? = nil,
        action: (() -> Void)?
    ) {
        self.kind = kind
        self.description = description
        self.headingFocus = headingFocus
        self.action = action
    }

    public var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            ViewThatFits(in: .vertical) {
                content
                ScrollView {
                    content
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        } else {
            content
        }
    }

    private var content: some View {
        ContentUnavailableView {
            Label {
                FilteredEmptyTitle()
                    .modifier(OptionalHeadingFocus(focus: headingFocus))
            } icon: {
                Image(systemSymbol: .eyeSlash)
            }
        } description: {
            if let resolvedDescription {
                Text(resolvedDescription)
            }
        } actions: {
            if let buttonTitle, let action {
                Button(buttonTitle, action: action)
                    .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                    .interactiveHover(.highlight, in: .capsule)
                    .focused($isActionFocused)
                    .padding()
            }
        }
        .defaultFocus($isActionFocused, true)
    }

    private var resolvedDescription: LocalizedStringResource? {
        switch kind {
        case .moreAvailable: description ?? .RLocalizable.galleryListFilteredEmptyMoreAvailable
        case .endOfList: description ?? .RLocalizable.galleryListFilteredEmptyEndOfList
        case nil: description
        }
    }

    private var buttonTitle: LocalizedStringResource? {
        switch kind {
        case .moreAvailable: .RLocalizable.galleryListLoadMore
        case .endOfList: .RLocalizable.reload
        case nil: nil
        }
    }
}

private struct FilteredEmptyTitle: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var availableWidth: CGFloat = 0

    private let title = String(localized: .RLocalizable.galleryListFilteredEmptyTitle)

    var body: some View {
        Text(verbatim: guardedTitle)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
                availableWidth = width
            }
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isHeader)
    }

    private var guardedTitle: String {
        TitleWidowGuard.guarded(
            title, width: availableWidth, textStyle: .title3, bold: true, dynamicTypeSize: dynamicTypeSize
        )
    }
}

private struct OptionalHeadingFocus: ViewModifier {
    let focus: AccessibilityFocusState<Bool>.Binding?

    func body(content: Content) -> some View {
        if let focus {
            content.accessibilityFocused(focus)
        } else {
            content
        }
    }
}

public struct NotLoginView: View {
    public static var messageResource: LocalizedStringResource { .needLogin }

    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        ContentUnavailableView {
            Label(.needLogin, systemSymbol: .personCropCircleBadgeQuestionmarkFill)
        } actions: {
            Button(.RLocalizable.login, action: action)
                .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                .interactiveHover(.highlight, in: .capsule)
                .padding()
        }
    }
}

public struct ErrorView: View {
    private let error: AppError
    private let buttonTitle: LocalizedStringResource
    private let showsSymbol: Bool
    private let secondaryTitle: LocalizedStringResource?
    private let secondaryAction: (() -> Void)?
    private let action: (() -> Void)?

    /// - Parameters:
    ///   - showsSymbol: Whether the error's symbol is drawn above its title; a view with little height leaves it out
    ///     so the title and the text stay in view.
    ///   - secondaryTitle: A second button's title, drawn above the first, 8 pt apart, in the same style (My Tags'
    ///     Open in Browser, design approved 2026-11-22); shown only with `secondaryAction`.
    public init(
        error: AppError,
        buttonTitle: LocalizedStringResource = .RLocalizable.retry,
        showsSymbol: Bool = true,
        secondaryTitle: LocalizedStringResource? = nil,
        secondaryAction: (() -> Void)? = nil,
        action: (() -> Void)? = nil
    ) {
        self.error = error
        self.buttonTitle = buttonTitle
        self.showsSymbol = showsSymbol
        self.secondaryTitle = secondaryTitle
        self.secondaryAction = secondaryAction
        self.action = action
    }

    public var body: some View {
        ContentUnavailableView {
            if showsSymbol {
                Label(error.localizedDescription, systemSymbol: error.symbol)
            } else {
                // Still a label, so the title keeps the unavailable view's title style.
                Label {
                    Text(error.localizedDescription)
                } icon: {
                    EmptyView()
                }
            }
        } description: {
            if !error.alertText.isEmpty {
                Text(error.alertText)
            }
        } actions: {
            if let secondaryTitle, let secondaryAction {
                VStack(spacing: 8) {
                    Button(secondaryTitle, action: secondaryAction)
                        .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                    if let action {
                        Button(buttonTitle, action: action)
                            .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                    }
                }
                .padding()
            } else if let action {
                Button(buttonTitle, action: action)
                    .platformGlassButtonStyle(.regular.tint(Color(system: .gray5)))
                    .interactiveHover(.highlight, in: .capsule)
                    .padding()
            }
        }
    }
}
