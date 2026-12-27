---
quick_id: 261228-8er
status: complete
commits:
  - c7337b464
---

# Quick 261228-8er: sync site profile when switching gallery host

## What changed

- `AppPackage/Sources/SettingFeature/SettingReducer+Body.swift`: on
  `.path(.element(id: _, action: .account(.delegate(.galleryHostChanged))))`, reset `state.isSyncingEhProfile = false`,
  cancel `CancelID.siteProfileSync`, and merge `.send(.fetchMyTags)` with `.send(.fetchEhProfileIndex)`.
- `AppPackage/Tests/SettingFeatureTests/SiteProfileCopyHostSwitchTests.swift`: added 5 unit tests covering single-profile
  copy on `.ehentai` to `.exhentai` switch without altering `.ehentai` state, signed-out no-op, existing `"EhPanda"`
  no-op, multi-profile create without copy, and mid-sync cancellation followed by syncing the new host.

## Verification

- `xcodebuild test -project EhPanda.xcodeproj -scheme EhPanda -testPlan FeatureTests -destination "platform=iOS Simulator,id=<EhPanda iPhone Air>" -only-testing:SettingFeatureTests`:
  passed (311 test executions passed, 1 pre-existing expected failure in
  `SettingPresentationTests/pushingAccountLoadsCookies()`, 0 failed, 0 skipped).
- `python3 Scripts/lint/app_storage_isolation.py check`: 0 breaks.
- `Scripts/lint/fast_check.sh --no-tests`: passed.
- `python3 Scripts/lint/lint_check.py --swiftlint all`: no violation.
