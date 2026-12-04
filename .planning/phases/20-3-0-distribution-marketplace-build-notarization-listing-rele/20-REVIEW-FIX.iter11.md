---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T15:00:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 11
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 11)
**Iteration:** 11

**Summary:**
- Findings in scope: 2 (IN-01, IN-02, both Info)
- Fixed: 2
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 528 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). Against the code before the fix, 31 cases of
the nine new tests fail; with it they pass.

## Fixed Issues

### IN-01: A resource ID is checked to be a non-empty string, not to have the form of an ID

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 9e0dd988b
**Applied fix:** `resource_id` also requires `re.fullmatch(r"[A-Za-z0-9-]+", value)`, the form of the allow-list's path
segment, which every ID in the tests already has; `adp-id` keeps its stricter UUID check. Tests: `wait-build` refuses an
ID with a line break plus `forged=1`, an `=`, a space, a carriage return, a slash and a dot (exit 1, the message, empty
stdout), and still prints IDs of letters, digits and hyphens, a UUID and a numeric string; `ensure-version` refuses a
listed version whose ID has a line break and writes nothing.

### IN-02: Other parts of a listed resource are still read unchecked

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 9e0dd988b
**Applied fix:** `whats_new` reads the locale through `attributes_of` and refuses a localization without one ("lists a
localization of version ... without a locale. Nothing was written."). `submit` reads every state through
`attributes_of` and refuses a listed submission without a state (one with an unknown state could be a busy one, so it is
not skipped), and a busy submission without an ID is refused through `resource_id`. `upload`'s issue lists go through a
new `issue_entries`, which keeps only the entries that are objects and ignores a list that is not a list, in both the
FAILED message and the COMPLETE warnings. One test per site: a localization without attributes, with null attributes,
without a locale and not an object; a submission in the same four shapes; a busy submission without an ID; a FAILED
upload and a COMPLETE one with entries that are not objects (the real ones are still reported); an issue list that is
not a list. Each ends with exit code 1 (0 for COMPLETE), a clear message, no traceback and no write.
