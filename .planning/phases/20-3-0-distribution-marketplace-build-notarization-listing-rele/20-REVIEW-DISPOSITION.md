---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
review: 20-REVIEW.md
updated: 2026-11-29
---

# Phase 20 Code Review Disposition

One row per finding in `20-REVIEW.md`. Every finding is blocking under the project's review bar (owner rule: only work with no open finding is accepted), so none is waived here. The orchestrator spot-checked WR-01, WR-03, WR-05 and WR-06 against the source on 2026-11-29; each holds.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| WR-01 | warning | open | announcement failure skips the PAL upload (`deploy.yml`) |
| WR-02 | warning | open | API key readable while `xcodebuild archive` runs dependency code |
| WR-03 | warning | open | `asc.py` transient network errors and non-JSON bodies escape |
| WR-04 | warning | open | `submit` null relationship crash; submits other items in an open submission |
| WR-05 | warning | open | `BlockedUsersReducer` (and `FirstLaunchReducer`, outside the list) break the `Feature` suffix rule |
| WR-06 | warning | open | impossible `workflow_dispatch` guard on `Deploy` (necessity) |
| IN-01 | info | open | stale workflow reference in `Config/Marketplace.xcconfig` |
| IN-02 | info | open | README Analytics section omits Sentry crash reports |
| IN-03 | info | open | `pal_publish.py` version regex accepts a trailing newline |
| IN-04 | info | open | JWT lifetime has no clock-skew margin |
| IN-05 | info | open | `check_build` join fails on a `None` build version |
