---
quick_id: 261222-pz4
status: complete
commits:
  - c51477e08
---

# Quick 261222-pz4: crash reports never carry file paths or gallery names

## What changed

- `CrashReportScrubber+Text.swift` holds the free-text rules, without Sentry types. Each line is cut at its first file
  path (plain, percent-encoded, JSON-escaped or `file:`), gallery folder name, gid and token pair, or quoted name.
  URLs, the site's hosts, credential cookies, e-mail and IP addresses and signing identifiers are replaced in place.
  The cut to 300 characters runs last.
- `CrashReportScrubber.swift` cleans or drops every string of the event model: message, exceptions, mechanism with its
  data, threads, frames, debug images, grouping fields and the kept contexts, dictionary keys included.
- `DistributionChannel.bundleIdentifier` is the identifier a channel is built with. The release name uses it in the
  options and again on each event, where the crashed version and build stay. `app_identifier` gets the same value.
- An installed image's path keeps the container prefix and its place in the bundle, without the install UUID. System
  paths stay. Any other image keeps only its name.

## Tests

- `CrashReportingTests` on an iOS 27.3 simulator: 20 of 55 tests failed on the old scrubber, all 55 pass now.
- `platform_build_check.py` for macOS and visionOS: no compiler warning or error.
- SwiftLint, strict, for the module, its tests and `DistributionChannel.swift`: no violation. `fast_check.sh` passes.

## Limits

- A title that comes with no path, quotation mark, bracketed key or gid is plain text and can't be recognised.
- A team ID of ten letters without a digit, on its own and not before another identifier, stays. So does a ten-digit
  number.

## Not verified

- No crash was sent to the live server. That symbolication and grouping don't need the removed parts is read from the
  server's source.
