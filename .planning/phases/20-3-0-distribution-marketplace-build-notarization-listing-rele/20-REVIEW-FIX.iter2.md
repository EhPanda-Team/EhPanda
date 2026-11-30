---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-11-29T23:45:00+08:00
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 2
findings_in_scope: 4
fixed: 4
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-11-29
**Source review:** .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
**Iteration:** 2

**Summary:**
- Findings in scope: 4 (IN-01 to IN-04; all of Critical, Warning and Info, as the owner decided)
- Fixed: 4
- Skipped: 0

**Where the work ran:** the fixes were made and committed directly in the main checkout on `develop` (the orchestrator named it as the place to commit), not in an isolated worktree. Every fix touches Python only. Before each commit `cd actions-tool && python3 -m unittest discover -s tests -q` passed in that checkout (399 tests before the work, 417 after). No workflow file changed, so `actionlint` was not run. No `xcodebuild` or simulator command ran.

## Fixed Issues

### IN-01: `APPLE_TOKEN_MAXIMUM` is used only by tests, and the test that uses it cannot fail on a real skew

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 19600e18e
**Applied fix:** `APPLE_TOKEN_MAXIMUM` is gone from `asc.py`; `TOKEN_LIFETIME` stays 1080, and its comment now states Apple's 20-minute limit and the two minutes it leaves for a fast runner clock (the old comment said three). The test now states Apple's limit (1200) and the skews itself, builds the token a runner clock `skew` seconds ahead of Apple's really makes (skew 0, 60, 120), and asserts that the `exp` claim of that token, measured from Apple's time, is within the limit. It reads the real claims, so it fails when the lifetime grows: with `TOKEN_LIFETIME = 1081` it fails at skew 120 (`1201 not less than or equal to 1200`).

### IN-02: The `submit` refusal says "other items" when the cause can be an unreadable item

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 1008d7f88
**Applied fix:** A new `foreign_items` helper splits what `submit` finds besides the version into items for another version (named with the version they hold) and items whose version could not be read (no `appStoreVersion` linkage, an item of another kind, no relationships), each listing its item IDs. The error reads, for example, `Review submission s-9 already holds items for another version (i-1 for version v-0) and items whose version could not be read (i-2, i-3), and submitting it would send them to review too.` An item list that goes on (`links.next`) now says `more items than this client has read` instead of claiming foreign items; this was not named in the finding, but it is the same imprecise message for another cause. Nothing is posted in any case. The refusal test now covers seven shapes, checking the exact phrases and IDs, and that the wrong cause is not named.

### IN-03: Idempotent PATCHes after the upload are never retried, so one dropped call still strands a run that cannot be repeated

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 741b2dab7 (a follow-up commit wraps one long test line)
**Applied fix:** `Client.request` takes `repeatable=False`. A PATCH marked `repeatable=True` is sent again after a lost connection only (existing backoff 5 s, 10 s, at most 3 sends); after a 429 or a server error it is not. `whats-new` (each localization PATCH) and `attach-build` pass it. POST is never sent twice, whatever `repeatable` says, and an unmarked PATCH is never sent twice. The final `submit` PATCH goes through the new `send_submission`: after a lost call (`AscTransientError`) it reads the submission again, treats `WAITING_FOR_REVIEW`, `IN_REVIEW`, `UNRESOLVED_ISSUES`, `COMPLETING` or `COMPLETE` as success, sends the call once more only if the submission is still `READY_FOR_REVIEW` (a second loss is final), and for any other state (`CANCELING`, no state) raises an error that says it is not known whether the submission was submitted. The re-read is `GET /v1/reviewSubmissions/{id}`, added to the allow-list and to its tests (read-only, same resource family as the existing PATCH). New tests in `TransportTests`, all but the unchanged-behavior guards failing before the change: repeatable PATCH retried after a drop, stops after three sends, not retried after 429 or 503; unmarked PATCH and a marked POST sent once; `attach_build` and `whats_new` retry through a drop; `submit` on a lost call that went through (three submitted states) sends nothing more; on a still-open submission sends once more; at most once more; on an unconfirmable state or a plain refusal sends nothing more; a lost POST inside `submit` is not sent again. The `asc.py` header documents the retry rules.

### IN-04: Certificate and other TLS failures are retried and counted as transient

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 7592c0a02
**Applied fix:** `request()` now catches an `ssl.SSLCertVerificationError` (bare, or as the `reason` of urllib's `URLError`) before any retry decision and raises a plain `AscError` (not `AscTransientError`) at once: `... its TLS certificate could not be verified (<OpenSSL's reason>). That does not pass with time, so it was not tried again; ...`. A poll's `Tolerance` re-raises it immediately. The upload's `send_part` had the same retry on the same failure, so it now fails at once too, with the part's URL without its signature. Other lost connections (reset, timeout, `SSLEOFError`) stay transient: only verification failures are reclassified. New `CertificateFailureTests` run against a local HTTPS server with a self-signed certificate made for the test: a read makes one request and sleeps never; a `wait_build` poll stops after one request; the bare and wrapped error forms give the same result; a part is sent once and its signature is not in the message; the other lost connections still raise `AscTransientError`. Four of the five fail before the change (the fifth guards what must not change).

---

_Fixed: 2026-11-29_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 2_
