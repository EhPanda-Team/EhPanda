public import AppTools
import Resources
public import SwiftUI

/// How one cell draws while its page is selecting galleries. A cell takes none outside select mode.
public enum GallerySelectionMark: Equatable, Sendable {
    case unselected
    case selected
}

/// The selection a ``GalleryList`` shows: while it is active a tap on a gallery chooses it instead of opening it, and
/// the gallery offers no read gesture, context menu or custom accessibility action. Until then, on iPhone and iPad, a
/// gallery's context menu and custom actions offer `Select`, which starts select mode with it. A page without select
/// mode passes none.
public struct GalleryListSelection {
    public let isActive: Bool
    public let selectedIDs: Set<String>
    public let toggle: (String) -> Void
    private let start: (String) -> Void

    /// - Parameter start: Enters select mode with that gallery chosen.
    public init(
        isActive: Bool,
        selectedIDs: Set<String>,
        toggle: @escaping (String) -> Void,
        start: @escaping (String) -> Void
    ) {
        self.isActive = isActive
        self.selectedIDs = selectedIDs
        self.toggle = toggle
        self.start = start
    }

    /// What `Select` on a gallery does: nothing while selecting, and nothing outside iPhone and iPad.
    var startAction: ((String) -> Void)? {
        #if os(iOS)
        isActive ? nil : start
        #else
        nil
        #endif
    }

    func mark(for id: String) -> GallerySelectionMark? {
        guard isActive else { return nil }
        return selectedIDs.contains(id) ? .selected : .unselected
    }
}

extension GallerySelection {
    /// The title of the bar in select mode: how many galleries are chosen, or what to do while none is.
    public var title: LocalizedStringResource {
        title(empty: nil)
    }

    /// ``title`` for a page that asks for its own things while none is chosen: Downloads says `Select Downloads`.
    public func title(empty: LocalizedStringResource?) -> LocalizedStringResource {
        selectedIDs.isEmpty
            ? empty ?? .RLocalizable.selectionSelectGalleries
            : .RLocalizable.selectionCount(count: selectedIDs.count)
    }
}

extension GallerySelection {
    /// What VoiceOver hears when this selection follows `previous`: the new count, or the empty title once the last
    /// gallery is dropped. Nothing while the number of chosen galleries stays, and nothing when select mode ends.
    func announcement(
        after previous: GallerySelection, emptyTitle: LocalizedStringResource? = nil
    ) -> LocalizedStringResource? {
        let previousCount = previous.isActive ? previous.selectedIDs.count : 0
        guard isActive, selectedIDs.count != previousCount else { return nil }
        return title(empty: emptyTitle)
    }
}

extension View {
    /// Speaks how many galleries are chosen, once for each change of that number.
    /// - Parameter emptyTitle: What the page's bar says while none is chosen, when it is not the gallery wording.
    public func selectionAnnouncements(
        _ selection: GallerySelection, emptyTitle: LocalizedStringResource? = nil
    ) -> some View {
        onChange(of: selection) { previous, current in
            if let announcement = current.announcement(after: previous, emptyTitle: emptyTitle) {
                AccessibilityNotification.Announcement(String(localized: announcement)).post()
            }
        }
    }

    /// The motion of select mode, for the page's gallery list: the badges and rings come and go with the system's own
    /// transition, and at once under Reduce Motion. A page adds no gate of its own.
    public func selectionMotion(_ selection: GallerySelection) -> some View {
        modifier(SelectionMotion(selection: selection))
    }
}

private struct SelectionMotion: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let selection: GallerySelection

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : .default, value: selection)
    }
}
