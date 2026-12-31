//
//  The Liquid Glass capsule shown by `View.toast(_:)`. The layout adapts SystemNotificationMessage
//  (MIT, https://github.com/danielsaidi/SystemNotification): a leading symbol, a bold title over an
//  optional subtitle, and a hidden trailing symbol that mirrors the leading one so the text stays
//  optically centered. At the accessibility text sizes the symbol stands over the text instead, which
//  then has the whole width. The capsule is pure Liquid Glass with nothing behind it, layering glass
//  over a Material would render it opaque.
//

import AppComponents
import AutomationIdentifiers
import ComposableArchitecture
import SFSafeSymbols
import SwiftUI

/// The rendered content of a toast, mapped from ``AppAlertState`` by ``AppAlertState/toastContent``.
struct ToastContent: Equatable {
    enum Icon: Equatable {
        case loading, success, error
    }

    var icon: Icon
    var title: String
    var subtitle: String?
    var autoHide: Bool
}

struct ToastMessageView: View {
    /// The shape of the toast's glass: a capsule while it is no taller than its two corners, and a rounded rectangle
    /// once its text makes it taller, so that no line reaches past a rounded end.
    static let shape = RoundedRectangle(cornerRadius: 40, style: .circular)

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let content: ToastContent

    var body: some View {
        layout
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.toastMessage)
    }

    @ContentBuilder
    private var layout: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: 8) {
                icon
                text
            }
        } else {
            HStack(spacing: 16) {
                icon
                text
                icon.hidden()
            }
        }
    }

    @ContentBuilder
    private var icon: some View {
        switch content.icon {
        case .loading:
            ProgressView()
                #if os(macOS)
                .controlSize(.small)
                #endif
        case .success:
            Image(systemSymbol: .checkmarkCircle)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
        case .error:
            Image(systemSymbol: .exclamationmarkTriangle)
                .font(.title3)
                .foregroundStyle(.red)
        }
    }

    // Neither line has a limit: a toast's text is never cut, so it wraps onto as many lines as it
    // needs and the capsule grows upward with it, until `View.toast(_:)` has no more height to give
    // it and lets it scroll.
    private var text: some View {
        VStack(spacing: 2) {
            Text(content.title)
                .font(.footnote.bold())
                .foregroundStyle(.primary)
            if let subtitle = content.subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Collapses line breaks so a message runs on as one paragraph. Several `AppError` messages are two
/// sentences separated by a newline, and in a toast the second follows the first.
private func paragraph(_ text: String) -> String {
    text.split(whereSeparator: \.isNewline)
        .map({ $0.trimmingCharacters(in: .whitespaces) })
        .filter({ !$0.isEmpty })
        .joined(separator: " ")
}

extension AppAlertState where Action == Never {
    /// Maps the unified presentation state onto renderable toast content. The `.alert` style never
    /// reaches a `toast` binding, so it degrades to a plain loading spinner defensively.
    var toastContent: ToastContent {
        let icon: ToastContent.Icon
        let autoHide: Bool
        switch style {
        case .alert:
            icon = .loading
            autoHide = false
        case let .toast(toastIcon, shouldAutoHide):
            autoHide = shouldAutoHide
            switch toastIcon {
            case .loading: icon = .loading
            case .success: icon = .success
            case .error: icon = .error
            }
        }
        return .init(
            icon: icon,
            title: paragraph(String(state: title)),
            subtitle: message.map({ paragraph(String(state: $0)) }),
            autoHide: autoHide
        )
    }
}
