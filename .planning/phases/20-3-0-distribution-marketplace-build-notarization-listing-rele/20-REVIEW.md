---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T15:00:00Z
depth: standard
iteration: 12
files_reviewed: 2
files_reviewed_list:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
findings:
  critical: 0
  warning: 0
  info: 1
  total: 1
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 12)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

This iteration reviews `9e0dd988b`, the fix of iteration 11's two findings: `git diff 374467592..HEAD` over non-planning
files, which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 11 moved to
`20-REVIEW.iter11.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Iteration 11's findings, against the fix:

- **IN-01 (the form of an ID), fixed.** `resource_id` (`asc.py:464`) now requires `[A-Za-z0-9-]+`, the allow-list's
  pattern for a path segment. I re-ran the forged-ID probe: `wait-build` on a VALID build listed with `b-1\nforged=1`
  now raises `AscError: App Store Connect lists build 164 of version 3.1.0 without an ID.` and prints nothing. The new
  tests cover a newline, `=`, a space, a carriage return, a slash and a dot for `wait-build`, a newline for
  `ensure-version`, and four valid forms (including a UUID and a numeric ID) that still print. The pattern fits the IDs
  App Store Connect gives (UUIDs; the app ID is numeric and does not go through this function), so no real ID is
  refused.
- **IN-02 (shape around the IDs), fixed at every site named.** `whats_new` reads the locale through `attributes_of` and
  refuses a localization without one, before anything is written. `submit` refuses a listed submission without a state
  (an unknown state could be a busy one, so it is not skipped), and a busy one without a usable ID, with a message that
  names the state. `issue_entries` skips entries that are not objects and an issue list that is not a list, for both the
  FAILED message and the COMPLETE warnings. I re-ran the three tracebacks of iteration 11: each is now an `AscError`
  with exit 1 and a message. The new tests cover missing, null, empty and non-object forms of each, with no traceback,
  empty stdout and the calls that stop; the upload tests check that Apple's real error text still shows when a junk
  entry sits beside it.
- **Regressions: none found.** The order of checks in `submit` (state of every listed submission first, then busy, then
  open) changes only the malformed case. `whats_new` keeps its refusal order for well-formed answers (length, then ID,
  then the missing-section list, all before the first write). The reuse and create paths of `ensure-version` are
  unchanged apart from the stricter ID.
- **Runs.** `actions-tool`: 528 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known
  and unrelated).

## Info

### IN-01: Two reads of an answer's `data` still assume an object

**File:** `actions-tool/asc.py:684`, `:924`
**Issue:** The fix reaches the sites iteration 11 named, and two neighbours of the same class remain. A probe confirmed
`send_submission` fails with an `AttributeError` traceback when `data` is a list, and reading `upload` shows the same for
its poll:

- `send_submission` (`:924`): after a lost submit call it reads `((client.request("GET", path) or {}).get("data") or
  {}).get("attributes")`. A re-read whose `data` is a list raises before the "outcome not known; check it in App Store
  Connect" message, which is the one the operator needs on this path.
- `upload` (`:684`): the poll reads `(payload.get("data") or {}).get("attributes")` the same way, and `.get("state")` on
  what it finds, so a `data` that is a list, or an `attributes` or `state` that is not an object, ends in a traceback
  after the file is already uploaded and marked.

Both are a malformed answer only; the cost is a traceback in place of a message. No existing site writes or sends
anything differently.
**Fix:** Read both through `attributes_of(...)` (or a small helper that returns `{}` unless the value is an object) so the
poll keeps polling and `send_submission` reaches its own "not known" error; add one test per site with a list `data`.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
