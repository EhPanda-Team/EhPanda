---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-11-30T00:10:00+08:00
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 5
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-11-30
**Source review:** `20-REVIEW.iter5.md` (iteration 5)
**Iteration:** 5

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

The orchestrator fixed it in the main checkout on `develop`. Python only. `cd actions-tool && python3 -m unittest discover -s tests -q` passes (420 tests). The new test case fails against the code before the fix.

## Fixed Issues

### IN-01: a host-mismatch certificate message ends in `.).`

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** c8fb9a36d
**Applied fix:** The detail drops its own trailing period before it goes into the parentheses, and a comment says why. The detail test gains a case with OpenSSL's host-mismatch wording, ending in a period, and pins the result.
