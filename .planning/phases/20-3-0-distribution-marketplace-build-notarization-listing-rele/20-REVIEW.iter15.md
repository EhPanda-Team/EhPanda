---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
reviewed: 2026-12-04T15:45:00Z
depth: standard
iteration: 15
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

# Phase 20: Code Review Report (iteration 15)

**Reviewed:** 2026-12-04
**Depth:** standard
**Files Reviewed:** 2
**Status:** issues_found

## Summary

This iteration reviews `8a9eafd38`, the fix of iteration 14's two findings: `git diff fbac4572b..HEAD` over non-planning
files, which is `actions-tool/asc.py` and `actions-tool/tests/test_asc.py` only. Iteration 14 moved to
`20-REVIEW.iter14.md`.

The reviewer is the verifying agent itself, working inline. I changed no source file.

Iteration 14's findings, against the fix:

- **IN-01 (a version state of another type), fixed.** `reuse_version` (`asc.py:798`) takes the first of `appVersionState`
  and `appStoreState` that is a non-empty string, else `None`, so the set test can no longer meet an unhashable value.
  Re-probed with a list and an object: both give "Version 3.1.0 is None … cannot take a new build". The old fallback from
  an empty `appVersionState` to `appStoreState` is kept. The other membership tests on answer values (`submit`,
  `send_submission`, `wait_build`) already take a string or compare with a tuple or list.
- **IN-02 (a string that is not a URL), fixed.** `link_target` (`:356`) and `check_part_url` (`:570`) catch the
  `ValueError` of `urlsplit` and raise the existing refusals; `link_target` also guards the query read. The upload message
  does not repeat the URL, whose query holds the signature, and the test checks that no `secret-sig` reaches stderr.
  Re-probed: `https://[bad/x` is refused in both, and a well-formed `links.next` still yields its path and query.
- **Regressions: none.** A well-formed next link, upload URL and version state behave as before; the three new tests pass
  and are specific (the link test asserts that no POST is made and that exactly two GETs happened).
- **Runs.** `actions-tool`: 539 tests, 3 failures, all in `CertificateFailureTests` (the local SSL environment, known and
  unrelated).
- **Note on the sweeps.** The commit adds no class sweep for unhashable values or URL parsing beyond the three targeted
  tests and one extra URL case; the only sweep test in the file is iteration 13's. I did not find a defect in that; I
  checked the class by hand instead: the only `urlsplit` calls are the three above, `send_part` (on an already validated
  URL) and `Client.__init__` (the operator's own `ASC_BASE_URL`, not an answer).

## Info

### IN-01: `send_part` raises `UnicodeEncodeError` for a URL or header the validation accepts

**File:** `actions-tool/asc.py:392-410` (`send_part`), `:569` and `:575-620` (`check_part_url`, `upload_parts`)
**Issue:** `upload_parts` accepts any string URL with an https (or loopback http) scheme and a host, and any header
value without CR, LF or NUL. `send_part` then hands them to `http.client`, which encodes the request line as ASCII and
a header value as Latin-1. A probe confirmed `UnicodeEncodeError` (not an `OSError` or `HTTPException`, so not caught by
`send_part`'s `except`) for a URL with a non-ASCII path (`.../ü`) and for a header value of `日本`; both end in a
traceback. Apple's signed URLs are ASCII, so this is a malformed-answer case only; but the failure comes mid-upload, after
earlier parts may already have been sent, which the up-front checks of `upload_parts` exist to prevent ("Nothing was
uploaded").
**Fix:** In `upload_parts`, refuse a URL that is not ASCII and a header name or value that is not Latin-1 encodable, with
the existing "Nothing was uploaded" wording (or catch `UnicodeError` in `send_part` as a failed part); add one test each.

---

_Reviewed: 2026-12-04_
_Reviewer: Claude (gsd-code-reviewer, run inline)_
_Depth: standard_
