---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-30T00:00:00Z
depth: standard
iteration: 5
files_reviewed: 2
files_reviewed_list:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
findings:
  critical: 0
  warning: 0
  info: 1
  total: 1
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 5)

**Reviewed:** 2026-11-30
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

I reviewed `git diff 852c804ee..HEAD -- actions-tool/` (commits 229f5db61, c3f753fce and 5be01acd6: two files, 40 insertions, 9 deletions) in the context of `request()`, `send_part()`, `send_submission()` and `submit()`, and read `CLAUDE.md` and `AGENTS.local.md`. `cd actions-tool && python3 -m unittest discover -s tests -q` passes (420 tests, 83 s). I changed no source file. The judgment calls in `20-REVIEW-DISPOSITION.md` are treated as settled.

What I checked against the brief, and found correct:

- **`certificate_failure` detail chain.** For a real OpenSSL error `verify_message` is always set, so the chain stops at its first term and `str(error)` (97 characters for a self-signed certificate, with the `[SSL: CERTIFICATE_VERIFY_FAILED]` prefix and `(_ssl.c:1017)` suffix) is never used. I ran the function against real errors from a live TLS handshake (expired, wrong host, untrusted root). Each produced a sensible message ("certificate has expired", "self-signed certificate in certificate chain"), and each error arrived wrapped in a `URLError`, which `untrusted_certificate` unwraps. The own-text step is reached only by an error made by hand: `str()` of a hand-built `ssl.SSLCertVerificationError(1, "x")` is `x`, and `str()` of a bare one is `()`, which the `if error.args` guard catches (verified on Python 3.10.20). The comment above the chain says what each fallback is for. One cosmetic defect in what real errors print is IN-01.
- **The detail test.** Each of the four cases sets exactly the attributes it names: `verify_message` outranks a `reason` set beside it, `reason` outranks the error's text, the text outranks "no reason given", and a bare error gets "no reason given". Dropping the `error.args` guard would turn the last case into "(())" and fail it, and the assertion `certificate could not be verified {detail}.` pins the parenthesis format. The wrapped-versus-bare path is covered by the older `test_the_error_comes_the_same_whether_urllib_wraps_the_failure_or_not`.
- **The second-submit refusal test.** The script is drop, `READY_FOR_REVIEW` read, then a 409 with a code and a title. It asserts the last three calls (PATCH, read, PATCH), that the error is not an `AscTransientError`, that it names `409` and `ENTITY_STATE_INVALID`, and that it does not carry the "not known whether" wording of the other two errors. Widening the `except` at `asc.py:738` to `AscError` would make the second send's 409 read "failed twice ... not known whether" and fail the last assertions. The test is a real pin.
- **The unknown-state test.** Each read now carries its own wording and the anchored pattern uses that wording alone through `re.escape`, so a `CANCELING` read that printed "in a state that was not given" (or the reverse) now fails. The last two reads share a wording on purpose: the code does not tell a null state from a missing body, and neither does the message.

One finding, cosmetic, in what the new wording prints for a real error.

## Info

### IN-01: A real hostname-mismatch error prints `.).` in the certificate message

**File:** `actions-tool/asc.py:154-161`
**Issue:** OpenSSL's `verify_message` for a hostname mismatch ends in a period: "Hostname mismatch, certificate is not valid for 'x'." The message puts the detail in parentheses and ends the clause with a period of its own, so the operator reads "... could not be verified (Hostname mismatch, certificate is not valid for 'wrong.host.badssl.com'.). That does not pass with time ...". I produced this from a live handshake to a wrong-host server; "certificate has expired" and "self-signed certificate in certificate chain" carry no period and read cleanly. The detail strings are Apple/OpenSSL text the code does not control, and none of the tests uses one that ends in a period, so nothing would catch a change here.
**Fix:** Strip a trailing period from the detail where the message is built, and pin it with a case in `test_the_certificate_message_takes_the_best_detail_the_error_has`:
```python
detail = (getattr(error, "verify_message", None) or getattr(error, "reason", None)
          or (str(error) if error.args else None) or "no reason given")
return AscError(f"{what} failed: its TLS certificate could not be verified ({detail.rstrip('.')}). That does not "
                ...)
```
A case such as `("verify message with a period", made(verify_message="Hostname mismatch."), "(Hostname mismatch)")` fails before the change and passes after.

---

_Reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
