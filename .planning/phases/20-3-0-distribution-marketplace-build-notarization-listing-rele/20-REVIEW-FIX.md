---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T15:45:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 16
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 16)
**Iteration:** 16

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 552 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). With `asc.py` put back to the code before the
fix, the nine new tests fail in 23 cases plus 2 errors (tracebacks or the wrong message for each input below); with the
fix they pass.

## Fixed Issues

### IN-01: Operator-supplied environment still ends in a traceback in three places

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 13a0c8d37
**Applied fix:** The three sites of the review, each with a message that names the variable or the tool and never its
value or path:
- `Client.__init__`: a `ASC_BASE_URL` that `urlsplit` rejects, has a bad port, is not ASCII, holds a space or control
  character, or has no host: "ASC_BASE_URL is not a valid URL." (A non-ASCII or spaced URL used to fail later, in
  `urllib`, with an encode error or a retried "lost connection".)
- `Client.note` and `note_part`: through one `write_record`, an `OSError` of the call record (missing folder, a
  directory, no permission) ends the run with "ASC_CALL_RECORD cannot be written; check that its folder exists and is
  writable."
- `make_token`: an `OSError` from `subprocess.run` gives "openssl could not be run to sign the token; is it installed
  and on PATH?"

**Sweep of every operator input** (each env var, argument, file opened or written, program run):
- `APP_STORE_CONNECT_KEY_ID`: only put in the token's JSON, the log and the record, all escaped; nothing to close.
- `ASC_KEY_PATH`: a missing file was refused already; a key `openssl` rejects was too; the missing program is above.
- `ASC_BASE_URL`, `ASC_CALL_RECORD`: above. A malformed proxy variable makes `urlopen` raise `URLError`, which is handled.
- `--ipa`: `upload` now also refuses a file that cannot be read before the first call ("cannot be read. Nothing was
  uploaded."), and an `OSError` from opening or reading it during the upload (a race) is a message, separate from the
  sending of a part.
- `--notes`: an unreadable notes file raised `PermissionError` out of `release_notes.read`; now "could not be read (…).
  Nothing was written." A file that is not UTF-8 or malformed was refused already.
- `--timeout`, `--interval`: `float` accepted `inf`, `nan`, a negative number and `1e30`, which make `time.sleep` raise
  `OverflowError` or `ValueError` mid-run. A parser type now takes only a finite number from 0 to a week.
- `--app`, `--version`, `--build`, `--version-id`, `--build-id`: held by the parser's patterns (ASCII digits and IDs).
- Subprocess: `openssl` is the only program run.
- The same class from an answer, found on the way: a listed build number in other digits (`²`, Arabic-Indic digits)
  passed `str.isdigit` and made `int` raise in `check-build`'s sort; it now needs ASCII digits, at most 18.
- Last resort: `main` also catches `OSError` and `UnicodeError` and ends with "The command stopped on <Type> (<system
  reason>); check the files and environment it uses." The message carries no path or value; it is only for what no check
  above foresaw.

**Tests** (`OperatorInputTests`, each run as the tool itself, so a traceback would show): five bad base URLs; a record
in a missing folder and a record that is a directory; `PATH` without `openssl`; an unreadable `.ipa` (nothing sent) and
notes file; six bad values for each of `--timeout` and `--interval`, and the range's upper end accepted; `main` with an
`OSError` that carries a path and with a `UnicodeEncodeError` (no path in the message); a build number in other digits.
