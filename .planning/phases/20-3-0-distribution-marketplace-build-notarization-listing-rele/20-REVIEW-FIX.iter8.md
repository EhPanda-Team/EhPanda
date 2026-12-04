---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T13:57:56Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.iter8.md
iteration: 8
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.iter8.md` (iteration 8)
**Iteration:** 8

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

The orchestrator fixed it in the main checkout on `develop` (owner decision 2026-12-04: fix it). Python only.
`cd actions-tool && python3 -m unittest discover -s tests -q`: 512 tests, 3 failures, all in `CertificateFailureTests`
(the local SSL environment, known and unrelated). The two new tests fail against the code before the fix (7 failing
cases) and pass after it.

## Fixed Issues

### IN-01: `reuse_version` prints `None` for a listed version without an ID

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 346d7e199
**Applied fix:** `reuse_version` refuses an item whose `id` is not a non-empty string, with the message `adp_id` uses
("App Store Connect lists iOS version ... without an ID."), after the editable-state check and before any PATCH or
print; a comment says why. Two `ensure-version` tests: a version found by the lookup with the ID missing, empty or not
a string, both when it is already right and when it would need a switch (one GET, no PATCH, nothing on stdout), and a
version found only after a refused create (GET, GET, POST, GET, then the same refusal).
