---
status: resolved
trigger: "Real crashes never arrive in the AirFeedback inbox (FEED-07): find the cause, fix it, prove it with one real crash"
created: 2026-12-26T01:52:00Z
updated: 2026-12-26T03:38:00Z
---

## Current Focus

bug_class: Bohrbug (three launches, zero arrivals, the same answer each time)
hypothesis: "CONFIRMED: the ingest endpoint refuses the report because app.bundleID is neither the ID the App Key is registered for nor that ID with a suffix"
test: "Done, see Evidence"
expecting: "n/a"
next_action: "None. The App Key is registered for app.ehpanda and one real crash has arrived"

reasoning_checkpoint:
  hypothesis: "The inbox stores crash reports of the App Key's registered bundle ID, also with a further suffix, and no others. The key is registered for app.ehpanda.store and the GitHub channel sends app.ehpanda, so every report gets 400 bundle_mismatch and the queue drops it"
  confirming_evidence:
    - "The body the module builds, sent with app.ehpanda: 400 bundle_mismatch, nothing stored"
    - "The same body form sent with app.ehpanda.store: 201, stored, symbolicated"
    - "workers app-key names app.ehpanda.store as the key's bundle ID"
  falsification_test: "A 2xx for app.ehpanda, or a refusal for app.ehpanda.store"
  fix_rationale: "Registered for app.ehpanda, the key covers all three IDs of the app by the prefix rule, and D-05 stays as it is. Logging a refusal does not fix that, it makes the next one visible"
  blind_spots: "The phone's own answer to the first report was not recorded. The real report has no exception name or message, and where they are lost is not known"
  candidate_causes:
    - "config: the App Key is registered for the marketplace ID, not for the ID that all three share as a prefix"
    - "code: the report carries the ID of its channel (D-05), and a refusal was dropped without a trace"
    - "data: the iOS 27 mapping builds a body the inbox can't read (disproved)"
  and_gate: "no: the registration alone causes the refusal. The silent drop is a second fault that hid it"

## Symptoms

expected: "A crash of a signed Release build arrives in the AirFeedback inbox after a relaunch"
actual: "Zero crash entries after three launches on two days; the other crash receiver got the same crash"
errors: "None: the queue removes a refused report without a trace"
reproduction: "Crash the Release build on the test iPhone, relaunch, wait"
started: "Always, since the receiver was added in Phase 25.1"

## Eliminated

- hypothesis: "The iOS 27 DiagnosticReport mapping builds a body with a wrong field format"
  evidence: "The same mapping's body was accepted with 201 under the registered bundle ID, and every field arrived as sent"
  timestamp: 2026-12-26T01:52:10Z
- hypothesis: "The server accepted the report and filtered or grouped it away"
  evidence: "An accepted report shows up in the list within seconds; the report with app.ehpanda was refused with 400"
  timestamp: 2026-12-26T01:52:20Z
- hypothesis: "The list command looks at another project or environment than the App Key"
  evidence: "The accepted report and both feedback reports, sent with that key, are in the list"
  timestamp: 2026-12-26T01:52:20Z

## Evidence

- timestamp: 2026-12-26T01:45:00Z
  checked: "workers app-key, key redacted"
  found: "The App Key's bundle ID is app.ehpanda.store. The proof build was the GitHub channel and sends app.bundleID app.ehpanda (D-05)"
  implication: "A mismatch the server may check. Feedback bodies carry no bundle ID, and feedback did arrive with the same key"
- timestamp: 2026-12-26T01:50:36Z
  checked: "One marked test report built by the module from a decoded DiagnosticReport, app.bundleID app.ehpanda"
  found: "400 {\"error\":true,\"code\":\"bundle_mismatch\",\"reason\":\"This report's bundleID is missing or not this app's registered bundle ID.\"}; the inbox stayed empty"
  implication: "The refusal is about the bundle ID and stores nothing"
- timestamp: 2026-12-26T01:52:10Z
  checked: "One marked test report with app.bundleID app.ehpanda.store and three app frames of the uploaded dSYM"
  found: "201 accepted; listed at once as category crash; status symbolicated, all three app frames have function names"
  implication: "Nothing else in this body is refused, and list, grouping and symbolication work"
- timestamp: 2026-12-26T02:09:50Z
  checked: "One marked test report with app.bundleID app.ehpanda.store.probe, an invented suffix on the registered ID"
  found: "201 accepted and listed"
  implication: "The registered ID works as a prefix, so app.ehpanda would cover app.ehpanda.beta and app.ehpanda.store too"
- timestamp: 2026-12-26T01:55:00Z
  checked: "The module the app's code was ported from"
  found: "It drops a refused report in the same silent way, and it sends the running app's own bundle ID"
  implication: "An unchanged copy would be refused under this registration too, because its ID does not start with app.ehpanda.store"
- timestamp: 2026-12-26T02:31:51Z
  checked: "workers app-key, key redacted, after one ordinary AirBuild build whose app is app.ehpanda"
  found: "The registered bundle ID changed from app.ehpanda.store to app.ehpanda"
  implication: "An ordinary build changes the registration, so it needs no change by the owner. A later build with another suffix probably moves it again"
- timestamp: 2026-12-26T02:32:03Z
  checked: "One marked test report each with app.ehpanda and app.ehpanda.store"
  found: "201 and 201, both listed and symbolicated"
  implication: "The same body that was refused is accepted under the new registration, so the registration was the cause"
- timestamp: 2026-12-26T02:50:42Z
  checked: "One real crash of a signed Release build on the test iPhone, relaunched after 33 seconds"
  found: "Inbox entry b6e95183-0d1a-49d7-bb68-e62c4193d5b1, app.ehpanda 3.2.0 (172), symbolicated, no private data; its exception name and message are empty"
  implication: "A full-size real report passes every check of the inbox"

## Resolution

root_cause: "The App Key is registered for app.ehpanda.store, the inbox takes crash reports of that ID and of longer IDs that start with it, and every other channel sends an ID that does not (D-05). The queue dropped the refused report without a trace"
fix: "The App Key is registered for app.ehpanda, changed by one ordinary AirBuild build with an empty bundle ID suffix. A refusal is logged with its status and the inbox's error code"
oracle_type: specified
verification:
  target_test: "pass: AirFeedbackTests, CrashReportingTests and FeedbackFeatureTests, 155 of 155 on an iOS 27.3 simulator"
  mutation_check: "skipped, no mutation tool for Swift here; the revert below stands in for it"
  no_op_deletion: pass
  adjacent_tests: "pass: SwiftLint on the four changed modules, the fast lint gate"
  revert_and_reconfirm: "pass: without the refusal call 2 of 155 fail, both of them the new queue tests; restored afterwards"
  real_crash: "pass: arrived in the inbox 2 seconds after the relaunch, symbolicated and without private data"
  not_run: "the macOS and visionOS platform builds; the AirFeedback module alone type-checks for macOS 27"
files_changed:
  - AppPackage/Package.swift
  - AppPackage/Sources/AirFeedback/AirCrashReportQueue.swift
  - AppPackage/Sources/AirFeedback/AirCrashReportRefusal.swift
  - AppPackage/Sources/AirFeedback/AirCrashReportSettings.swift
  - AppPackage/Sources/CrashReporting/AirCrashReceiver.swift
  - AppPackage/Sources/CrashReporting/Logger+.swift
