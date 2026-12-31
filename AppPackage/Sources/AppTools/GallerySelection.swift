/// The selection of several galleries on a page: whether select mode is on, and which galleries are chosen. A reducer
/// holds one, so a layout switch or a rotation keeps it. The rules are ``MacGridSelection``'s.
///
/// Every operation takes the IDs from the list on screen, so only a loaded gallery can be chosen. The macOS grid, where
/// selection is always on, uses the same value and leaves ``isActive`` off.
public struct GallerySelection: Equatable, Sendable {
    public private(set) var isActive: Bool
    public var selectedIDs: Set<String>
    /// Where a range selection starts.
    public var anchorID: String?

    public init(isActive: Bool = false, selectedIDs: Set<String> = [], anchorID: String? = nil) {
        self.isActive = isActive
        self.selectedIDs = selectedIDs
        self.anchorID = anchorID
    }

    public mutating func begin() {
        isActive = true
    }

    /// Leaves select mode, which forgets the chosen galleries.
    public mutating func end() {
        self = GallerySelection()
    }

    /// Chooses the gallery, or drops it when it is chosen already. An ID that is not in the list changes nothing.
    public mutating func toggle(id: String, visibleIDs: [String]) {
        apply(MacGridSelection.applyClick(
            id: id,
            visibleIDs: visibleIDs,
            currentSelection: selectedIDs,
            anchorID: anchorID,
            modifier: .toggle
        ))
    }

    public mutating func selectAll(visibleIDs: [String]) {
        apply(MacGridSelection.selectAll(visibleIDs: visibleIDs, anchorID: anchorID))
    }

    public mutating func deselectAll(visibleIDs: [String]) {
        let remaining = selectedIDs.subtracting(visibleIDs)
        apply(MacGridSelection.prune(selection: remaining, anchorID: anchorID, visibleIDs: Array(remaining)))
    }

    /// Deselects the list when every gallery in it is chosen, else chooses all of it.
    public mutating func toggleAll(visibleIDs: [String]) {
        if containsAll(of: visibleIDs) {
            deselectAll(visibleIDs: visibleIDs)
        } else {
            selectAll(visibleIDs: visibleIDs)
        }
    }

    /// Drops the galleries that are no longer loaded.
    public mutating func prune(loadedIDs: [String]) {
        apply(MacGridSelection.prune(selection: selectedIDs, anchorID: anchorID, visibleIDs: loadedIDs))
    }

    /// Whether every gallery of the list is chosen. An empty list has none to choose, so it is not.
    public func containsAll(of visibleIDs: [String]) -> Bool {
        !visibleIDs.isEmpty && visibleIDs.allSatisfy(selectedIDs.contains)
    }

    private mutating func apply(_ result: MacGridSelectionResult) {
        selectedIDs = result.selectedIDs
        anchorID = result.anchorID
    }
}
