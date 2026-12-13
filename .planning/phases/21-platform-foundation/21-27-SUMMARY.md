---
phase: 21-platform-foundation
plan: "27"
type: execute
subsystem: lint
tags: [swiftlint, boundary, agents, macos, visionos]
requires:
  - phase: 21-platform-foundation
    provides: a tree that passes both platform gates (21-26)
provides:
  - the uikit_boundary SwiftLint rule
  - Scripts/lint/test_uikit_boundary.py
  - the "Platform boundary" rule in AGENTS.md

affects: [21-29]
actuals:
  tokens: 2500
  tasks: 2
  commits: 1
key-files:
  created:
    - Scripts/lint/test_uikit_boundary.py
  modified:
    - .swiftlint.yml
    - AGENTS.md

key-decisions:
  - "The rule is the research's text unchanged: a broad UI-prefixed token with three named exceptions, an explicit AppKit type list, BackgroundTasks and BG task names, and the SwiftUI uiColor, uiImage, nsColor and nsImage initializers"
  - "The allow-list is path based, six entries with one comment each, and the test fails if a listed path disappears"

requirements-completed: [PLAT-03, PLAT-01]
coverage:
  - id: D1
    description: "uikit_boundary is an error-severity custom rule that fails a shared file importing UIKit, AppKit or BackgroundTasks, naming a UI-prefixed or listed AppKit type, or calling the SwiftUI platform-image and color initializers"
    requirement: PLAT-03
    verification:
      - kind: unit
        ref: "Scripts/lint/test_uikit_boundary.py: 9 tests pass; the whole Scripts/lint directory: 68 tests pass"
        status: pass
      - kind: other
        ref: "SwiftLint 0.65.1 over two probes (see Probe runs)"
        status: pass
    human_judgment: false
  - id: D2
    description: "A UIKit-only file planted in a shared module outside Platform makes the macOS and the visionOS gate fail (SC3)"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: ".capture/phase-21/21-27/probe-macos.txt and probe-visionos.txt (both exit 1, probe deleted)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The whole tree passes the rule: lint_check and both platform gates stay green"
    requirement: PLAT-01
    verification:
      - kind: other
        ref: "lint_check.py exit 0 with no UIKit Boundary finding (.capture/phase-21/21-27/lint.out); macOS and visionOS gates exit 0 (macos.out, visionos.out)"
        status: pass
    human_judgment: false
duration: long
completed: 2026-12-14
status: complete
---

# Phase 21 Plan 27: The uikit_boundary rule

**A direct UIKit or AppKit call in a shared module now fails the build of that module on every platform, the rule's regex and allow-list are pinned by a test, and AGENTS.md states the boundary.**

## Accomplishments

- `.swiftlint.yml`: `uikit_boundary` after `unchecked_subscript_index_access`, `severity: error`, comments, doc comments and strings excluded, six allow-list entries (Platform directories, `App/EhPandaApp.swift`, `ShareExtension`, `AppPackage/Tests`, `EhPandaUITests`, the three test-only modules), each with its comment. No `swiftlint:disable` is added anywhere.
- `Scripts/lint/test_uikit_boundary.py` (9 tests): reads the rule block with a line parser; 18 must-match and 14 must-not-match samples; the match kinds, the severity and the six entries; every literal path of the allow-list exists; a `Platform` directory is allowed and a file merely named like one is not.
- `AGENTS.md`: the "Platform boundary" paragraph under "Programming Instructions", after "Read SwiftLint rules".

## Probe runs (the rule, SwiftLint 0.65.1 from `AppPackage/Sources/AppTools`)

A scratch file with `import UIKit` and `UIColor.red` outside `Platform` gave two `UIKit Boundary Violation` errors (line 1 and line 3); the same file in `AppTools/Platform` gave none. Both probes were deleted (`git status` clean under `AppPackage/Sources`; output in `.capture/phase-21/21-27-probe.txt`).

## Build probe (SC3)

`AppPackage/Sources/AppTools/BoundaryBuildProbe.swift` (`import UIKit`, one public `UIColor` constant), outside any `Platform` directory, built with the gate for one scheme and deleted afterwards:

| Gate | Result |
|---|---|
| `--platform macos --scheme AppTools` | exit 1; names `UIKit Boundary Violation ... (uikit_boundary)` for the import and the constant, and the build fails (`probe-macos.txt`) |
| `--platform visionos --scheme AppTools` | exit 1; the same two `uikit_boundary` errors although UIKit exists there, so the rule run by the build plug-in is what fails it (`probe-visionos.txt`) |

## Verification

| Check | Result |
|---|---|
| `test_uikit_boundary.py` and every `Scripts/lint/test_*.py` | 9 and 68 tests pass |
| `lint_check.py` | exit 0, no `UIKit Boundary` finding (0 in `swiftlint.txt`) |
| macOS gate, default schemes | no finding, exit 0 |
| visionOS gate, default schemes | no finding, exit 0 |

## Task Commits

1. **Tasks 1 and 2: the rule, its test and the AGENTS.md text** - `baec084f8` (feat)

## Deviations from Plan

- One commit for both tasks: the rule cannot land without the AGENTS.md text it points to, and the rule's build proof runs on the final tree.
- The AppKit and UIKit twins and `CrashReporter` use `os(...)` conditions or sit in `Platform` directories, so the whole tree passed the rule at the first run; nothing was added to the allow-list.

## Issues Encountered

None.

## Next Phase Readiness

21-28 runs the advisory report over the committed tree.

## Self-Check: PASSED
