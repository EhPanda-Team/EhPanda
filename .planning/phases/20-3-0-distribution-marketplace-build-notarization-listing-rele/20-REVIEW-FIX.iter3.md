---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-11-29T23:54:00+08:00
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 3
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-11-29
**Source review:** `20-REVIEW.iter3.md` (iteration 3)
**Iteration:** 3

**Summary:**
- Findings in scope: 3 (IN-01 to IN-03, all Info; every finding is in scope by owner decision)
- Fixed: 3
- Skipped: 0

The orchestrator made these fixes itself in the main checkout on `develop`, since each is a few lines. Every fix touches Python only. `cd actions-tool && python3 -m unittest discover -s tests -q` passes after each commit (417 tests before, 419 after). The new and changed tests were run against the code before the fixes: the message tests and the certificate test fail there, and the five-state test fails when `UNRESOLVED_ISSUES` is dropped from `SUBMITTED_STATES`.

## Fixed Issues

### IN-01: the "not known whether it was submitted" error runs two sentences together, and a second lost send does not say the outcome is unknown

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** ab44eb3b7
**Applied fix:** `send_submission` now says "The submit call failed (<cause>), and submission <id> is <state>, so it is not known whether it was submitted". A transient failure of the second send is caught and raised as an `AscError` that names both failures and says the outcome is not known. The tests pin both whole messages with anchored patterns.

### IN-02: the tests cover three of the five submitted states, and no test sends a 429 or 5xx to the submit PATCH

**Files modified:** `actions-tool/tests/test_asc.py`
**Commit:** baf5cf054
**Applied fix:** The went-through test runs over all five states, written out in the test so a state dropped from the client fails it. A new test answers the submit PATCH with 429, 500 and 503 and checks that the submission is read once, the PATCH is not resent, and `submit` succeeds when the read shows it submitted.

### IN-03: `certificate_failure` reads `verify_message` without a guard

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** eebbe36dd
**Applied fix:** The detail falls back from `verify_message` to `reason` to "no reason given" through `getattr`. A new test raises hand-built errors without `verify_message`, with and without a reason, and checks that each gets the certificate message at once.
