---
phase: 20-3-0-distribution-marketplace-build-notarization-listing-rele
fixed_at: 2026-12-04T15:10:00Z
review_path: .planning/phases/20-3-0-distribution-marketplace-build-notarization-listing-rele/20-REVIEW.md
iteration: 13
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
---

# Phase 20: Code Review Fix Report

**Fixed at:** 2026-12-04
**Source review:** `20-REVIEW.md` (iteration 13)
**Iteration:** 13

**Summary:**
- Findings in scope: 1 (IN-01, Info)
- Fixed: 1
- Skipped: 0

Python only. `cd actions-tool && python3 -m unittest discover -s tests`: 536 tests, 3 failures, all in
`CertificateFailureTests` (the local SSL environment, known and unrelated). With `asc.py` put back to the code before the
fix, 19 cases of the new tests fail (`AttributeError` on a list, string, number or boolean where an object is read; one
for the sweep test, which also names the three remaining index reads); with the fix they pass.

## Fixed Issues

### IN-01: A few reads of `attributes` and `relationships` still assume objects

**Files modified:** `actions-tool/asc.py`, `actions-tool/tests/test_asc.py`
**Commit:** 33d4b36e1
**Applied fix:** The four sites the review named, and every other read of an App Store Connect answer in `asc.py`, now
go through one set of helpers that return an object or a list whatever the answer holds: `object_of(value)` (the value
if it is an object, else `{}`), `list_of(value)` (a list, else `[]`), `data_of(answer)`, `attributes_of(item)`,
`entries_of(answer)` (the `data` of a listing, a list or `[]`) and `link_next(answer)` (`links.next` of an answer).
Sites changed: `Client.list_all` (data and `links`), `find_builds`, `find_versions`, `whats_new`'s localization list,
`submit`'s submission list, item list and `links`, `item_version_id` (relationships, `appStoreVersion`, `data`),
`upload` (the file's `attributes`, the poll's `state`), `reuse_version`'s update answer, `describe_upload_issues`,
`upload_parts`'s header list, `adp_id`'s `data`. No behavior changes for a well-formed answer.

A non-object `attributes` of the created file now reaches "gave no upload operations for the file. Nothing was
uploaded."; an item whose relationships are not objects is refused as "items whose version could not be read"; a `links`
that is not an object means no next page.

**Sweep.** From the repository root, this grep of the bare defaults and chained reads comes back empty:

```
$ grep -nE '\bor\s*(\{\}|\[\]|\(\))|\.get\([^()]*\)\.get\(|\]\.get\(|\)\["|[a-z_]\["[A-Za-z]+"\]' actions-tool/asc.py
$ echo $?
1
```

(Exit 1 is no match.) Before the fix it matched about 20 lines: `or {}` / `or []` defaults, the chained `.get(...).get(...)`
reads, and the indexed reads `item["url"]`, `package["data"]` and `attributes_of(busy[0])["state"]`, which were also
rewritten. The reads that remain use `isinstance` guards or the helpers above. The same patterns now run as a test,
`test_asc_reads_no_answer_with_a_bare_default_or_a_chained_get`, so a later change cannot bring one back.

**Tests:** one per named site, each with a list, a string, a number and a boolean where it applies: the created file's
`attributes` (nothing sent to storage), a submission item's `relationships` and `appStoreVersion` (and a `data` that is a
list or a string), `links` of the item list (the submission goes through) and `links` of a version list (the version is
found), `entries_of` on its own, and the sweep test.
