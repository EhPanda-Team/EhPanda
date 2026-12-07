---
quick_id: 261207-xay
type: quick
files_modified:
  - AppPackage/Package.swift
  - AppPackage/Sources/DetailFeature/** (moved to AppPackage/Sources/GalleryFeature/**)
  - AppPackage/Tests/DetailFeatureTests/** (moved to AppPackage/Tests/GalleryFeatureTests/**)
  - AppPackage/Sources/*/** and AppPackage/Tests/*/** (references only)
  - AppPackage/Tests/FeatureTests.xctestplan
  - EhPandaUITests/**
  - Scripts/ui-tests/class-durations.json
  - Scripts/visual/run-library-validation.py
  - UITests-iPad.xctestplan
  - .planning/codebase/*.md
---

# Quick 261207-xay: rename the gallery page from "Detail" to "Gallery" across the code

The page that shows one gallery is called Detail in the code (`DetailFeature`, `DetailView`, `DetailReducer`, ...) and
Gallery everywhere else. The names change; nothing else does.

## What changes

Every name in which "Detail" means the gallery page (the screen and its feature), by an explicit mapping table in
`rename.py` (kept with the work, re-runnable on a newer base):

- module `DetailFeature` -> `GalleryFeature`, test target `DetailFeatureTests` -> `GalleryFeatureTests`, their folders,
  `Package.swift`, the FeatureTests plan, the library-validation script;
- types and files `DetailView`, `DetailReducer`, `DetailLayout`, `DetailSearch*` (the search opened from the page,
  renamed with it: `GallerySearchReducer`, `GallerySearchView`) and their extension files;
- the gallery path cases `.detail` / `.detailSearch`, the sheet reducer's `detail` state and action, the delegate
  actions `pushDetail` / `pushDetailSearch`, test helpers, test classes, files and the test names that spell the type;
- UI test classes, the shard duration list, the iPad plan's skipped-test name;
- the accessibility identifier constant `detailView` and its value `detail_view` (both sides, one module, nothing
  outside the repository reads it);
- the living docs (`.planning/codebase`, the scroll-edge inventory); history records are not rewritten.

## What stays

- `GalleryDetail` (the model of the fetched page) and every name containing it, `TagDetail`, `TagDetailView`,
  `LibraryDetailView` (the iPad split's detail column), the user-facing "Detail" menu label, `detailAction` /
  `detailButton` (the "Detail" menu item), and every localized key and value.
- Anything on the wire or on disk: UserDefaults and `@Shared` keys, fixture file names, analytics vocabulary (screen and
  surface names such as `detail` and `detailSearch`), the capture route and screen ids (`detail`, `screenID`), the
  fixture asset kind `detail`.
- Snapshot scenario ids and the baseline file names derived from them (`gallery-detail-*`, `detail-pages-*`): the Swift
  classes and providers are renamed, the ids stay.

## Task 1: the mechanical rename

`rename.py` moves the files and folders with `git mv` and rewrites the text: a table of whole-word names, a few
compound rules (`Detail` before `Reducer`, `Search`, `Feature`, `Layout`, `View`), and per-file rules for the bare
`.detail` of the gallery path, the sheet state and the host reducers. Deny rules protect the kept categories. A
`--check` mode lists every name that still contains "detail", so the leftover list can be read, not assumed.
Commit 1 is the script's output alone.

## Task 2: manual fixes

Whatever the compiler, the leftover list or the tests show that the script did not get right. Commit 2.

## Task 3: docs

The living docs, the plan and the summary. Commit 3.

## Verify

- `AppPackage` tests of every touched test target (the FeatureTests plan) with the same counts as the base, all passing.
- The gallery page snapshot classes recorded on the base and compared on the branch: every picture identical.
- `Scripts/lint/lint_check.py --cloned-packages`: no warning, no violation.
- A grep for `DetailFeature`, `DetailView`, `DetailReducer` outside the kept categories and the history records.
- One UI test smoke run on iPhone of the classes that open the page.
