---
status: partial
phase: 19-visual-regression-marketing-export
source: [19-VERIFICATION.md]
started: 2026-12-08T18:58:35+08:00
updated: 2026-12-08T12:09:39.036Z
---

## Current Test

[testing complete]

## Tests

### 1. Render the first preview in DownloadsView+Subviews.swift in two locales with Xcode's preview tools and validate each response with Scripts/visual/validate-preview.py (preview-review.md)
expected: The validator accepts both responses: the destination matches the request, no errors, the requested locale and variant
result: blocked
blocked_by: other
reason: "Not run: no preview tool was reachable. Xcode's MCP bridge (xcrun mcpbridge, Xcode 27.2) answered, but every tool call returns 'This agent isn't approved to use Xcode's tools yet. Call XcodeOpenWorkspace or XcodeNewProject first', and the Xcode app was not running. Opening a workspace starts Xcode and asks the owner for approval, which preview-review.md rules out for an agent on a Mac another job is using. Prerequisite: Xcode open with EhPanda.xcodeproj and this agent approved."

### 2. Build Release for the simulator from the current develop and run python3 Scripts/visual/verify-release.py (SC 8)
expected: PASS: 0 finding(s); UITestAutomation recorded as inert-shell; the Release app stays alive under the launch probe
result: pass
evidence: "Release simulator build of develop d29ccc437 (code identical to 3db67e285), arm64 only to save disk on the shared Mac, CODE_SIGN_IDENTITY=- CLANG_COVERAGE_MAPPING=NO LD_GENERATE_MAP_FILE=YES: BUILD SUCCEEDED; Debug control built the same way. verify-release.py with both link maps, --device on a fresh iPhone 17 simulator (iOS 27.2) and --debug-control: 'PASS: 0 finding(s)', 400 payload files, accepted UITestAutomation as inert-shell, Release alive after the probe launch, Debug control ended."

### 3. After develop reaches main, read the next scheduled UI tests run (ui-tests.yml, schedule) on main
expected: build and the four test jobs succeed; each job's summary names every skip; the 10 NativeVisualPolicyUITests pass on iPhone and iPad
result: skipped
reason: "Deferred follow-up: acknowledged by the owner as a follow-up after the v3.0.0 milestone; read the first scheduled UI tests run on main once develop reaches main."

### 4. When a live page first breaks, read the issue the live check opens, then the run after the fix
expected: One 'Live check: <Page> parser' issue with the live-check label, text matching the fixed templates and no page content, titles or account details; it closes on the next clean run
result: skipped
reason: "Deferred follow-up: acknowledged by the owner as a follow-up after the v3.0.0 milestone; it can only run when a live page first breaks."

## Summary

total: 4
passed: 1
issues: 0
pending: 0
skipped: 2
blocked: 1

## Gaps

## Deferred Follow-Ups

- test: 3
  idea: "Read the first scheduled UI tests run on main after develop reaches main; expect build and the four test jobs green, every skip named, the 10 NativeVisualPolicyUITests passing on iPhone and iPad."
  deferred_at: 2026-12-08
- test: 4
  idea: "When a live page first breaks, read the live-check issue and the run after the fix; expect one 'Live check: <Page> parser' issue with fixed-template text that closes on the next clean run."
  deferred_at: 2026-12-08
