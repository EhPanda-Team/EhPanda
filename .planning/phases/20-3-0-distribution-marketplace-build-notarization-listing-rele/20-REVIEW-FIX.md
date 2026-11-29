---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-11-30T00:02:00+08:00
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 4
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-11-30
**Source review:** `20-REVIEW.iter4.md` (iteration 4)
**Iteration:** 4

**Summary:**
- Findings in scope: 3 (IN-01 to IN-03, all Info; every finding is in scope by owner decision)
- Fixed: 3
- Skipped: 0

The orchestrator made these fixes itself in the main checkout on `develop`. Python only. `cd actions-tool && python3 -m unittest discover -s tests -q` passes after each commit (419 tests before, 420 after). Mutation checks on a scratch copy: catching `AscError` instead of `AscTransientError` around the second send fails the new refusal test, and dropping the `reason` fallback fails the certificate-detail test.

## Fixed Issues

### IN-01: no test pins that a refused second submit send surfaces as it is

**Files modified:** `actions-tool/tests/test_asc.py`
**Commit:** 229f5db61
**Applied fix:** A new test drops the first submit, reads `READY_FOR_REVIEW`, and answers the second send with 409 `ENTITY_STATE_INVALID`. It checks that the error is a plain `AscError` that names the status and code and does not claim the outcome is unknown.

### IN-02: the certificate test's "with a reason" case has no reason, and a hand-built error's own text is dropped

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** c3f753fce
**Applied fix:** The detail falls back from `verify_message` to `reason`, then to the error's own text when it has any, then to "no reason given". The test sets each attribute explicitly and pins the detail each of the four cases produces.

### IN-03: the unknown-state regex accepts either wording for every read

**Files modified:** `actions-tool/tests/test_asc.py`
**Commit:** 5be01acd6
**Applied fix:** Each read carries the wording it must produce, and the anchored pattern uses that wording alone.
