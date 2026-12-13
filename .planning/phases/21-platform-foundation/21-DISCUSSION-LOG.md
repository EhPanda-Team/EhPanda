# Phase 21: Platform Foundation - Discussion Log

> **Audit trail only.** Do not use as input to planning, research or execution.
> Decisions are captured in CONTEXT.md; this log preserves the alternatives considered.

**Date:** 2026-12-13
**Phase:** 21-platform-foundation
**Areas discussed:** Lowest supported macOS and visionOS, When the gate runs and whether it blocks, How strict the gate is, How "no new UIKit in shared modules" is enforced, What Mac and visionOS get behind the vocabulary now

---

## Lowest supported macOS and visionOS

| Option | Description | Selected |
|--------|-------------|----------|
| macOS 27 and visionOS 27 | Same as the iOS 27 floor; no availability branches; matches what the research compiled; Mac users still on macOS 26 cannot install | ✓ |
| macOS 26 and visionOS 26 | Wider reach; every 27-only SwiftUI API in shared code needs an `if #available` path on both; nothing compiled against the 26 SDKs | |
| macOS 26, visionOS 27 | Wider reach on Mac only; guard cost on Mac only | |

**Owner's choice:** macOS 27 and visionOS 27.
**Notes:** Recorded as D-01.

---

## When the gate runs and whether it blocks

| Option | Description | Selected |
|--------|-------------|----------|
| Every push, required check on `develop` and `main` | Same pattern as Test and Lint; shows on every PR through its head commit; one or two more runner slots per push | ✓ |
| `pull_request` only, required | Fewer runs; direct pushes to `develop` unchecked; first macOS job with a PR trigger | |
| Every push, advisory | No ruleset change; a red result can still be merged | |

**Owner's choice:** Every push, made a required check on `develop` and `main`.
**Notes:** The owner edits the rulesets. The plan must name the exact check name(s) to add. Recorded as D-04 and D-05.

---

## How strict the gate is

| Option | Description | Selected |
|--------|-------------|----------|
| Compiles | Quickest to green; platform-only warnings pile up unseen | |
| Compiles with zero warnings in repository code, build only | Same bar as the Lint gate; more work now on platforms that do not ship yet | ✓ |
| Zero warnings plus platform-neutral package unit tests on macOS | Also catches runtime differences in the vocabulary; longer job and a new macOS test plan now | |

**Owner's choice:** Zero warnings, build only (the recommendation).
**Notes:** Tests on macOS and visionOS stay with MAC-16 and VISION-07. Recorded as D-07.

---

## How "no new UIKit in shared modules" is enforced

| Option | Description | Selected |
|--------|-------------|----------|
| CI build gate only | Nothing new to maintain; a local iOS build does not see the break | |
| CI gate plus an AGENTS.md rule | Contributors are told to use the vocabulary; still caught only in CI | |
| CI gate plus AGENTS.md rule plus a SwiftLint custom rule (error) with a path allow-list | Fails in the local iOS build too, like the existing import-boundary rules; the allow-list is kept by path | ✓ |

**Owner's choice:** All three layers (the recommendation).
**Notes:** Recorded as D-08 and D-09.

---

## What Mac and visionOS get behind the vocabulary now

| Option | Description | Selected |
|--------|-------------|----------|
| Compile-only placeholders everywhere off iOS | Smallest change; placeholders can be mistaken for working code | |
| Real values where a direct equivalent exists, documented no-ops where the platform has nothing, window and scene work left to Phases 26 and 33 | Later phases inherit working clients for the simple cases; values run untested until those apps launch | ✓ |
| Full platform implementations of every client now | Least later work; pulls Phase 26 scope forward with no app to try it in | |

**Owner's choice:** The middle option (the recommendation).
**Notes:** iPhone and iPad stay unchanged. Recorded as D-11 to D-14.

---

## Decided after the owner's answers (no owner question)

Three follow-up points from writing the context were decided without the owner:

- **PRs from forks:** the gate also runs on `pull_request` for PRs whose head repository is a fork, so the required check can report on them; the plan picks the exact trigger shape and keeps the check name identical across both triggers. Recorded as D-17.
- **`[skip test]`:** the gate does not honor `[skip test]` or any commit-message skip; a required check must not be skippable by a message. Recorded as D-18.
- **Roadmap:** the roadmap is approved; STATE.md's status for Phase 21 reads "Ready to plan".

At planning (2026-12-13), the research's open points were decided without the owner:

- **Package products (research open question 1):** the `products` list stays; the iOS test targets link `VisualSnapshotSupport` and `CatalogTextSupport` as products and the gate never builds them. D-02's removal sentence is withdrawn. Recorded as D-19.
- **Dependency-update PRs (open question 2, part b):** option A, the job condition also accepts the head branch `update-dependencies`, so the approved `pull_request` run of that PR builds. D-17's wording updated. Recorded as D-20.
- **Same-named check runs (open question 2, part a):** one real PR is observed before the owner edits the rulesets; the check names are handed over only after it. Recorded as D-21.
- **Fonts, representables, `AppDelegate`, Translation on visionOS (open question 3):** neutral public APIs with the platform code in each module's `Platform/`, as the research proposes. Recorded as D-22.
- **macOS twin values of the system grays:** included, with a Wave 0 test on iOS that resolves every case against its UIKit constant in light and dark. Recorded as D-23.
- **`UITestSupport` (open question 4):** the UIKit code moves into `UITestSupport/Platform/` under `#if DEBUG && os(iOS)`, the call-site API stays with a non-iOS stub, and the idiom is read through `DeviceClient`. Recorded as D-24.
- **Wrapper modifiers versus call-site `#if`:** wrappers in `AppTools` with a `platform` prefix, `#if` only for single sites and `EditMode`; the scroll-edge policy text names the wrapper in the plan that adds it. Recorded as D-25.
- **One gate job or two, the job names, the script:** two jobs, `Build macOS` and `Build visionOS`, in `platforms.yml`, both running `Scripts/lint/platform_build_check.py`, which also proves each module in every plan. Recorded as D-26.
- **Still open, reported and not worked around:** the repository's setting for approving a first-time contributor's workflow run could not be read (HTTP 403 with a `hint: GitHub access to` line naming the repository); the hosted build time is unknown until the first run; `actionlint` is not installed on the planning machine.

---

## Planner's Discretion

- Shape and home of the neutral types; wrapper modifiers versus `#if os(...)` at call sites; one gate job or two; the exact fork-PR trigger shape within D-17; the lint rule's name and type list; per-SDK target settings; moving `ContinuedProcessingSession.subunitsPerUnit`; plan order and branch strategy (CONTEXT.md, Planner's Discretion).

## Deferred Ideas

- Unit tests on macOS and visionOS (MAC-16, VISION-07); final Mac and visionOS bundle identifiers (Phases 26/32, 33); Mac and visionOS looks (Phases 26, 27, 33); window and scene values (Phases 26, 33); the `WebView(WebPage)` spike (Phase 26); Sparkle (Phase 32); analytics and distribution channel values for the new platforms.
