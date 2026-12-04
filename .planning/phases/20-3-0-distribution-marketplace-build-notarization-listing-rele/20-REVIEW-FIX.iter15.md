---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T15:30:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 15
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 15)
**Iteration:** 15

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 543 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). With `asc.py` put back to the code before the
fix, the new cases fail: 8 plan cases and 2 command cases that were accepted, the defence test and the surrogate-link test
(`UnicodeEncodeError` from `http.client` for a non-ASCII path and for a header value of 日本). A header name that is not a
token was already refused; its case is kept as a pin.

## Fixed Issues

### IN-01: `send_part` raises `UnicodeEncodeError` for a URL or header the validation accepts

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 4d77dd151
**Applied fix:**
- `check_part_url` (called by `upload_parts` for every part before the first byte is sent) refuses a URL that is not
  pure ASCII, or that holds a space or a control character, which `http.client` refuses in a request line. The message
  is the existing "An upload operation's URL is not a valid URL. Nothing was uploaded." and does not repeat the URL.
- `upload_parts` refuses a header value that cannot be encoded as Latin-1 (what `http.client` sends), with the existing
  "lists a header that cannot be sent. Nothing was uploaded." A header name must be an ASCII token, as before.
  Latin-1 values such as `café` are still accepted.
- `send_part` catches `UnicodeError` (an unencodable host, say) and raises "could not be sent: its URL or a header cannot
  be encoded. The file was not marked uploaded.", without repeating the URL and without sending the part again.

**The rest of the request path, for the same class.**
- API calls: the method is fixed and the path is held to the allow-list's ASCII patterns; the body is
  `json.dumps(...).encode()`, whose default escapes non-ASCII, so it is ASCII whatever the answer holds; the
  Authorization header is the token. The one gap was `link_target`: a `links.next` query is read with `parse_qsl` and
  encoded again by `urlencode`, which raises `UnicodeEncodeError` for a lone surrogate (a JSON string can carry one). It
  is now encoded once inside the guard and refused with "next-page link has a query that cannot be read; it was not
  followed."
- Upload parts: `send_part` is the only other `http.client` call; `Host` is the validated URL's netloc and
  `Content-Length` is a number.
- Output: the usual `print` of answer text goes to stderr, which Python opens with `backslashreplace`, and stdout only
  gets an ID that has passed the ID pattern or the UUID check. The call record is `json.dumps`, which escapes non-ASCII.

**Tests:** the plan table refuses a header value of 日本, a lone-surrogate value, a non-ASCII and a Japanese header
name, a URL with a non-ASCII path, query, host or lone surrogate, and a URL with a space or a control character; a
Latin-1 value is accepted; `upload` refuses a non-ASCII path (on the last part), a 日本 header value and a non-token
header name with nothing sent to storage and no signature in the output; `send_part` called by hand with an unencodable
path and header gives the message, sleeps never and sends nothing; the lone-surrogate link is not followed.
