---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T15:20:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 14
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 14)
**Iteration:** 14

**Summary:**
- Findings in scope: 2 (IN-01, IN-02, both Info)
- Fixed: 2
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 539 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). With `asc.py` put back to the code before the
fix, the three new tests and the added URL case of the existing one fail (9 cases: `TypeError: unhashable type` for a
list and an object state, a wrong message for a number and `true`, `ValueError: Invalid IPv6 URL` at both URL sites);
with the fix they pass.

## Fixed Issues

### IN-01: A version's state that is a list or an object ends in a `TypeError`

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 8a9eafd38
**Applied fix:** `reuse_version` takes `appVersionState`, else `appStoreState`, only when it is a non-empty string, as
`submit` and `send_submission` do; any other value is no state, and the version is refused with "cannot take a new
build" before any write. A number or `true` used to print as the state ("is 7"); it now reads as no state. The test runs
a list, an object, a number, `null` and `true`.

**Sweep of the class.** Every use of a value from an answer with `in`, a set, a dict key or a hash was checked:
`EDITABLE_VERSION_STATES` (a set; now fed a string or `None`), `SUBMITTED_STATES` (the state is a string there),
`BUSY_SUBMISSION_STATES` and `OPEN_SUBMISSION_STATE` (a list and a string; `submit` already refuses a state that is not a
string before the test), `("INVALID", "FAILED")` and `(None, wanted)` (tuples compare by equality and never hash), the
build numbers (filtered to strings before `sorted` and `isdigit`), and the locale (a string before
`localized_value` and the `missing` list). No answer value is a dict key or a set member anywhere else.

### IN-02: A malformed URL string raises `ValueError` where a message is expected

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 8a9eafd38
**Applied fix:** `link_target` catches the `ValueError` of `urlsplit` and treats the link like a link to somewhere else
("next-page link goes to somewhere else ... it was not followed"), and catches one from reading the query. `check_part_url`
catches it and raises "An upload operation's URL is not a valid URL. Nothing was uploaded.", which does not repeat the
URL, since its query holds the signature. Its existing check of the port is kept. These are the only places that parse a
URL taken from an answer (`send_part` parses a URL `check_part_url` has already passed; the API base URL is configuration).
Tests: `https://[bad/x` and two other malformed links in a listing (nothing created, two reads), the same string as an
upload operation's URL (nothing sent to storage, no signature in the output), and the string added to the table of
`check_part_url`.
