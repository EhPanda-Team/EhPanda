#if os(iOS)
import AutomationIdentifiers
import Resources
import SFSafeSymbols
import SFSafeSymbolsExt
public import SwiftUI

/// The control that enters select mode on iPhone and iPad: `Select`, in a section of its own that a page puts first in
/// its overflow menu.
public struct SelectGalleriesMenuSection: View {
    private let isDisabled: Bool
    private let action: () -> Void

    /// - Parameter isDisabled: `true` while the page has no galleries or is signed out.
    public init(isDisabled: Bool, action: @escaping () -> Void) {
        self.isDisabled = isDisabled
        self.action = action
    }

    public var body: some View {
        Section {
            Button(action: action) {
                Label(.RLocalizable.myTagsSelect, systemSymbol: .checkmarkCircle)
            }
            .disabled(isDisabled)
            .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionStart)
        }
    }
}
#endif
