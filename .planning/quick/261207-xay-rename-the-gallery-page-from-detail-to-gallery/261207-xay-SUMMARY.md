---
quick_id: 261207-xay
status: complete
commits:
  - 69fcc8600
---

# Quick 261207-xay: rename the gallery page from "Detail" to "Gallery" across the code

The page that shows one gallery is now called Gallery in the code: names change, behavior does not.

## Changes

- Module `DetailFeature` -> `GalleryFeature` (folder, `Package.swift`, the dependencies of every module and test target),
  test target `DetailFeatureTests` -> `GalleryFeatureTests`, the FeatureTests plan and the library-validation script.
- Types and files: `DetailView` -> `GalleryView` (with its `+` extension files), `DetailReducer` -> `GalleryReducer`
  (with its extensions), `DetailLayout` -> `GalleryLayout`, and the search opened from the page,
  `DetailSearchReducer` / `DetailSearchView` -> `GallerySearchReducer` / `GallerySearchView`.
- The gallery path cases `.detail` / `.detailSearch` -> `.gallery` / `.gallerySearch`, the modal sheet's state and action
  `detail` -> `gallery`, the delegate actions `pushDetail` / `pushDetailSearch` -> `pushGallery` / `pushGallerySearch`,
  `StackState.detailID(forGID:)` -> `galleryID(forGID:)`, and the test classes, helpers and test names that spelled the
  page (`DetailReducer*Tests`, `DetailFavoriteStateTests`, `AppDownloadDetailRoutingTests`, `DetailNavigationTitleUITests`,
  `DetailRowSnapUITests`, ...). The snapshot providers and classes are renamed; their scenario ids are not.
- The accessibility identifier of the page: `AccessibilityIdentifiers.detailView = "detail_view"` -> `galleryView =
  "gallery_view"`. The app, the UI tests and the one hosted test read it from that one module; no script reads the value.
- Living docs: `.planning/codebase`, the scroll-edge inventory.

106 files moved with `git mv`, 165 files rewritten, by one deterministic script (an explicit name table, a few compound
rules for `Detail` before `Reducer`, `Search`, `Feature`, `Layout`, `View`, and rules for the bare `.detail` of the
gallery path and the sheet state). `Package.swift` lists and the imports keep their sorted order.

## Kept as they are

- `GalleryDetail` (the model of the fetched page) and every name containing it, `TagDetail`, `TagDetailView`,
  `LibraryDetailView` (the iPad split's detail column), the "Detail" menu item (`detailAction`, `detailButton`), and
  every localized key and value.
- The analytics vocabulary (`ErrorScreen.detail`, `.detailSearch`, `SearchSurface.detailSearch`), the capture route and
  screen ids (`detail`), the fixture asset kind `detail`, the live-check key `gallery.detail`.
- Snapshot scenario ids (`gallery-detail-*`, `detail-pages-*`) and the text a picture shows (the App Activity Logs
  fixture's category `DetailReducer`).
- Prose that says "Detail" for the screen in comments, UI test messages and surface names, and long descriptive test
  names (`aDetailStillLoadingWaits`), which name no symbol.

## Verification

- `FeatureTests` plan on an iPhone Air simulator (iOS 27.2), develop (`e07142e54`) against this branch: 2784 cases on both
  sides (2630 passed, 9 expected failures, 145 skipped) and the same count in every target; `DetailFeatureTests` 265 is
  `GalleryFeatureTests` 265. One case of the branch's first run, `DownloadContinuedSessionHeartbeatTests`, ran into the
  600 s test allowance with the host at a load average of 600 to 900 (its trivial neighbours took 67 to 120 s, as on the
  develop run); `DownloadsFeatureTests` rerun alone: 568 cases, 562 passed, 6 expected failures.
- `Scripts/lint/lint_check.py --cloned-packages`: every plan built (FeatureTests, UITests, UITests-iPad, AppshotCapture),
  no compiler warning, no SwiftLint violation.
- Snapshots (`GalleryDetailSnapshotTests`, `GalleryPagesSnapshotTests`, `GalleryPagesMoreSnapshotTests`, en-large,
  iPhone Air, both orientations and themes): recorded on develop, compared strictly on the branch: 80 pictures passed,
  4 not applicable, none changed, same keys.
- UI smoke on iPhone, one run, no retry: `DeepLinkSmokeUITests`, `DeepLinkEntryUITests`,
  `GalleryNavigationTitleUITests`, `GalleryRowSnapUITests`: 10 passed.
