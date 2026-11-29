---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-30T00:00:00Z
depth: standard
iteration: 4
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

# Phase 20: Code Review Report (iteration 4)

**Reviewed:** 2026-11-30
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

I reviewed `git diff ea8524d9d..HEAD -- actions-tool/asc.py actions-tool/tests/test_asc.py` (commits 33870f333, cfdbdcecf, 99f15993c) in the context of `request()`, `send_part()`, `Tolerance`, `submit()` and the allow-list, and read `CLAUDE.md` and `AGENTS.local.md`. `cd actions-tool && python3 -m unittest discover -s tests -q` passes (419 tests, 83 s). I changed no source file; the mutation checks below ran on a copy in the scratchpad. The orchestrator-accepted judgment calls in `20-REVIEW-DISPOSITION.md` are treated as settled.

What I checked against the brief, and found correct:

- **`send_submission` messages.** Both read as correct English, name the cause and say the outcome is not known. "The submit call failed (PATCH ... failed: timed out), and submission s-1 is CANCELING, so it is not known whether it was submitted; check it in App Store Connect." and "The submit call failed twice (A; then B), so it is not known whether submission s-1 was submitted; check it in App Store Connect." The `lost` and `error` texts carry no trailing punctuation, so the parentheses and the `; then` join cleanly. The docstring's last sentence matches the code.
- **Second-send failure type.** The second `client.request("PATCH", ...)` is wrapped in `except AscTransientError` only. The new error is a plain `AscError` (the test asserts `assertNotIsInstance(..., AscTransientError)`), so `Tolerance` and any outer retry treat it as final. A non-transient answer on the second send (a 4xx, or a certificate failure, which is a plain `AscError`) is not caught and surfaces as `request()` raised it. The behavior is right; only its test is missing (IN-01).
- **Five-state test.** The five literals equal `asc.SUBMITTED_STATES`. Dropping `UNRESOLVED_ISSUES` or `COMPLETING` from the client now fails the test, and the test asserts that no non-GET call other than the single PATCH was made and that the last call was the read.
- **429/500/503 test.** `request()` raises `AscTransientError` for these on a PATCH without resending (`resend_after_loss` is false for an unmarked PATCH, and only a GET is resent after an answer), so `submit` reads once. The test asserts the PATCH count is one, the last two calls are PATCH then GET, and the submission ID is printed. It is a real pin.
- **`certificate_failure`.** `getattr(..., None)` on both attributes means an error with no `verify_message` and no `reason` (a hand-built `ssl.SSLCertVerificationError`, which on Python 3.10 has neither attribute) gets the message with "no reason given" instead of an `AttributeError`. Behavior is correct; the test is weaker than it looks (IN-02).

The three items below are small test-strength points; none changes behavior.

## Info

### IN-01: No test pins that a non-transient failure of the second submit send surfaces as it is

**File:** `actions-tool/tests/test_asc.py:866-878`, `actions-tool/asc.py:735-739`
**Issue:** The brief's requirement that the second-send failure "does not hide a non-transient refusal" is satisfied by the code (only `AscTransientError` is caught), but no test exercises it. The only second-send test scripts `"drop"` twice. I changed the handler to `except AscError` on a copy: all 23 `TransportTests` still pass. A 409 on the second send is the likely real case, since the first call may have gone through while its answer was lost, and the operator must see that 409 (and not "failed twice ... not known whether"). A later broadening of the `except` would pass the whole suite.
**Fix:** Add a test beside `test_a_submit_is_sent_at_most_once_more`:
```python
def test_a_submit_refused_on_the_second_send_surfaces_the_refusal(self):
    server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), "drop",
                         self.submission_read("READY_FOR_REVIEW"), (409, b'{"errors": []}'))
    with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()), \
            self.assertRaises(asc.AscError) as raised:
        asc.submit(self.client, self.SUBMIT_ARGS)
    self.assertNotIsInstance(raised.exception, asc.AscTransientError)
    self.assertIn("returned 409", str(raised.exception))
    self.assertEqual(server.calls[-3:], [self.PATCH, self.READ, self.PATCH])
```

### IN-02: The certificate test's "with a reason" case has no reason, and nothing pins the detail fallback

**File:** `actions-tool/tests/test_asc.py:678-686`, `actions-tool/asc.py:154-160`
**Issue:** `test_an_error_without_a_verify_message_still_gets_the_certificate_message` names one case "with a reason" and builds `ssl.SSLCertVerificationError(1, "certificate verify failed")`. On Python 3.10 (the version here) that object has no `reason`, no `library` and no `verify_message`: I checked `getattr(e, "reason", "MISSING")` and it returns `MISSING`. So both subtests take the same path and the message ends in "(no reason given)"; the label is false. The test also asserts only the two substrings of `assert_refused_at_once`, never the detail. I replaced the `getattr(error, "reason", None)` term with nothing on a copy: all `CertificateFailureTests` still pass, so the `reason` step of the fallback is untested. And for such a hand-built error the message says "no reason given" although the error carries text (`str(error)` is "certificate verify failed"), which is dropped.
**Fix:** Fall back to the error's own text, and pin each step of the chain:
```python
detail = (getattr(error, "verify_message", None) or getattr(error, "reason", None) or str(error)
          or "no reason given")
```
In the test, set `reason` by hand on one case (`error.reason = "CERTIFICATE_VERIFY_FAILED"`) and assert it appears, assert `"certificate verify failed"` appears for the hand-built case, and assert `"no reason given"` for the bare `ssl.SSLCertVerificationError()` (its `str` is `"()"`, so guard it, for example by treating a falsy `args` as empty). Rename the cases to what they build.

### IN-03: The state alternation in the regex is not tied to the state each read gives

**File:** `actions-tool/tests/test_asc.py:884-891`
**Issue:** The loop over `(CANCELING, None, no body)` asserts the same regex for every read, with `submission s-1 is (CANCELING|in a state that was not given)`. The alternation accepts either wording for any read, so a read of `CANCELING` that printed "in a state that was not given" (or the reverse) would pass, although the anchored regex is meant to pin the message. The first test of the three cases is the one place the state name appears in the message, and it is not pinned to its read.
**Fix:** Parametrize the expected wording per read:
```python
for read, shown in ((self.submission_read("CANCELING"), "CANCELING"),
                    (self.submission_read(None), "in a state that was not given"),
                    ((200, b"{}"), "in a state that was not given")):
    ...
    r"submission s-1 is " + re.escape(shown) + r", so it is not known ..."
```

---

_Reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
