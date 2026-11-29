---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-30T00:00:00Z
depth: standard
iteration: 3
files_reviewed: 2
files_reviewed_list:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
findings:
  critical: 0
  warning: 0
  info: 3
  total: 3
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 3)

**Reviewed:** 2026-11-30
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

I reviewed `git diff 9eef3b021..HEAD` for `actions-tool/asc.py` and `actions-tool/tests/test_asc.py`, read the changed code in the context of `request()`, `send_part()`, `Tolerance`, `submit()` and the allow-list, and read `CLAUDE.md` and `AGENTS.local.md`. `cd actions-tool && python3 -m unittest discover -s tests -q` passes (417 tests). I changed no source file. The three orchestrator-accepted judgment calls (read-only `GET /v1/reviewSubmissions/{id}` on the allow-list, any transient failure of the submit PATCH triggering the re-read, the certificate rule covering upload parts) are treated as settled, and their implementation is correct.

What I checked against the brief:

- **IN-01 (token lifetime).** I ran the new test with `TOKEN_LIFETIME = 1081`: it fails at skew 120 (`1201 not less than or equal to 1200`), and it passes at 1080. It builds a real token through `make_token` and reads its `exp` claim, so it is a true limit test and no test-only constant is left in production code. Fixed correctly.
- **IN-02 (refusal message).** `foreign_items` names the cause and the item IDs for items of another version, unreadable items (no linkage, no relationships, a non-dict item, another kind) and a list that goes on (`links.next`). `submit` raises before any POST or PATCH; the seven-shape test asserts that no non-GET call reaches the fake and that the wrong cause is absent from the message. A `links.next` with only this version's items refuses with the "more items" phrase, and an empty first page with a `next` link refuses too. Correct.
- **IN-03 (retries).** `resend_after_loss` is true only for a GET, or a PATCH marked `repeatable=True`. A POST is never resent, an unmarked PATCH is never resent, and a marked PATCH is resent only on a transport error (5 s, 10 s backoff, three sends), not after a 429 or a 5xx. Only `whats_new` and `attach_build` pass `repeatable=True`. `send_submission` re-reads after `AscTransientError`, counts the five listed states as submitted, resends once only for `READY_FOR_REVIEW` (the resend is an unmarked PATCH, so a second loss is final), and raises for any other state, including a missing state or a missing `attributes`. Correct.
- **IN-04 (certificates).** `untrusted_certificate` finds an `ssl.SSLCertVerificationError` bare or as the `reason` of a `URLError`, and `request()` checks it before the resend decision, so no sleep and no second send happen. The error is a plain `AscError`, so `Tolerance` re-raises it at once and it never counts toward the poll tolerance. `send_part` fails at once too, records status 0, and keeps the signed query out of the message. Other lost connections (reset, timeout, `SSLEOFError`) stay `AscTransientError`. The tests run against a real self-signed HTTPS server. Correct.

The three items below are small and none affects a release.

## Info

### IN-01: The unknown-outcome message of `send_submission` runs two sentences together, and a lost second send does not say the outcome is unknown

**File:** `actions-tool/asc.py:728-730`, `:732`
**Issue:** The error is built as `f"{lost} Submission {submission_id} is {state ...}, so it is not known whether it was submitted; ..."`. `lost` is an `AscTransientError` whose text has no closing punctuation (`PATCH /v1/reviewSubmissions/s-1 failed: timed out`, or `... returned 503: no details`). The operator therefore reads `PATCH /v1/reviewSubmissions/s-1 failed: timed out Submission s-1 is CANCELING, so it is not known whether ...`, with the cause and the next sentence fused. The test pins only the phrase `not known whether it was submitted`, so nothing catches the missing separator. Separately, when the call is sent once more at line 732 and that send is also lost, the raw `AscTransientError` propagates with only `PATCH ... failed: ...`. After that second loss the submission may well have gone through, exactly the case the other branch spells out, yet this message does not say so.
**Fix:** Put a separator between the two parts and say the same thing on the second loss:
```python
raise AscError(f"{lost}. Submission {submission_id} is {state or 'in a state that was not given'}, so it is "
               f"not known whether it was submitted; check it in App Store Connect.")
...
try:
    client.request("PATCH", path, body=body)
except AscTransientError as error:
    raise AscError(f"{error}. The call was sent twice and neither answer arrived, so it is not known whether "
                   f"submission {submission_id} was submitted; check it in App Store Connect.") from None
```
and assert the full sentence in the tests, including the separator.

### IN-02: The tests pin three of the five submitted states and never drive the re-read from a 429 or a 5xx

**File:** `actions-tool/tests/test_asc.py:827-837`, `actions-tool/asc.py:127`
**Issue:** `test_a_submit_that_lost_its_answer_but_went_through_is_not_sent_again` loops over `WAITING_FOR_REVIEW`, `IN_REVIEW` and `COMPLETE`. `SUBMITTED_STATES` also holds `UNRESOLVED_ISSUES` and `COMPLETING`. I removed `UNRESOLVED_ISSUES` from the set in a throwaway script and ran all six `submit` transport tests: they still pass. A regression that drops either state would turn a submitted release into a "not known whether it was submitted" failure, or, worse, into a second PATCH of a submission that is already in review, and no test would notice. In the same way, the settled rule that a 429 or a 5xx on the submit PATCH also triggers the re-read has no test: every re-read test scripts `"drop"`, and the only answered refusal tested is a 409, which must not re-read. If `send_submission` caught a narrower error than `AscTransientError`, or `request()` raised a plain `AscError` for 5xx, the suite would still pass.
**Fix:** Loop over every state in `asc.SUBMITTED_STATES` (or the five literals) in the "went through" test, and add a subtest over `(429, b"{}")` and `(503, b"{}")` in place of `"drop"` that expects the re-read and, for `READY_FOR_REVIEW`, one more PATCH.

### IN-03: `certificate_failure` reads `verify_message` without a guard

**File:** `actions-tool/asc.py:154-159`, `actions-tool/tests/test_asc.py:667-668`
**Issue:** `error.verify_message` exists only on an `ssl.SSLCertVerificationError` that OpenSSL raised. A hand-built one, which is what `ssl.CertificateError` / `match_hostname`-style code and the test's own `ssl.SSLCertVerificationError(1, "...")` produce, has no such attribute: on Python 3.10 `hasattr(ssl.SSLCertVerificationError(1, "x"), "verify_message")` is `False`. The new test has to set `failure.verify_message = ...` by hand to get past this, which shows the dependency. In the real client path OpenSSL always sets it, so this does not fail today, but if a different code path raised the same class, the clear "certificate could not be verified" error would turn into an `AttributeError` traceback at the moment of the failure it is meant to explain.
**Fix:** `getattr(error, "verify_message", None) or error.reason or 'no reason given'`, and drop the manual attribute from the test's bare case (or keep one subtest without it to pin the fallback).

---

_Reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
