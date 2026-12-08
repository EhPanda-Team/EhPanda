---
quick_id: 261208-ezo
type: quick
files_modified:
  - AppPackage/Sources/AnalyticsClient/AnalyticsClient.swift
  - AppPackage/Sources/AnalyticsClient/InstallSignalSender.swift
  - AppPackage/Sources/AnalyticsClient/SystemVersionParameters.swift
  - AppPackage/Sources/AnalyticsClient/TelemetrySDK.swift
  - AppPackage/Tests/AnalyticsClientTests/AnalyticsLevelGateTests.swift
  - AppPackage/Tests/AnalyticsClientTests/InstallSignalPathTests.swift
  - AppPackage/Tests/AnalyticsClientTests/InstallSignalSenderTests.swift
  - AppPackage/Tests/AnalyticsClientTests/SystemVersionParametersTests.swift
  - .planning/phases/18-in-app-3-0-readiness-age-wall-analytics-choice-comment-moder/18-CONTEXT.md
---

# Quick 261208-ezo: count the install ping under the SDK's user, and give the Minimal ping the system version

## Cause

`App.installed` was posted by hand to the `/v2/` ingest at every analytics level, under a random `clientUser` of its own.
On the dashboard (last 30 days) that is 1,646 signals from 1,639 users with no `majorMinorSystemVersion`, every one of
them `App.installed`, against 182,526 signals from 1,464 users for everything else. Each install counted as an extra
user with no OS version, doubling the user count and polluting the System Versions, Devices and retention charts.

## Design

- Under Basic and Full the SDK runs, so the install signal goes through it: `apply` starts the SDK if it is not running
  and, in the same hold of the running lock, sends `App.installed` (parameter `App.distributionChannel`) through
  `TelemetrySDK.signal`. It counts under the SDK's own user (SHA-256 of the vendor identifier and the salt) and carries
  the SDK's default parameters, the OS version included. The hand-built request is not made.
- Under Minimal nothing about the SDK changes: it never starts, and `InstallSignalSender` posts the one request under a
  random user. Its payload is the distribution channel plus the four OS version parameters the SDK itself puts on a
  signal (`majorMinorSystemVersion`, `majorSystemVersion`, `TelemetryDeck.Device.systemMajorMinorVersion`,
  `TelemetryDeck.Device.systemMajorVersion`; `iOS 27.2` and `iOS 27`), computed by `SystemVersionParameters` the way SDK
  2.14.2 does (`Signal+Helpers.swift`, including the `macCatalyst` and `isiOSAppOnMac` platform names) and pinned equal to
  the SDK's own payload by a test. No patch version and no other device field.
- Order: `apply(nil)` does nothing, so the signal can never leave before the level is known; it is sent at the first
  `apply` with a level (the first launch's choice, or the next launch for an upgrader). A non-Minimal install is sent
  through the SDK at that same `apply`, so nothing waits and nothing goes out by hand first.
- Once per install across both paths: `InstallSignalState` is the one record. The SDK path claims it with
  `InstallSignalSender.claimForSDK()` (check and write in one `withLock`; settles it and clears a random user left by
  an earlier Minimal attempt). The hand-built sender re-reads the record before every retry, so a level raised while a
  retry waits makes the retry stop.
- Payload keys `App.distributionChannel` and the signal name `App.installed` are unchanged, so existing insights work.

## Tasks

1. `AnalyticsClient.live`: the level switch (Minimal asks the sender; Basic and Full start the SDK, then claim and send).
   `InstallSignalTrigger` gains `claimForSDK`.
2. `InstallSignalSender`: `claimForSDK`, the settled re-check before each retry, `payload(channel:systemVersion:)`.
   `SystemVersionParameters` (new). `TelemetrySDK.sdkSystemVersionParameters()` (DEBUG, for the pin test only).
3. Tests: the gate suite follows the new call order; `InstallSignalPathTests` (both paths, once per install, level
   changes, the SDK's user and default parameters); `InstallSignalSenderTests` (the exact five-key payload, the claim, the
   waiting retry); `SystemVersionParametersTests` (equal to the SDK, the format).
4. Copy: the Minimal description names the system version (the copywriter's six lines, its own commit) and the UI tests
   that read it follow; the approved-copy record and 18-CONTEXT D-06b/D-06c get an amendment. The website's privacy
   page is another repository and is only reported.

verify: `AnalyticsClientTests`, `AppFeatureTests`, `SettingFeatureTests`, the repository's lint.
