---
quick_id: 261208-fvp
type: quick
files_modified:
  - AppPackage/Sources/NetworkingFeature/DFStreamHandler.swift
  - AppPackage/Sources/NetworkingFeature/DFRequest.swift
  - AppPackage/Tests/NetworkingFeatureTests/DFStreamEventHandlerTests.swift
  - AppPackage/Tests/NetworkingFeatureTests/DFRequestSemanticsTests.swift
---

# Quick 261208-fvp: a domain-fronted request never finishes without a response

## Cause

The crash reports of the app's most frequent crash (148 events, several distribution channels, a launch loop on one
device) end in Foundation's `NSURLSession.data` completion closure, on a request that finished with neither a response
nor an error. The only custom `URLProtocol` in a release build is `DFURLProtocol` ("Bypass SNI Filtering"), registered
globally, so it serves the shared session that nearly every request uses. In `DFStreamEventHandler`:

1. The response was sent only from `.hasBytesAvailable`. A response with an empty body (204, `Content-Length: 0`, HEAD,
   304) raises no such event, so `endEncountered` went straight to `dfRequestDidFinishLoading`: a finish with no
   response. The same happened when the header made no `HTTPURLResponse`, and on a 3xx whose `Location` was missing or
   did not parse.
2. A failed trust check was reported and then ignored: the response, the data and the finish still followed, so a
   failure and a finish were both reported. The check ran only on the bytes-available path, so an empty body skipped it
   although chain validation is off for these streams (`DFRequest.init`).
3. `DFRequest.init` replaced every header with the cookie headers, dropping `Host` (added by `domainIPReplaced()`),
   `User-Agent` and `Content-Type`.

## Design

- One helper delivers the response, once. `endEncountered` calls it before anything finishes. `finish()` is only
  reached with a delivered response.
- A header that is incomplete or makes no response, and a `Location` that does not parse when no response was delivered,
  fail with `URLError(.badServerResponse)` and stop. A 3xx without a `Location` (a 304) is an answer like any other:
  delivered, then finished.
- Trust is evaluated before any response or redirect of an HTTPS request is delivered, on every path. A failure reports
  once, stops the request and returns, so nothing follows.
- The handler reads its stream through `DFStreamSource` (`InputStream` conforms) and takes its trust evaluator as a
  parameter, so tests drive it with a fake source and a recording delegate: no socket, no run loop.
- The cookie headers are merged into the request's headers (`setValue`, so the stored cookies win for `Cookie`).
  `Host` stays the original domain: `InputStream.create` sends it as `Host`, and `URLRequest.domain`, which the trust
  policy uses, reads it. Without it both fell back to the resolved IP.

## Tasks

1. `DFStreamHandler.swift`: the stream seam, the delivery helper, the failure helper, the trust check on every path, the
   rewritten `endEncountered`.
2. `DFRequest.swift`: the header merge.
3. Tests: `DFStreamEventHandlerTests` (empty body for several statuses, a 304, body then end, no response, incomplete
   header, stream error, 3xx with and without a usable `Location`, trust failure on the bytes, empty-body and redirect
   paths, trust evaluated once against the request's domain, plain HTTP); `DFRequestSemanticsTests` (the header merge,
   the Host and trust domain through `DFRequest`).

verify: `NetworkingFeatureTests`, the repository's lint.
