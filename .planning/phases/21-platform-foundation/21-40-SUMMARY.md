---
phase: 21-platform-foundation
plan: "40"
type: execute
subsystem: comments
tags: [comments, macOS, AGENTS.md, scroll-edge, T-21-68]
requires:
  - phase: 21-platform-foundation
    provides: macOS wording in the AppFeature, platform client and gate script comments (21-39)
provides:
  - AGENTS.md line 54 without the finished Phase 21 scroll-edge migration clause
  - feature module comments that say "macOS" for the platform
affects: [21-41]
actuals:
  tokens: 0
  tasks: 2
  commits: 2

key-files:
  modified:
    - AGENTS.md
    - AppPackage/Sources/GalleryFeature/GalleryView+HeaderSection.swift
    - AppPackage/Sources/GalleryFeature/GalleryView+Subviews.swift
    - AppPackage/Sources/HomeFeature/Platform/HomePaneSheet.swift
    - AppPackage/Sources/LiveTextTranslation/Platform/LiveTextPreviewDrawing+UIKit.swift
    - AppPackage/Sources/QuickSearchFeature/QuickSearchReducer.swift
    - AppPackage/Sources/SearchFeature/Platform/LeadingGalleryAnchor.swift
    - AppPackage/Sources/SettingFeature/MyTags/MyTagsView.swift
    - AppPackage/Sources/SettingFeature/Platform/ChallengeWebView.swift
    - AppPackage/Sources/SettingFeature/Platform/WebView.swift

key-decisions:
  - "Only the clause after the semicolon of AGENTS.md line 54 was removed; the rest of the owner's file is unchanged"
  - "The device-kind value \"Mac\" of ErrorInfoView.swift:23 stays (a value, not a comment)"
  - "Three comment lines that passed 120 columns with \"macOS\" were rewrapped inside their comment blocks"

requirements-completed: [PLAT-03, PLAT-02]
coverage:
  - id: D1
    description: "AGENTS.md no longer describes the scroll-edge migration as work in progress (T-21-68)"
    requirement: PLAT-03
    verification:
      - kind: other
        ref: "grep -c of the clause printed 1 before and 0 after; git diff --numstat 54bb9ce43 -- AGENTS.md prints 1, 1"
        status: pass
    human_judgment: false
  - id: D2
    description: "No source comment of the package, the app shell or the lint scripts says Mac alone (T-21-68)"
    requirement: PLAT-02
    verification:
      - kind: other
        ref: "git grep -nw Mac over AppPackage/Sources, Scripts/lint, App (ErrorInfoView.swift excluded) printed 11 lines before (exit 0) and nothing after (exit 1)"
        status: pass
      - kind: build
        ref: "iOS FeatureTests build-for-testing: TEST BUILD SUCCEEDED, 0 warnings in the log"
        status: pass
    human_judgment: false
completed: 2026-12-15
status: complete
---

# Phase 21 Plan 40: AGENTS.md scroll-edge clause and "macOS" in the feature module comments

## Outcome

Task 1 (commit `6726c46e7`): AGENTS.md line 54 lost "; the call sites move to it module by module in Phase 21"; one
line out, one line in against the phase head. Task 2 (commit `82b7d1d35`): eleven comment lines of nine feature files
now say "macOS" for the platform. Only comment lines changed (14 insertions, 13 deletions, the extra lines being three
rewraps).

## Verification

| Check | Result |
|---|---|
| `grep -c 'module by module in Phase 21' AGENTS.md`, before / after | 1 / 0 |
| `git diff --numstat 54bb9ce43 -- AGENTS.md` | `1  1  AGENTS.md` |
| `git grep -nw 'Mac'` over AppPackage/Sources, Scripts/lint, App, minus ErrorInfoView.swift, before | 11 lines (exit 0), as required |
| same after | no output, exit 1 |
| `python3 -m unittest discover -s Scripts/lint -p 'test_*.py'` | 158 tests OK, 0 failures |
| iOS `build-for-testing`, FeatureTests plan, `dd-ios` | `TEST BUILD SUCCEEDED`, 0 warnings in the log |
| `public_api_check.py --platform ios` after that build | 0 findings |
| edited lines | longest 120 columns, no em dash; non-comment diff lines: none |

The build ran under the shared-machine mutex (released by a trap) after a long wait for another project's hold;
68 GB were free before it.

The `git grep` at the head listed the 11 lines of the plan's facts; no line outside the nine files of the plan appeared.

## Shared modules

GalleryFeature, HomeFeature, LiveTextTranslation, QuickSearchFeature, SearchFeature and SettingFeature are shared with
macOS and visionOS (the Platform files build per platform), but only comments changed. No macOS or visionOS build ran
here; the phase verification builds them later.

## Deviations

1. Three comment lines (HomePaneSheet.swift, QuickSearchReducer.swift, WebView.swift) passed 120 columns with "macOS"
   and were rewrapped inside their comment blocks.
2. All ten files listed by the plan exist; none was missing.
