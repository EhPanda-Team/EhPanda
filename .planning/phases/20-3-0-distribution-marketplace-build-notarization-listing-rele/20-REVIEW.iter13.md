---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T15:15:00Z
depth: standard
iteration: 13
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

# Phase 20: Code Review Report (iteration 13)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

This iteration reviews `4c0b6b697`, the fix of iteration 12's IN-01: `git diff 9b149e9f0..HEAD` over non-planning files,
which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 12 moved to `20-REVIEW.iter12.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Iteration 12's finding, against the fix:

- **IN-01 (two reads that assumed `data` is an object), fixed.** `data_of` (`asc.py:618`) returns an answer's `data` only
  when it is an object. `attributes_of` (`:612`) now returns `attributes` only when it is an object. The upload poll
  (`:691`) and the re-read in `send_submission` (`:932`) go through both, then require an object `state` (poll) or a
  string `state` (re-read). I re-probed `send_submission` with a lost submit call and a re-read of a list, a string,
  `null`, `{"data": null}` and `{"data": {"attributes": null}}`: each is now an `AscError` saying the outcome is not known,
  with no traceback. The new tests cover a list `data`, a string `data`, a list `attributes` and an object `state` for the
  re-read, and the same shapes plus a list and a string `state` for the poll, which keeps polling and ends COMPLETE.
- **`attributes_of` now rejects a non-object `attributes` at every caller; none regresses.** The callers are
  `check_build` (`:627`), `wait_build` (`:717`), `locate_version` (`:746`), `reuse_version` (`:764`, and the returned
  attributes after the PATCH at `:784`), `whats_new` (`:851`), `submit` (`:955`, `:957`, `:959`, `:964`) and `adp_id`
  (`:1011`). Before, an `attributes` that was truthy and not an object (a list, a string) raised an `AttributeError`; a
  falsy one gave `{}`. Now both give `{}`, so each caller treats the entry as one without a usable field: not a match for a
  build number, version string or locale, and a missing state or locale is refused by the checks added in `40d95bc4c`.
  `:959` reads `["state"]` of a submission already selected for having a busy state, so the key is there. After the
  switch PATCH, an `attributes` that is not an object reads as no change reported, the same as a missing one did, so
  `reuse_version`'s verdict is unchanged. The only visible difference is that a malformed entry now fails with a message
  or is skipped instead of a traceback.
- **Runs.** `actions-tool`: 530 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known
  and unrelated).

## Info

### IN-01: A few reads of `attributes` and `relationships` still assume objects

**File:** `actions-tool/asc.py:665`, `:890`, `:372`, `:973`
**Issue:** The reads `data_of` and `attributes_of` now cover are closed. Four neighbours of the same class remain; each
uses `x.get(...) or {}`, which passes a truthy non-object on:

- `:665`: `(created.get("attributes") or {}).get("uploadOperations")` in `upload`, after the file is created and before
  any byte is sent. An `attributes` that is a list ends in an `AttributeError`.
- `:890`: `item_version_id` reads `(item.get("relationships") or {}).get("appStoreVersion") or {}`. A probe confirmed an
  `AttributeError` for `relationships` as a list and for `appStoreVersion` as a string, in `submit`, before the
  foreign-items check can refuse the submission.
- `:372` and `:973`: `(payload.get("links") or {}).get("next")` in `list_all` and `submit`, for a `links` that is not an
  object.

Each is a malformed answer only, and nothing is sent or written on any of these paths, so the cost is a traceback in
place of a message. The `upload_parts` check at `:665` runs after `buildUploadFiles` was created, which leaves the file
behind (as any other refusal there does).
**Fix:** Read these through `attributes_of`, `data_of` or a small `object_of(value)` helper that returns `{}` unless the
value is an object; add one test per site.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
