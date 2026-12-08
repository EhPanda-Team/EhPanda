---
status: testing
phase: 19-visual-regression-marketing-export
source: [19-VERIFICATION.md]
started: 2026-12-08T18:58:35+08:00
updated: 2026-12-08T18:58:35+08:00
---

## Current Test

number: 1
name: Render the first preview in DownloadsView+Subviews.swift in two locales with Xcode's preview tools and validate each response with Scripts/visual/validate-preview.py (preview-review.md)
expected: |
  The validator accepts both responses: the destination matches the request, no errors, the requested locale and variant
awaiting: user response

## Tests

### 1. Render the first preview in DownloadsView+Subviews.swift in two locales with Xcode's preview tools and validate each response with Scripts/visual/validate-preview.py (preview-review.md)
expected: The validator accepts both responses: the destination matches the request, no errors, the requested locale and variant
result: [pending]

### 2. Build Release for the simulator from the current develop and run python3 Scripts/visual/verify-release.py (SC 8)
expected: PASS: 0 finding(s); UITestAutomation recorded as inert-shell; the Release app stays alive under the launch probe
result: [pending]

### 3. After develop reaches main, read the next scheduled UI tests run (ui-tests.yml, schedule) on main
expected: build and the four test jobs succeed; each job's summary names every skip; the 10 NativeVisualPolicyUITests pass on iPhone and iPad
result: [pending]

### 4. When a live page first breaks, read the issue the live check opens, then the run after the fix
expected: One 'Live check: <Page> parser' issue with the live-check label, text matching the fixed templates and no page content, titles or account details; it closes on the next clean run
result: [pending]

## Summary

total: 4
passed: 0
issues: 0
pending: 4
skipped: 0
blocked: 0

## Gaps
