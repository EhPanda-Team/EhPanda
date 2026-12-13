public import SwiftUI

/// The keyboard of a text field, for every value the sources ask for. macOS has no on-screen keyboard to configure.
public enum PlatformKeyboardType: Sendable {
    case `default`, asciiCapable, emailAddress, numberPad, numbersAndPunctuation
}

/// How a text field capitalizes: `never` only, because `nil` (the system default) is what a site that passes `.none`
/// means and keeps meaning.
public enum PlatformAutocapitalization: Sendable {
    case never
}

extension View {
    /// `.keyboardType(_:)`; the view unchanged on macOS, which has no on-screen keyboard (D-16, Phase 26).
    public func platformKeyboardType(_ type: PlatformKeyboardType) -> some View {
        #if os(macOS)
        self
        #else
        switch type {
        case .default: keyboardType(.default)
        case .asciiCapable: keyboardType(.asciiCapable)
        case .emailAddress: keyboardType(.emailAddress)
        case .numberPad: keyboardType(.numberPad)
        case .numbersAndPunctuation: keyboardType(.numbersAndPunctuation)
        }
        #endif
    }

    /// `.textInputAutocapitalization(_:)` with `nil` for the system default, as the call sites pass it; the view
    /// unchanged on macOS (D-16, Phase 26).
    public func platformTextInputAutocapitalization(_ autocapitalization: PlatformAutocapitalization?) -> some View {
        #if os(macOS)
        self
        #else
        textInputAutocapitalization(autocapitalization.map({ _ in .never }))
        #endif
    }

    /// `.listStyle(.insetGrouped)` on iOS and visionOS; the system's default list style on macOS, whose list look is
    /// designed in Phase 26 (D-16).
    public func platformInsetGroupedListStyle() -> some View {
        #if os(macOS)
        listStyle(.automatic)
        #else
        listStyle(.insetGrouped)
        #endif
    }
}
