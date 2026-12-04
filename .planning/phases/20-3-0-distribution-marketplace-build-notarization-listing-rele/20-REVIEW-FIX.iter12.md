---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T15:00:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 12
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 12)
**Iteration:** 12

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 530 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). With `asc.py` put back to the code before the
fix, the two new tests fail (a list or string `data`, a list `state` and the like end in `AttributeError`; an object
`state` ends in `TypeError`); with the fix they pass.

## Fixed Issues

### IN-01: Two reads of an answer's `data` still assume an object

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** eeda9524a
**Applied fix:** A new `data_of(answer)` returns the answer's `data` only when it is an object, and `attributes_of` now
returns an item's `attributes` only when it is an object (it used to return any non-empty value). `send_submission`
reads the re-read's state through them and takes it only if it is a string, so a malformed answer reaches its own
"not known whether it was submitted; check it in App Store Connect" error. `upload`'s poll reads its state the same way
and uses it only if it is an object, so a malformed answer counts as a poll without a state and the loop keeps
polling. Two tests: the submit re-read with `data` a list, `data` a string, `attributes` a list and `state` an object
(each ends in the "not known" message); the upload poll with the same kinds of shapes before a COMPLETE answer (it
polls twice and prints the upload ID). A top-level answer that is not an object was already refused by the client.
