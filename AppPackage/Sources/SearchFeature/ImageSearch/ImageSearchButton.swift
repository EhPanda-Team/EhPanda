import AutomationIdentifiers
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// Toolbar and menu trigger opening the Image Search entry sheet.
public struct ImageSearchButton: View {
    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Label(.imageSearchEntryButton, systemSymbol: .photoBadgeMagnifyingglass)
        }
        #if os(macOS)
        .help(.imageSearchEntryButton)
        #endif
        .accessibilityIdentifier(AccessibilityIdentifiers.searchImageSearchButton)
    }
}

/// Shared localized labels exported from `SearchFeature` without duplicating string catalog keys.
public enum ImageSearchStrings: Sendable {
    public static var searchByImageCommandLabel: LocalizedStringResource {
        .imageSearchEntryButton
    }
}
