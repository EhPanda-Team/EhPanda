---
phase: 28-selecting-several-galleries
plan: "01"
subsystem: gallery-lists
tags: [selection, favorites, ios, ipados, accessibility]

requires: []
provides:
  - "GallerySelection value type for tracking active selection state and ordered gallery IDs"
  - "Select mode entry on Favorites via the overflow menu and a gallery's press-and-hold context menu"
  - "Selection badges, highlight rings, count title, and compact Library search-field handling in GalleryList and GalleryGridTile"
  - "Select accessibility actions on Favorites cells and initial selection unit and hosted view tests"
affects: [28-03, 28-04, 28-05, 28-08, 28-09, 28-10]

key-files:
  created:
    - AppPackage/Sources/AppTools/GallerySelection.swift
    - AppPackage/Sources/GalleryListComponents/Selection/GalleryListSelection.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectGalleriesMenuSection.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionBadge.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionListTop.swift
    - AppPackage/Sources/GalleryListComponents/Selection/SelectionSearchable.swift
    - AppPackage/Tests/AppToolsTests/GallerySelectionTests.swift
    - AppPackage/Tests/FavoritesFeatureTests/FavoritesSelectionTests.swift
  modified:
    - AppPackage/Package.swift
    - AppPackage/Sources/AppComponents/LibraryNavigationTitle.swift
    - AppPackage/Sources/AutomationIdentifiers/AccessibilityIdentifiers.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesReducer.swift
    - AppPackage/Sources/FavoritesFeature/FavoritesView.swift
    - AppPackage/Sources/GalleryListComponents/Cells/GalleryDetailCell.swift
    - AppPackage/Sources/GalleryListComponents/Cells/GalleryThumbnailCell.swift
    - AppPackage/Sources/GalleryListComponents/GalleryGridTile.swift
    - AppPackage/Sources/GalleryListComponents/GalleryList.swift
    - AppPackage/Tests/AppToolsTests/ReduceMotionGatingSourceTests.swift
    - AppPackage/Tests/HostedViewTests/GalleryListFavoritesAccessibilityTests.swift
    - AppPackage/Tests/HostedViewTests/GallerySelectionCellTests.swift

requirements-completed: [SELECT-01, SELECT-02, SELECT-07]

completed: 2026-12-31
status: complete
---

# Phase 28 Plan 01: Shared Selection Model and Favorites Select Mode Summary

**Added the shared `GallerySelection` model, Favorites overflow and press-and-hold Select entry points, list and grid selection badges and rings without layout shift, and compact Library search handling on iPhone and iPad.**

## Commits Delivered

- `a24ee28ce`: `feat(28-01): select galleries on Favorites`
- `078967651`: `feat(28-01): add Select to a gallery's press-and-hold menu`

## Notes

- Plan `28-10` followed immediately to refine the shared selection bar, one-line action toolbar, iPad tab bar visibility, and two-column iPhone grid rule.
- All requirements (`SELECT-01`, `SELECT-02`, `SELECT-07`) and downstream verification gates are recorded in `28-VERIFICATION.md` and `28-VALIDATION.md`.
