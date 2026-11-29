---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
review: 20-REVIEW.md
updated: 2026-11-30
---

# Phase 20 Code Review Disposition

One row per finding in `20-REVIEW.md`. Every finding is blocking under the project's review bar (owner rule: only work with no open finding is accepted), so none is waived here. All eleven are fixed (owner decision 2026-11-29: fix every finding before verification); see 20-REVIEW-FIX.md. The orchestrator spot-checked WR-01, WR-03, WR-05 and WR-06 against the source on 2026-11-29; each holds.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| WR-01 | warning | fixed (d13d985cb) | announcement failure skips the PAL upload (`deploy.yml`) |
| WR-02 | warning | fixed (b0986f131) | API key readable while `xcodebuild archive` runs dependency code |
| WR-03 | warning | fixed (6a81374c2) | `asc.py` transient network errors and non-JSON bodies escape |
| WR-04 | warning | fixed (725230a6f) | `submit` null relationship crash; submits other items in an open submission |
| WR-05 | warning | fixed (c4bbd963e, da1b3d773) | `BlockedUsersReducer` (and `FirstLaunchReducer`, outside the list) break the `Feature` suffix rule |
| WR-06 | warning | fixed (978627d78) | impossible `workflow_dispatch` guard on `Deploy` (necessity) |
| IN-01 | info | fixed (a9e2ed753) | stale workflow reference in `Config/Marketplace.xcconfig` |
| IN-02 | info | fixed (3430dc03c) | README Analytics section omits Sentry crash reports |
| IN-03 | info | fixed (10120c317) | `pal_publish.py` version regex accepts a trailing newline |
| IN-04 | info | fixed (a83606fb7) | JWT lifetime has no clock-skew margin |
| IN-05 | info | fixed (5b2ad469f) | `check_build` join fails on a `None` build version |
