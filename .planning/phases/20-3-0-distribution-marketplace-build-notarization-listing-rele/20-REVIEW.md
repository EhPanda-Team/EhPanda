---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T14:23:15Z
depth: standard
iteration: 10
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

# Phase 20: Code Review Report (iteration 10)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

This iteration reviews `3f1ac0d1b`, which checks the ID of a version that `ensure-version` creates: `git diff 216822b92..HEAD`
over non-planning files, which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 9 moved to
`20-REVIEW.iter9.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

What I checked, and found correct:

- **`version_id_of` (`asc.py:712`).** It refuses an item that is not a dict and an `id` that is missing, empty or not a
  string, with the caller's message, and returns the ID otherwise. `reuse_version` and `adp_id` now call it with the
  message they had before, so their behavior and the tests that pin it are unchanged.
- **The create path (`asc.py:786-797`).** An answer that is not a dict (including the `None` of an empty 201 body) and
  a `data` that is missing, null or not an object fail with "holds no version". An ID that is missing, empty, null or
  not a string fails with "gives the version no ID". Both checks come before the stderr line and the print, so nothing
  reaches stdout. The `AscError` goes through `main`'s handler, so there is no traceback. The message tells the
  operator to check the version in App Store Connect and dispatch again. That is right: the version exists after a 201,
  and the next run finds it through `locate_version` and reuses it.
- **Tests.** `test_a_created_version_without_an_id_fails_clearly` covers eight answers: no body, `{}`, `data: null`,
  `data` as a list, and a missing, empty, null and numeric ID. Each checks the exit code, the message, that there is no
  traceback, no "Created version" line and an empty stdout, and that the calls stop at GET, GET, POST. Against the code
  before the fix all eight fail; after it they pass.
- **Runs.** `actions-tool`: 513 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known
  and unrelated).

## Info

### IN-01: The other IDs taken from App Store Connect's answers are still used unchecked

**File:** `actions-tool/asc.py:613`, `:620`, `:674`, `:824`, `:920`, `:934`
**Issue:** The fix closes the gap for a version's ID. Six other places take an `id` from an answer with `["id"]` and
use it as it is:

- the build upload (`upload_id`, `:613`) and its file (`file_id`, `:620`);
- the build `wait-build` prints (`:674`);
- each localization `whats-new` writes (`:824`);
- the open review submission `submit` reuses (`:920`) and the one it creates (`:934`).

A missing key ends in a `KeyError` traceback rather than a message. A null ID goes on as the text `None`, which the
allow-list's ID pattern accepts: the next call is sent to `.../None`, or, in `wait-build`, `None` is printed as the
build ID for the next step. A probe with a fake client confirmed that last case: `wait_build` printed `None` for a VALID
build listed with `"id": null`. Each case fails closed later, since no App Store Connect ID has that form, but with a
misleading error one step on. This is the class of iteration 8's IN-01 and of `3f1ac0d1b`.
**Fix:** Generalize the helper to any resource (`resource_id(item, problem)`), have `version_id_of`'s callers use it,
and take every ID above through it with a message naming the resource. Read `["data"]` of a created resource the same
way the version's create path now does. Add a test per call site for a missing and a null ID.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
