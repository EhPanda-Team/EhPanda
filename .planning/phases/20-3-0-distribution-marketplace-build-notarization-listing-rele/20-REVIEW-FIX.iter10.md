---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T14:40:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 10
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 10)
**Iteration:** 10

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 519 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). The six new tests cover every call site
and each pass against the fix.

## Fixed Issues

### IN-01: six other places took an `id` from App Store Connect's answer unchecked

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 04ae3a294
**Applied fix:** `version_id_of` became `resource_id(item, problem)`, which accepts only a non-empty string `id`, and a
new `created_resource(answer, problem)` reads the `data` object of a create's answer. Both are used at the build upload
and its file (`upload`), the build `wait-build` prints, each localization `whats-new` writes, and the open review
submission `submit` reuses or creates, as well as at the version call sites. Each message names the resource and says
nothing was uploaded, written or submitted. Six tests, one per call site, run a missing, null, empty and non-string ID
(plus a missing `data` for the created resources): each ends with exit code 1, the message, no traceback, an empty
stdout, no request path containing `None`, and no write after the refused read.
