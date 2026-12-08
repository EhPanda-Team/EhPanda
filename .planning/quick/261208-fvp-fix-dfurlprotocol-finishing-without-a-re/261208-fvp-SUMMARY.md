---
quick_id: 261208-fvp
status: complete
commits:
  - d01da1e87
  - da19af91b
---

# Quick 261208-fvp: a domain-fronted request never finishes without a response

A request served by `DFURLProtocol` now ends with a response and then a finish, or with exactly one failure. It never
finishes alone, which is what Foundation's async `URLSession.data(for:)` traps on.

## What changed

`DFStreamEventHandler`:

- The response is delivered by `deliverResponseIfNeeded`, once, from `.hasBytesAvailable` and from `.endEncountered`
  before anything finishes. An empty body (204, `Content-Length: 0`, HEAD, 304) therefore still delivers its response.
- `finish()` is called only after a response was delivered. An incomplete header, a header that makes no
  `HTTPURLResponse`, and a 3xx whose `Location` does not parse (with no response delivered) fail with
  `URLError(.badServerResponse)` and stop the request. A 3xx with no `Location` at all is an answer (a 304 is one), so
  it is delivered and finished. A stream error at the end is reported as that error.
- Trust (`evaluateTrustIfNeeded`) is evaluated once per HTTPS request, before the first response or redirect is
  delivered, on the bytes path, the empty-body path and the redirect path. A failure reports once, stops the request and
  returns: no response, data, redirect or finish follows. Before, the failure was reported and delivery went on, and an
  empty body skipped the check altogether although certificate chain validation is switched off on these streams.
- Seams for tests: `DFStreamSource` (`InputStream` conforms, through `DFResponseHead`, the stream's header as a value)
  and an injectable trust evaluator. Production still builds the handler with `init(request:)`.

`DFRequest.init` merges the cookie headers into the request's headers instead of replacing them, and the stored cookies
win for `Cookie`.

## Host and the trust domain

`domainIPReplaced()` swaps the URL host for a resolved IP and adds `Host: <original domain>`. `InputStream.create` sends
the request's headers as they are and adds `host` from `request.domain` only when there is no `Host` field. The trust
check binds the certificate to `request.domain`, which reads the `Host` field before it falls back to the URL host.
With the old replacement, a request with cookie storage lost `Host`: the stream sent `Host: <resolved IP>` and the
certificate was checked against the IP, which no certificate names, so such a check could only fail (and, with the old
fall-through, was reported and ignored). After the merge `Host` is the original domain on both: the origin sees the
right virtual host, the trust policy is `SecPolicyCreateSSL(true, <original domain>)`, and the connection still goes to
the IP with no SNI for the censored name. `DFRequestSemanticsTests` pins this through `DFRequest` itself.

## Tests

`NetworkingFeatureTests` (the FeatureTests plan on an iOS 27.2 iPhone simulator of its own): 190 tests, all passed.
New: `DFStreamEventHandlerTests` (21 cases with the parameterised ones) and two in `DFRequestSemanticsTests`. Compiler
warnings in that build: 0; SwiftLint over `NetworkingFeature` and its tests with `--strict`: no finding. The lint gate
over every target runs once on the branch's final tree.

## Not verified

- A real stream: the tests use a fake source. Whether `kCFStreamPropertySSLPeerTrust` is still readable at
  `.endEncountered` of a real CFReadStream is not proven here; the check fails closed, so a source that has no trust
  there fails the request instead of delivering an unevaluated response.
- `CFHTTPMessage.httpResponse()` builds its response from `CFHTTPMessageCopyRequestURL`; whether that is set on a
  response header of a real stream is as before (a header that makes no response now fails instead of finishing).
- That the launch loop's trigger is this path; the fix covers every path that finished without a response.
