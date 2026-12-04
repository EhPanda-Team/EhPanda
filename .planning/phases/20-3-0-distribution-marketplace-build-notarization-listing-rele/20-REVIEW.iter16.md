---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T16:00:00Z
depth: standard
iteration: 16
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

# Phase 20: Code Review Report (iteration 16)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

This iteration reviews `f58d3958e`, the fix of iteration 15's IN-01: `git diff caa89eb23..HEAD` over non-planning files,
which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 15 moved to `20-REVIEW.iter15.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Iteration 15's finding, against the fix:

- **IN-01 (an upload URL or header that cannot be encoded), fixed.** `check_part_url` refuses a URL that is not ASCII or
  holds a space or a control character, and `upload_parts` refuses a header value that is not Latin-1, both with the
  existing "Nothing was uploaded" wording and without repeating the URL. `send_part` turns a `UnicodeError` into an
  `AscError` and does not resend it. `link_target` now also runs `urlencode` on the parsed query, so a lone surrogate
  (which a JSON string can carry) is refused there instead of failing in `request`. I re-probed with a real sender: a
  non-ASCII path, a space, a non-Latin-1 header value and a 70-character host label each give a message with no traceback
  (the last through the new defence); a Latin-1 header value, a signed-looking URL with `%2F`, `?` and `&`, and a next link
  with a non-ASCII or `%ff` query still work.
- **Regressions on well-formed answers: none.** A presigned storage URL (ASCII, percent-escapes, no spaces) and the usual
  headers pass the new checks. The `except UnicodeError` follows the `OSError`/`HTTPException` clause and is not a subclass
  of either, so a lost connection or a certificate failure is handled as before; the connection is still closed.
- **Other string paths from an answer.** A lone surrogate can reach the program only through a JSON string. Every value
  printed to stdout or sent in a request is already held to a form that excludes it (IDs by `[A-Za-z0-9-]`, the ADP ID by
  its UUID pattern, paths by the allow-list, upload URLs by ASCII, headers by Latin-1, the query by the `urlencode` check);
  everything else is written to stderr, which replaces what it cannot encode.
- **Runs.** `actions-tool`: 543 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known and
  unrelated).

## Info

### IN-01: Operator-supplied environment still ends in a traceback in three places

**File:** `actions-tool/asc.py:268` (`Client.__init__`), `:279` (`Client.note`), `:245` (`make_token`)
**Issue:** The answers of App Store Connect are now read defensively, and the values the operator or the runner supplies
are not. Three probes (run as the tool itself, with a valid key) confirmed a traceback instead of an `::error::` line:

- `ASC_BASE_URL=https://[bad`: `urlsplit` raises `ValueError: Invalid IPv6 URL` in `Client.__init__`, before `main`'s
  `except AscError`.
- `ASC_CALL_RECORD` naming a path whose folder does not exist (or is not writable): the first call's `note` raises
  `FileNotFoundError` from `open`. The record is the D-21 evidence, so a failure to write it should end the run with a
  message, as it does now only by accident of the traceback.
- `openssl` absent from `PATH`: `subprocess.run` raises `FileNotFoundError` in `make_token`.

The workflows never set `ASC_BASE_URL`, write the record under `$RUNNER_TEMP`, and run on a runner that has `openssl`, so
none is reachable in a release run; it is a tool run by hand or by a future change. A missing key file, a key that
`openssl` rejects, an unreadable notes file and a non-file `--ipa` are already refused with a message.
**Fix:** Catch `ValueError` from the base URL's `urlsplit` and `OSError` from the record's `open` and from
`subprocess.run`, and raise `AscError` with a message that names the variable (not its value); add one test each.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
