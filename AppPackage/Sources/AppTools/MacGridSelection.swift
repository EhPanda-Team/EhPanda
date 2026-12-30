public import CoreGraphics

/// Modifier state interpreted by macOS gallery grid clicks and marquee drags.
public enum MacGridSelectionModifier: Equatable, Sendable {
    case none
    case toggle
    case range
}

/// The resulting selection set and anchor after a grid selection transition.
public struct MacGridSelectionResult: Equatable, Sendable {
    public var selectedIDs: Set<String>
    public var anchorID: String?

    public init(selectedIDs: Set<String>, anchorID: String?) {
        self.selectedIDs = selectedIDs
        self.anchorID = anchorID
    }
}

/// Shared pure geometry and selection state transitions for macOS gallery grids.
public enum MacGridSelection {
    public static func normalizedRect(from start: CGPoint, to current: CGPoint) -> CGRect {
        CGRect(
            x: min(start.x, current.x),
            y: min(start.y, current.y),
            width: abs(current.x - start.x),
            height: abs(current.y - start.y)
        )
    }

    public static func intersectingIDs(
        in rect: CGRect,
        itemFrames: [String: CGRect]
    ) -> Set<String> {
        guard !rect.isNull, rect.width > 0 || rect.height > 0 else { return [] }
        return Set(
            itemFrames.compactMap { id, frame in
                rect.intersects(frame) ? id : nil
            }
        )
    }

    public static func applyClick(
        id: String,
        visibleIDs: [String],
        currentSelection: Set<String>,
        anchorID: String?,
        modifier: MacGridSelectionModifier
    ) -> MacGridSelectionResult {
        guard visibleIDs.contains(id) else {
            return MacGridSelectionResult(selectedIDs: currentSelection, anchorID: anchorID)
        }
        var updatedSelection = currentSelection
        var updatedAnchor = anchorID
        switch modifier {
        case .none:
            updatedSelection = [id]
            updatedAnchor = id
        case .toggle:
            if updatedSelection.contains(id) {
                updatedSelection.remove(id)
            } else {
                updatedSelection.insert(id)
            }
            updatedAnchor = id
        case .range:
            if let anchor = anchorID,
               let anchorIndex = visibleIDs.firstIndex(of: anchor),
               let targetIndex = visibleIDs.firstIndex(of: id) {
                let low = min(anchorIndex, targetIndex)
                let high = max(anchorIndex, targetIndex)
                updatedSelection.formUnion(visibleIDs[low...high])
            } else {
                updatedSelection = [id]
                updatedAnchor = id
            }
        }
        return MacGridSelectionResult(selectedIDs: updatedSelection, anchorID: updatedAnchor)
    }

    public static func applyMarquee(
        intersectingIDs: Set<String>,
        baseSelection: Set<String>,
        visibleIDs: [String],
        modifier: MacGridSelectionModifier
    ) -> Set<String> {
        let visibleSet = Set(visibleIDs)
        let validIntersecting = intersectingIDs.intersection(visibleSet)
        let validBase = baseSelection.intersection(visibleSet)
        switch modifier {
        case .none:
            return validIntersecting
        case .toggle:
            return validBase.symmetricDifference(validIntersecting)
        case .range:
            return validBase.union(validIntersecting)
        }
    }

    public static func selectAll(
        visibleIDs: [String],
        anchorID: String?
    ) -> MacGridSelectionResult {
        let selected = Set(visibleIDs)
        let nextAnchor = anchorID.flatMap({ selected.contains($0) ? $0 : nil }) ?? visibleIDs.first
        return MacGridSelectionResult(selectedIDs: selected, anchorID: nextAnchor)
    }

    public static func prune(
        selection: Set<String>,
        anchorID: String?,
        visibleIDs: [String]
    ) -> MacGridSelectionResult {
        let visibleSet = Set(visibleIDs)
        let prunedSelection = selection.intersection(visibleSet)
        let prunedAnchor = anchorID.flatMap({ visibleSet.contains($0) ? $0 : nil })
        return MacGridSelectionResult(selectedIDs: prunedSelection, anchorID: prunedAnchor)
    }
}
