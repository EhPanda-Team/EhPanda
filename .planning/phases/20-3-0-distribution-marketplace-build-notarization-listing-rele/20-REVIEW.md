---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-11-30T00:00:00Z
depth: standard
iteration: 6
files_reviewed: 2
files_reviewed_list:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 20: Code Review Report (iteration 6)

**Reviewed:** 2026-11-30
**Depth:** standard
**Files Reviewed:** 2
**Status:** clean

## Summary

I reviewed commit c8fb9a36d (the iteration-5 fix for IN-01) in `actions-tool/asc.py` (`certificate_failure`) and `actions-tool/tests/test_asc.py` (`test_the_certificate_message_takes_the_best_detail_the_error_has`). I read `CLAUDE.md` and `AGENTS.local.md`, and treated `20-REVIEW-DISPOSITION.md` as settled. `cd actions-tool && python3 -m unittest discover -s tests -q` passes (420 tests, 83 s). I changed no source file.

What I checked, and found correct:

- **Where `.rstrip(".")` sits.** It applies to the whole `or` chain, because the chain is parenthesised before the method call. So it covers all four sources of the detail: `verify_message`, `reason`, the error's own text, and the "no reason given" fallback. Only the first can end in a period in practice, but stripping the result in one place is simpler and no less correct than stripping the first term alone. The fallback has no period, so it is unchanged.
- **Empty or all-period details.** `rstrip` removes every trailing period, so "..." also loses all of them. A detail made only of periods would print `()`. I confirmed that `"."` reduces to an empty string. OpenSSL never produces such a detail: its verify messages are words, and the guard on `error.args` already keeps an empty string out of the own-text step. This is not a defect.
- **Call sites.** `certificate_failure` is called only at `asc.py:296` (`request`) and `asc.py:357` (`send_part`), always with the error `untrusted_certificate` returned. The change touches nothing outside the message text, and the sentence after the parentheses (`). That does not pass with time ...`) now reads correctly for a detail that ended in a period.
- **The new comment.** It says why the strip exists (OpenSSL host-mismatch wording ends in a period and the parentheses would strand it) and the earlier sentence about the fallback chain is intact. It does not describe anything the code does not do.
- **The new test case.** It sets `verify_message` to the host-mismatch wording with a trailing period and expects `(Hostname mismatch, certificate is not valid for 'x')`. The assertion is `assertIn(f"certificate could not be verified {detail}.", ...)`, so the expected text ends `'x').`. The pre-fix message ended `'x'.).`, which does not contain that substring, so the case fails before the fix and passes after. It runs through the same `request()` path as the other cases (a bare error from a mocked `urlopen`), with `assert_refused_at_once` and the no-sleep assertion, so it pins the message a caller sees and not just the helper's output. Its placement between the "verify message" and "reason only" cases keeps the cases in order of the fallback chain.

No finding. One line in the test file is 121 characters (`tests/test_asc.py:1026`); it dates from iteration 1 (98bed7d87), is outside this change, and the directory has no configured line limit to violate, so I do not count it.

---

_Reviewed: 2026-11-30_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
