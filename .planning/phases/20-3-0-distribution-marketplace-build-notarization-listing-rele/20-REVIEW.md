---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T15:30:00Z
depth: standard
iteration: 14
files_reviewed: 2
files_reviewed_list:
  - actions-tool/asc.py
  - actions-tool/tests/test_asc.py
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
  necessity: 0
status: issues_found
---

# Phase 20: Code Review Report (iteration 14)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

This iteration reviews `33d4b36e1`, the whole-file sweep that fixes iteration 13's IN-01: `git diff 4355bf50f..HEAD` over
non-planning files, which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 13 moved to
`20-REVIEW.iter13.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Iteration 13's finding, against the sweep:

- **IN-01 (four reads that assumed objects), fixed.** `upload` reads the file's operations through
  `attributes_of(created)` (`asc.py:687`), `item_version_id` through `object_of` (`:909`), and `list_all` and `submit`
  through `entries_of` and `link_next` (`:370-372`, `:988-990`). I re-probed the cases (a list or string `attributes`,
  `relationships` and `appStoreVersion`, and `links`): each is now a message or "no next page", with no traceback.
- **Completeness of the sweep.** I read every `.get(`, index and method call on answer data in the file (grep of `.get(`,
  `][`, `.items()`, string methods, `in (…)`/`in {…}`, `int(`, `len(`). Every read of `data`, `attributes`,
  `relationships`, `links`, `errors`/`warnings`/`infos`, `uploadOperations` and `requestHeaders` goes through a helper or
  an `isinstance` check; the bare-default forms the sweep test greps for are gone, and `.get(k, default)` is not used
  anywhere. Two forms the grep cannot see remain, below.
- **Regressions on well-formed answers: none.** Pagination (`list_all` stops on a missing `links.next`, follows a same-host
  link, and is still capped by `MAX_PAGES`; a truthy non-string `next` is refused by `link_target` with a message), the
  upload (`upload_parts` keeps the same checks and now reads `url` once, so the validated URL is the one that is kept),
  the poll (a lost poll still gives `None`, now read as `{}`), `submit` (state check, busy, open, items, foreign-items,
  create and submit in the same order) and `adp_id` give the same results as before. The sweep test's patterns match no
  line of the file and are specific enough not to forbid the helpers themselves.
- **Runs.** `actions-tool`: 536 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known and
  unrelated).

## Info

### IN-01: A version's state that is a list or an object ends in a `TypeError`

**File:** `actions-tool/asc.py:786`, `:788`
**Issue:** `reuse_version` takes `state = attributes.get("appVersionState") or attributes.get("appStoreState")` and then
tests `state not in EDITABLE_VERSION_STATES`, a set. The sweep returns the value as it is, so a state that is a list or
an object is unhashable and the test raises `TypeError: unhashable type`. A probe confirmed it for `["x"]` and `{"a": 1}`;
a number or `null` gives the intended "cannot take a new build" message. It is a malformed answer only, reached from
`ensure-version`, before any write; the cost is a traceback in place of a message. A sweep that greps for bare defaults
cannot find it, because the read is already guarded and the type of the value is what is wrong. (`submit` and
`send_submission` already require a string state; `wait_build` compares with a tuple, which does not hash.)
**Fix:** Accept the state only as a string (`state if isinstance(state, str) else None`), as `submit` does, and add a test
with a list and an object state.

### IN-02: A malformed URL string raises `ValueError` where a message is expected

**File:** `actions-tool/asc.py:354-358` (`link_target`), `:561` (`check_part_url`, through `upload_parts`)
**Issue:** `link_target` calls `urllib.parse.urlsplit(link)` on a `links.next` string and `check_part_url` calls it on an
upload operation's `url`. `urlsplit` raises `ValueError` for a string such as `https://[bad/x` ("Invalid IPv6 URL"). Neither
call is guarded: `check_part_url` already wraps `parsed.port` for the same family of error, but not the split itself. A
probe confirmed both give a `ValueError` traceback. For the upload the refusal comes before any byte is sent, so nothing
is uploaded either way; for a listing it comes while reading. It is a malformed answer only; the cost is a traceback in
place of a message.
**Fix:** Wrap each `urlsplit` in `try/except ValueError` and raise the existing refusal (`next-page link goes to …` /
`upload operation's URL … bad`), with one test per site.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
