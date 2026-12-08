---
quick_id: 261208-ezo
status: complete
commits:
  - 5f4fcb981
  - bc13b0fcd
  - a6c0020c1
---

# Quick 261208-ezo: count the install ping under the SDK's user, and give the Minimal ping the system version

At Basic and Full the install signal goes through the SDK, so it counts under the SDK's user and adds no user. The
Minimal ping keeps its random user and now carries the OS major.minor version.

## Why

Every install posted `App.installed` by hand under a random `clientUser`, at every level. On the dashboard (30 days) that
is 1,646 signals from 1,639 users with no `majorMinorSystemVersion`, all of them `App.installed`, against 182,526
signals from 1,464 users for everything else: the install counted as an extra user with no OS version and polluted the
System Versions, Devices and retention charts.

## The SDK's user (2.14.2)

`SignalManager.defaultUserIdentifier` is, on iOS, `identifierForVendor` (or `unknown user <systemVersion>
<buildNumber>`) unless `configuration.defaultUser` is set; the signal's `clientUser` is `sha256(identifier + salt)`
(`CryptoHashing.sha256`). `defaultUser` is never set in this app (D-10), so a signal sent through the SDK has the same
user as every other SDK signal. Nothing is persisted by the SDK for this on iOS.

## Order of events

1. `apply(nil)` does nothing: the install signal cannot leave before the level is known. It is sent at the first `apply`
   with a level (the choice on the first-launch screens, applied by the deferred launch; an upgrader's next launch).
2. Basic and Full: `apply` starts the SDK if it is not running and, in the same hold of the running lock, claims the
   persisted `InstallSignalState` (`InstallSignalSender.claimForSDK()`: check and write in one `withLock`, settles it,
   clears a random user left by an earlier Minimal attempt) and hands `App.installed` to the SDK. It is the first
   signal of the launch: the reducers send theirs after `apply` returns, and `firstLaunchCompleted` follows in the same
   effect. Nothing waits and nothing goes out by hand first.
3. Minimal: unchanged. `apply` asks `InstallSignalSender`, which posts the one request under a random user, with the
   channel and the four OS version parameters.
4. A level raised while a hand-built retry waits: the SDK path settles the record and the retry, which reads the record
   again before each post, sends nothing. The one request that may already be in flight cannot be recalled; that
   window is the length of one request.
5. A level lowered to Minimal after the SDK sent it: the record is settled, the sender finds it so and sends nothing.

The claim comes before the hand-over: the SDK queues, persists (on backgrounding) and retries what it is given, so
there is no delivery result to wait for. Like every SDK signal, one handed over and lost before the SDK flushes it
(for example a kill within its 10 s batch interval) is not re-sent; the hand-built path retried until the server
answered.

## Minimal's OS version

`SystemVersionParameters` renders `majorMinorSystemVersion` and `TelemetryDeck.Device.systemMajorMinorVersion`
(`iOS 27.2`), `majorSystemVersion` and `TelemetryDeck.Device.systemMajorVersion` (`iOS 27`) the way the SDK does
(`Signal+Helpers.swift` 142-151 and 257-277, `Signal.swift` 50, 51, 81, 82). The SDK's helpers are internal and its public
`DefaultSignalPayload.parameters` builds the whole device payload and starts the session bookkeeping, which Minimal must
not do, so the logic is repeated, and `SystemVersionParametersTests` pins it equal to the SDK's own payload on the
simulator. `InstallSignalSender.payload(channel:systemVersion:)` is the one place that decides the payload, and drops any
key outside the four, so a later addition is one key there. The user stays random.

## Tests

- `InstallSignalPathTests` (new): Basic and Full send through the SDK right after it starts, with the SDK's default
  parameters and no hand-built call; first signal of the launch; once per install across applies and relaunches; Minimal
  never reaches the SDK and does not claim; Minimal then raised before the hand-built post settled; after it settled;
  choosing a level after an unchosen launch; lowering after the SDK sent it.
- `InstallSignalSenderTests`: exactly five payload keys with their values, a field beyond the four never reaches the
  request, the version is read once per request and its retries, the claim (once, clears the random user, refuses a
  settled record, one winner among 32 concurrent claims), no request after a claim, a waiting retry stops after a claim.
- `SystemVersionParametersTests` (new): equal to the SDK's own parameters, the running system's format, the format for
  other platforms and no patch version.
- `AnalyticsLevelGateTests`: the call order now includes the install signal; `GateHarness.apply` gives `apply` the cookie
  client the default parameters read at Full.

## Copy

The Minimal description (`consent.level.minimal.description`) now names the system version, in the six languages, as the
copywriter wrote it (commit bc13b0fcd; the UI tests that read the line and the approved-copy record follow). Everything
else that describes what the install signal sends:

- Website privacy page (separate repository), key `privacy.installSignal`: "Every level sends one install signal, once
  per install. It carries where you got the app from (GitHub, AltStore, SideStore or AltStore PAL) and a random
  identifier made for this install, and nothing about your device. At Minimal that is all EhPanda sends, and the
  TelemetryDeck SDK is never started." This is untrue after this change at Basic and Full (the signal carries the SDK's
  identifier and default payload) and at Minimal (it carries the system version). Not edited here.
- Website privacy page, `privacy.levelMinimal`: "Minimal: only a signal that EhPanda is installed, and where you got the
  app from." Not edited here.
- `.planning/phases/14-.../COVERAGE.md`: "The two carry different anonymous hashes and cannot be matched per
  install" is no longer true at Basic and Full. Historical record, not edited.

`App/PrivacyInfo.xcprivacy` lists product interaction, device ID, other diagnostic data and crash data, none linked, no
tracking; it holds nothing level-specific and stays true. Basic's and Full's in-app descriptions already say "technical
details such as device model and app version", which covers the SDK's default payload on the install signal.
The README's analytics paragraph points to the privacy policy and describes no level.

## Verification

- `AnalyticsClientTests`, `AppFeatureTests`, `SettingFeatureTests` (the FeatureTests plan on an iOS 27.2 iPhone
  simulator of its own), run on the final tree: 563 tests, 560 passed, 0 failed, 3 expected failures (known-issue tests
  that were already there).
- The lint gate (`Scripts/lint/lint_check.py`, all seven plans built fresh, SwiftLint over every module, the storage
  isolation rule): no finding. A first run found one compiler warning in the new sender test (a cast that does nothing;
  `a6c0020c1` removes it); an incremental build had not shown it.
- A first test run crashed the runner because the recording SDK evaluates the default parameters at the install signal,
  which `apply` now sends, and `didLogin` read an unimplemented cookie client; `GateHarness.apply` supplies it.
- Not run: the UI tests that read the Minimal line (`FirstLaunchUITests`, `SettingsModerationUITests`; their expected
  English text is changed to the new line), and the visual snapshot scenarios `analytics-choice-minimal` and
  `settings-pages-general-minimal`, which render it. The approved snapshot baseline is not kept in this repository.
