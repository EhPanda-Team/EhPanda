---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T16:20:00Z
depth: standard
iteration: 17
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

# Phase 20: Code Review Report (iteration 17)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** clean

## Summary

This iteration reviews `2a3dcdfab`, the fix of iteration 16's IN-01: `git diff 81513b242..HEAD` over non-planning files,
which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 16 moved to `20-REVIEW.iter16.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Iteration 16's finding, against the fix. I ran the tool itself, with a valid key, for each input:

- **`ASC_BASE_URL`.** `https://[bad` and `https://` are refused with "ASC_BASE_URL is not a valid URL." (the variable's name,
  not its value); `ftp://x` keeps its existing https message; the loopback `http://127.0.0.1:<port>` the tests use passes.
- **`ASC_CALL_RECORD`.** A folder that does not exist ends the run with "ASC_CALL_RECORD cannot be written", through the one
  `write_record` that both `note` and `note_part` now use. The error is an `AscError`, so it is not retried and not
  tolerated by a poll.
- **`openssl`.** Absent from `PATH`: "openssl could not be run to sign the token". A key openssl rejects and a missing key
  file keep their messages.
- **`--ipa` and `--notes`.** An unreadable `.ipa` is refused before the first call (`os.access`) and again, by name, if the
  open or a read fails later; an unreadable notes file ends `whats-new` before any write. A notes file that is not UTF-8 and
  one without a title were already refused by `release_notes`.
- **`--timeout` and `--interval`.** `seconds` refuses non-numbers, `nan`, `inf`, negatives and more than a week, at the
  parser. Every value the workflows pass (`--timeout 3600` for `upload`, `--timeout 5400` for `wait-build`, the defaults
  of 15 and 30 s) and `0` are taken; I ran `wait-build --timeout 5400 --interval 30`.
- **Build numbers.** `check-build` sorts only ASCII-digit numbers of at most 18 digits by value and the rest as 0, so a
  listed number in other digits no longer fails the sort. The comparison with `--build` is unchanged.

Regressions:

- **The last-resort catch in `main`.** It sits after `except AscError` and covers only `OSError` and `UnicodeError`, so it
  can mask nothing the tool raises on purpose, and `KeyboardInterrupt` and a programming error such as a `KeyError`,
  `TypeError` or `AttributeError` still propagate. Every transport failure is already turned into an `AscError` or
  `AscTransientError` inside `request` and `send_part`, so the catch sees only what nothing foresaw. Its message carries
  the exception's class and the system's reason, never a path or a value. The suite reaches `main` directly in only two
  places (one of them the new test); the other tests run the tool as a process and see no change for a well-formed run.
- **`write_record` failing mid-run.** A record that cannot be written ends the run, including after an upload has been
  marked. That is intended (the record is the D-21 evidence) and the message names the variable.
- **`Client.__init__`.** The added `parsed.port`, ASCII and control-character checks and the host requirement reject only
  what no real or test base URL has; a base URL with a path still works.

Remaining crash paths: I looked for any read of an App Store Connect answer or an operator input that can still end in a
traceback (the helpers of iteration 13, the type and URL checks of 14 to 16, the environment checks above, the parser) and
found none that a run can reach.

- **Runs.** `actions-tool`: 552 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known and
  unrelated).

## Info

None.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
