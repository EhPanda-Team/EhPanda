---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T14:00:00Z
depth: standard
iteration: 9
files_reviewed: 2
files_reviewed_list:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 20: Code Review Report (iteration 9)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** clean

## Summary

Iteration 8 (`20-REVIEW.iter8.md`) found one Info issue, IN-01, fixed in `e72b2c8a6` (`20-REVIEW-FIX.md`). This
iteration reviews that fix: `git diff f53826ed3..HEAD` over non-planning files, which is `actions-tool/asc.py` and
`actions-tool/tests/test_asc.py` only.

The reviewer is the verifying agent itself, working inline. I changed no source file.

What I checked, and found correct:

- **`reuse_version` (`asc.py:723-727`).** The ID check comes after the editable-state check, which writes nothing, and
  before the PATCH and the print, so a version without a usable ID makes no call and prints nothing. It refuses a
  missing ID, an empty one and one that is not a string, with the same message as `adp_id` (`asc.py:951`). Both callers
  get it: the lookup path and the path after a refused create (409). That path's `AscError` carries no status, which is
  right: the 409 has already been handled. An ID that is a string with other characters still fails closed, at the
  allow-list for a PATCH or at `identifier` in the next step.
- **Tests.** `test_ensure_version_refuses_a_listed_version_without_an_id` covers the three ID shapes for a version that
  is already right and one that needs a switch. It checks the exit code, the message, an empty stdout, and that only
  the one GET was sent. `test_a_refused_create_that_finds_a_version_without_an_id_fails_clearly` pins the call
  sequence GET, GET, POST, GET with no PATCH. Against the code before the fix the two tests fail in 7 cases; after it
  they pass.
- **Runs.** `actions-tool`: 512 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known
  and unrelated).

No finding.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
