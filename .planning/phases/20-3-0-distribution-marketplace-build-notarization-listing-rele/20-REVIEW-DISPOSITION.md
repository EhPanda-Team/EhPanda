---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
review: 20-REVIEW.md (latest iteration); earlier iterations in 20-REVIEW.iterN.md
updated: 2026-12-04
---

# Phase 20 Code Review Disposition

One row per finding of each review iteration. Every finding is blocking under the project's review bar (owner rule: only work with no open finding is accepted), so none is waived here. Every finding is fixed (owner decision 2026-11-29: fix every finding before verification; for iteration 8, owner decision 2026-12-04).

## Iteration 1 (`20-REVIEW.iter1.md`, fixes in `20-REVIEW-FIX.iter1.md`)

The orchestrator spot-checked WR-01, WR-03, WR-05 and WR-06 against the source on 2026-11-29; each holds.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| WR-01 | warning | fixed (d12498c57) | announcement failure skips the PAL upload (`deploy.yml`) |
| WR-02 | warning | fixed (7aa04c555) | API key readable while `xcodebuild archive` runs dependency code |
| WR-03 | warning | fixed (98bed7d87) | `asc.py` transient network errors and non-JSON bodies escape |
| WR-04 | warning | fixed (772b6a18f) | `submit` null relationship crash; submits other items in an open submission |
| WR-05 | warning | fixed (6578f6d53, 350675801); superseded 2026-11-30 | `BlockedUsersReducer` (and `FirstLaunchReducer`, outside the list) break the `Feature` suffix rule. The owner reversed the rule on 2026-11-30: reducers take the `Reducer` suffix, and every `*Feature` reducer was renamed to `*Reducer` |
| WR-06 | warning | fixed (5e81b22b9) | impossible `workflow_dispatch` guard on `Deploy` (necessity) |
| IN-01 | info | fixed (fdbd1582b) | stale workflow reference in `Config/Marketplace.xcconfig` |
| IN-02 | info | fixed (aac1fdc3e) | README Analytics section omits Sentry crash reports |
| IN-03 | info | fixed (2b5c6c721) | `pal_publish.py` version regex accepts a trailing newline |
| IN-04 | info | fixed (010748994) | JWT lifetime has no clock-skew margin |
| IN-05 | info | fixed (12cc15c41) | `check_build` join fails on a `None` build version |

## Iteration 2 (`20-REVIEW.iter2.md`, fixes in `20-REVIEW-FIX.iter2.md`)

The orchestrator accepted the fixer's three judgment calls on 2026-11-30: the read-only `GET /v1/reviewSubmissions/{id}` joins the allow list for the re-read; any transient failure of the submit PATCH (lost connection, 429, 5xx) triggers the re-read, which treats `WAITING_FOR_REVIEW`, `IN_REVIEW`, `UNRESOLVED_ISSUES`, `COMPLETING` and `COMPLETE` as submitted and raises on any other state; and the certificate rule covers upload parts too.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (19600e18e) | test-only `APPLE_TOKEN_MAXIMUM`; skew test could not fail |
| IN-02 | info | fixed (1008d7f88) | `submit` refusal did not name its cause or the items |
| IN-03 | info | fixed (741b2dab7, 0cff995f6) | idempotent post-upload PATCH calls were never retried |
| IN-04 | info | fixed (7592c0a02) | certificate verification failures were retried as transient |

## Iteration 3 (`20-REVIEW.iter3.md`, fixes in `20-REVIEW-FIX.iter3.md`)

The reviewer confirmed that all four iteration-2 fixes hold (it ran the token test with a lifetime of 1081 and saw it fail).

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (33870f333) | lost-submit error ran two sentences together; a second loss did not say the outcome is unknown |
| IN-02 | info | fixed (cfdbdcecf) | tests covered 3 of 5 submitted states and no 429 or 5xx on the submit PATCH |
| IN-03 | info | fixed (99f15993c) | `certificate_failure` read `verify_message` unguarded |

## Iteration 4 (`20-REVIEW.iter4.md`, fixes in `20-REVIEW-FIX.iter4.md`)

The reviewer found the iteration-3 code correct; all three findings are about tests that did not pin what they claimed.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (b014cea56) | no test that a refused second submit send surfaces as it is |
| IN-02 | info | fixed (c035fd76f) | certificate "with a reason" case had no reason; an error's own text was dropped |
| IN-03 | info | fixed (d01302de0) | unknown-state regex not tied to the read that produced it |

## Iteration 5 (`20-REVIEW.iter5.md`, fixes in `20-REVIEW-FIX.iter5.md`)

The reviewer confirmed the iteration-4 fixes against real OpenSSL errors from live handshakes (expired, wrong host, untrusted root).

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (c8fb9a36d) | a host-mismatch certificate message ended in `.).` |

## Iteration 6 (`20-REVIEW.iter6.md`)

Clean: no findings. The review of the phase is closed with every finding of every iteration fixed.

## Iteration 7 (`20-REVIEW.iter7.md`)

Clean: no findings. It reviews the changes after iteration 6 (the ADP lookup, the consent crash-report sentence, the
`Reducer` rename and plan 20-15). Iteration 6 moved to `20-REVIEW.iter6.md`.

## Iteration 8 (`20-REVIEW.iter8.md`, fixes in `20-REVIEW-FIX.iter8.md`)

It reviews the changes after iteration 7: the fixes made during UAT and the 3.1.0 release. Iteration 7 moved to
`20-REVIEW.iter7.md`. The run that found IN-01 stopped there for a decision; the owner chose to fix it (2026-12-04).

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (346d7e199) | `reuse_version` prints `None` for a listed version without an ID (`asc.py:723`) |

## Iteration 9 (`20-REVIEW.iter9.md`)

Clean: no findings. It reviews the IN-01 fix of iteration 8 (`346d7e199`). Iteration 8 moved to `20-REVIEW.iter8.md`.

## Iteration 10 (`20-REVIEW.iter10.md`, fixes in `20-REVIEW-FIX.iter10.md`)

It reviews `18315af66`, which checks the ID of a version that `ensure-version` creates. Iteration 9 moved to
`20-REVIEW.iter9.md`; iteration 8's fix report moved to `20-REVIEW-FIX.iter8.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (04ae3a294) | six other places in `actions-tool/asc.py` took an `id` from an App Store Connect answer unchecked |

## Iteration 11 (`20-REVIEW.iter11.md`, fixes in `20-REVIEW-FIX.iter11.md`)

A full review of everything the phase changed (86 files), not only the delta, because the earlier iterations ran on a
different model than the project's settings. It also checks `18315af66` and `04ae3a294`, which hold. Iteration 10 moved
to `20-REVIEW.iter10.md`; its fix report moved to `20-REVIEW-FIX.iter10.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (9e0dd988b) | `resource_id` accepts any non-empty string, so an ID with a newline reaches `$GITHUB_OUTPUT` (`actions-tool/asc.py:464`) |
| IN-02 | info | fixed (9e0dd988b) | a listed resource's `attributes`, and an upload's error and warning entries, are read unchecked in `whats_new`, `submit` and `describe_upload_issues` |

## Iteration 12 (`20-REVIEW.iter12.md`, fixes in `20-REVIEW-FIX.iter12.md`)

It reviews the iteration 11 fix (`9e0dd988b`): both findings are closed and the probes that showed them now give a
message, with no regression found. Iteration 11 moved to `20-REVIEW.iter11.md`; its fix report moved to
`20-REVIEW-FIX.iter11.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (eeda9524a) | `send_submission`'s re-read (`actions-tool/asc.py:924`) and `upload`'s poll (`:684`) still assume `data` is an object |

## Iteration 13 (`20-REVIEW.iter13.md`, fixes in `20-REVIEW-FIX.iter13.md`)

It reviews the iteration 12 fix (`eeda9524a`): the finding is closed, the list-data probes now give a message, and every
caller of the stricter `attributes_of` still behaves. Iteration 12 moved to `20-REVIEW.iter12.md`; its fix report moved
to `20-REVIEW-FIX.iter12.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (bb3fbcf2b) | `upload` (`actions-tool/asc.py:665`), `item_version_id` (`:890`) and the `links` reads (`:372`, `:973`) still assume objects |

## Iteration 14 (`20-REVIEW.iter14.md`, fixes in `20-REVIEW-FIX.iter14.md`)

It reviews the iteration 13 sweep (`bb3fbcf2b`): the finding is closed, no well-formed answer behaves differently, and the
probes give a message. Two forms the sweep test cannot see remain. Iteration 13 moved to `20-REVIEW.iter13.md`; its fix
report moved to `20-REVIEW-FIX.iter13.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (8a9eafd38) | a version state that is a list or an object is unhashable in `reuse_version` (`actions-tool/asc.py:786`) |
| IN-02 | info | fixed (8a9eafd38) | `urlsplit` of a malformed `links.next` or upload URL raises `ValueError` (`:356`, `:561`) |

## Iteration 15 (`20-REVIEW.iter15.md`, fixes in `20-REVIEW-FIX.iter15.md`)

It reviews the iteration 14 fix (`8a9eafd38`): both findings are closed and no well-formed answer behaves differently.
Iteration 14 moved to `20-REVIEW.iter14.md`; its fix report moved to `20-REVIEW-FIX.iter14.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (f58d3958e) | `send_part` raises `UnicodeEncodeError` for a non-ASCII upload URL or a non-Latin-1 header that `upload_parts` accepts (`actions-tool/asc.py:387`) |

## Iteration 16 (`20-REVIEW.iter16.md`, fixes in `20-REVIEW-FIX.md`)

It reviews the iteration 15 fix (`f58d3958e`): the finding is closed and no well-formed answer behaves differently.
Iteration 15 moved to `20-REVIEW.iter15.md`; its fix report moved to `20-REVIEW-FIX.iter15.md`.

| ID | Severity | Disposition | Note |
|---|---|---|---|
| IN-01 | info | fixed (13a0c8d37) | a malformed `ASC_BASE_URL`, an unwritable `ASC_CALL_RECORD` and a missing `openssl` end in a traceback (`actions-tool/asc.py:268`, `:279`, `:245`); not reachable in a release run |

## Iteration 17 (`20-REVIEW.md`)

Clean: no findings. It reviews the iteration 16 fix (`13a0c8d37`): each operator-input case now ends with a message that
names the input, the last-resort catch in `main` covers only `OSError` and `UnicodeError`, and the duration bounds accept
every value the workflows pass. Iteration 16 moved to `20-REVIEW.iter16.md`; its fix report stays in `20-REVIEW-FIX.md`.
