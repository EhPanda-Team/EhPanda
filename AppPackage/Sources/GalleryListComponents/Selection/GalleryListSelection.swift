public import AppTools
import Resources
public import SwiftUI

/// How one cell draws while its page is selecting galleries. A cell takes none outside select mode.
public enum GallerySelectionMark: Equatable, Sendable {
    case unselected
    case selected
}

/// How a click on a macOS gallery tile behaves: the browse default opens on a plain click, while Favorites selects.
public enum MacGalleryClickStyle: Equatable, Sendable {
    case open
    case select
}

/// What a click on a macOS gallery tile does, by the page's click style and modifier key.
public enum MacGalleryClickOutcome: Equatable, Sendable {
    case openAndClearSelection
    case select(MacGridSelectionModifier)
}

extension MacGalleryClickStyle {
    public func clickOutcome(modifier: MacGridSelectionModifier) -> MacGalleryClickOutcome {
        switch (self, modifier) {
        case (.open, .none):
            .openAndClearSelection
        case (.open, _), (.select, _):
            .select(modifier)
        }
    }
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
    public let macClickStyle: MacGalleryClickStyle
    public let selectMac: ((String, MacGridSelectionModifier) -> Void)?
    public let selectAllMac: (() -> Void)?
    public let updateMacMarquee: ((Set<String>, Set<String>, MacGridSelectionModifier) -> Void)?
    public let clearMac: (() -> Void)?
    public let onMacMarqueeStateChange: ((Bool) -> Void)?

    /// - Parameter start: Enters select mode with that gallery chosen.
    public init(
        isActive: Bool,
        selectedIDs: Set<String>,
        toggle: @escaping (String) -> Void,
        start: @escaping (String) -> Void,
        macClickStyle: MacGalleryClickStyle = .open,
        selectMac: ((String, MacGridSelectionModifier) -> Void)? = nil,
        selectAllMac: (() -> Void)? = nil,
        updateMacMarquee: ((Set<String>, Set<String>, MacGridSelectionModifier) -> Void)? = nil,
        clearMac: (() -> Void)? = nil,
        onMacMarqueeStateChange: ((Bool) -> Void)? = nil
    ) {
        self.isActive = isActive
        self.selectedIDs = selectedIDs
        self.toggle = toggle
        self.start = start
        self.macClickStyle = macClickStyle
        self.selectMac = selectMac
        self.selectAllMac = selectAllMac
        self.updateMacMarquee = updateMacMarquee
        self.clearMac = clearMac
        self.onMacMarqueeStateChange = onMacMarqueeStateChange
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
        selectedIDs.isEmpty
            ? .RLocalizable.selectionSelectItems
            : .RLocalizable.selectionCount(count: selectedIDs.count)
    }
}

extension GallerySelection {
    /// What VoiceOver hears when this selection follows `previous`: the new count, or the empty title once the last
    /// gallery is dropped. Nothing while the number of chosen galleries stays, and nothing when select mode ends.
    func announcement(after previous: GallerySelection) -> LocalizedStringResource? {
        announcement(afterCount: previous.selectedIDs.count, wasActive: previous.isActive)
    }

    func announcement(afterCount previousCount: Int, wasActive: Bool) -> LocalizedStringResource? {
        if isActive {
            let effectivePrevious = wasActive ? previousCount : 0
            guard selectedIDs.count != effectivePrevious else { return nil }
            return title
        }
        guard !wasActive, selectedIDs.count != previousCount else { return nil }
        return .RLocalizable.selectionCount(count: selectedIDs.count)
    }
}

extension View {
    /// Speaks how many galleries are chosen, once for each change of that number.
    public func selectionAnnouncements(_ selection: GallerySelection, isPaused: Bool = false) -> some View {
        modifier(SelectionAnnouncementsModifier(selection: selection, isPaused: isPaused))
    }

    /// The motion of select mode, for the page's gallery list: the badges and rings come and go with the system's own
    /// transition, and at once under Reduce Motion. A page adds no gate of its own.
    public func selectionMotion(_ selection: GallerySelection) -> some View {
        modifier(SelectionMotion(selection: selection))
    }
}

private struct SelectionAnnouncementsModifier: ViewModifier {
    let selection: GallerySelection
    let isPaused: Bool
    @State private var countBeforePause: Int?

    func body(content: Content) -> some View {
        content
            .onChange(of: isPaused) { _, paused in
                if paused {
                    countBeforePause = selection.selectedIDs.count
                } else if let before = countBeforePause {
                    countBeforePause = nil
                    if let announcement = selection.announcement(afterCount: before, wasActive: selection.isActive) {
                        AccessibilityNotification.Announcement(String(localized: announcement)).post()
                    }
                }
            }
            .onChange(of: selection) { previous, current in
                guard !isPaused else { return }
                if let announcement = current.announcement(after: previous) {
                    AccessibilityNotification.Announcement(String(localized: announcement)).post()
                }
            }
    }
}

private struct SelectionMotion: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let selection: GallerySelection

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : .default, value: selection)
    }
}
