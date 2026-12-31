import AppTools
import AutomationIdentifiers
import SFSafeSymbols
import SwiftUI

#if os(iOS)
/// The mark at the bottom trailing corner of a cover in select mode (design components `SelectionBadge` and
/// `SelectionBadge/Unselected`): 24 points at every text size, as the boards draw it.
private struct SelectionBadge: View {
    @Environment(\.colorScheme) private var colorScheme

    let isSelected: Bool

    var body: some View {
        Group {
            if isSelected {
                Image(systemSymbol: .checkmark)
                    // A mark of the board's fixed size, not text: it must stay inside its circle.
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 12)
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.accentColor, in: .circle)
                    // The 2-point ring stands outside the 24-point circle, in the system background colour.
                    .background {
                        Circle()
                            .fill(colorScheme == .dark ? Color.black : Color.white)
                            .padding(-2)
                    }
            } else {
                Circle()
                    .strokeBorder(.white, lineWidth: 2)
                    .frame(width: 24, height: 24)
                    // Clear glass over the artwork, dimmed by a quarter in light (the design's `glass-shade`).
                    .platformGlassEffect(
                        colorScheme == .dark ? .clear : .clear.tint(.black.opacity(0.25)),
                        in: .circle
                    )
            }
        }
        .accessibilityIdentifier(AccessibilityIdentifiers.gallerySelectionBadge)
        // The cell carries the selected state for VoiceOver.
        .accessibilityHidden(true)
    }
}
#endif

extension View {
    /// The ring and the badge of select mode over a gallery's cover, on iOS only. Both are overlays, so nothing of the
    /// cell moves or changes its size.
    /// - Parameters:
    ///   - mark: What the cell draws; nothing outside select mode.
    ///   - shape: The cover's own clip shape, which the ring follows.
    ///   - badgeInset: The badge's distance from the cover's trailing and bottom edges.
    func selectionCoverMarks(
        _ mark: GallerySelectionMark?, in shape: some InsettableShape, badgeInset: CGFloat
    ) -> some View {
        #if os(iOS)
        overlay {
            if mark == .selected {
                shape
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if let mark {
                SelectionBadge(isSelected: mark == .selected)
                    .padding(badgeInset)
            }
        }
        #else
        self
        #endif
    }
}
