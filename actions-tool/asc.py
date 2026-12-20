#!/usr/bin/env python3
"""A small App Store Connect API client for the AltStore PAL build (the `AltStorePAL` job of `marketplace-upload.yml`)
and its publication (the `ProcessADP` job of `publish-pal.yml`).

It makes the calls those jobs need and nothing else (Phase 20 D-07, D-21; App Store Connect OpenAPI 4.6). Before the
archive it checks that the build number is still unused. After the export it uploads the `.ipa` through the Build Upload
API and waits until App Store Connect has taken it (owner decisions, 2026-11-26). When the run submits (the release
path; owner decisions, 2026-11-26), it then waits until App Store Connect has processed the build, creates or reuses the
version with review type Notarization, fills What's New for each of its localizations from that language's section of
the release notes, attaches the build and submits it for notarization. Once Apple has accepted a version for
notarization, `publish-pal.yml` reads the ID of the alternative distribution package (ADP) Apple made for it (owner
decisions, 2026-11-30). The standard library and `openssl` are all it uses, so a release job holding signing secrets
installs nothing.

Usage:
  asc.py check-build --app <id> --version <x.y.z> --build <n>
      fails if build <n> of version <x.y.z> was uploaded before (build numbers are single-use)
  asc.py upload --app <id> --version <x.y.z> --build <n> --ipa <file> [--timeout <s>] [--interval <s>]
      uploads the .ipa as build <n> of version <x.y.z> through the Build Upload API, each part to the storage URL
      App Store Connect gives for it, then waits until the upload is COMPLETE and prints its ID; fails on FAILED,
      listing every error and warning Apple gives, or on timeout
  asc.py wait-build --app <id> --version <x.y.z> --build <n> [--timeout <s>] [--interval <s>]
      waits until the uploaded build is VALID and prints its ID; fails on INVALID, FAILED or timeout
  asc.py ensure-version --app <id> --version <x.y.z>
      prints the ID of the editable iOS version <x.y.z>, creating it with review type NOTARIZATION and release
      type AFTER_APPROVAL if there is none (Apple refuses a manual release setting for a notarization version).
      A version that exists is reused, never an error: it is looked up by its version string and, failing that,
      among all the app's iOS versions; a create that App Store Connect refuses with 409 (the version is there
      after all) reads the versions again and reuses the one it finds. An existing editable version with another
      review type or release type is switched to NOTARIZATION and AFTER_APPROVAL (one PATCH with only what
      differs; none if it is right) and reused; a version that is no longer editable (in review, accepted,
      released) is refused, since it cannot take a build
  asc.py whats-new --version-id <id> --notes <file>
      writes each of the version's localizations' What's New from that language's section of the notes file
      (ReleaseNotes/<version>.md); refuses, before writing anything, a localization whose language has no section
  asc.py attach-build --version-id <id> --build-id <id>
      sets the version's build
  asc.py submit --app <id> --version-id <id>
      adds the version to the app's open review submission (creating one if needed), submits it and prints the
      submission's ID; refuses an open submission that holds any item besides this version, since submitting sends
      every item to review
  asc.py adp-id --app <id> --version <x.y.z>
      prints the ID of the alternative distribution package (ADP) of iOS version <x.y.z>, a bare UUID; fails, naming
      the version, while Apple has not accepted it yet (no ADP)

The `--app` ID is the app's Apple ID in App Store Connect, the same number as the PAL source's `marketplaceID`.

Environment:
  APP_STORE_CONNECT_KEY_ID    the ID of an individual API key (owner decision, 2026-11-26)
  ASC_KEY_PATH                the key's `.p8` file
  ASC_CALL_RECORD             optional: a file each call is appended to as one JSON line
  ASC_BASE_URL                optional: the API's base URL (tests point it at a local fake)

Each call is logged on stderr as `ASC <method> <path> <status> key=<id>` and, with ASC_CALL_RECORD, recorded as
{"method", "path", "status", "keyID"}: the run's record of which key made each call (D-21). Each part of an upload goes
to the storage URL App Store Connect gave for it, with only the headers it listed and never the API token; it is
logged as `UPLOAD PUT <url> <status> part=<n>` and recorded as {"method", "url", "status", "part"}, the URL without
its query, which holds the URL's signature. No token, key, query or body is ever logged or recorded. Results (IDs) go
to stdout, one per line.

A read is sent again after a lost connection, a 429 or a server error. The PATCH of `whats-new` and of `attach-build`
sets a fixed value, so it is sent again after a lost connection (not after an answer). A create is never sent twice.
The submit PATCH is not sent blindly again either: after a lost connection `submit` reads the submission, counts a
submitted one as done, and sends the call once more only if the submission is still open.
A certificate that does not verify (a bad chain, a TLS-intercepting proxy) is never sent again: it fails at once.

A list that goes on (`links.next`) is read to its end, and only at the API's own host. An error answer is shown with
Apple's code, title and detail and, when it has them, the errors associated with other resources
(`meta.associatedErrors`) that say why it was refused.

The client refuses every endpoint outside `ALLOWED`, which holds exactly the calls these commands make. In particular it
can never create an app, bundle ID, certificate, profile, user or key: those are account actions for the collaborator
(D-07). It reads a version's ADP and can never create one: Apple makes it when it accepts the version. An upload's parts
go only to the URLs App Store Connect returned for that upload in the same run, and only over https.
"""

import argparse
import base64
import contextlib
import dataclasses
import hashlib
import http.client
import json
import math
import os
import re
import ssl
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import altstore_languages
import release_notes

DEFAULT_BASE_URL = "https://api.appstoreconnect.apple.com"
# Apple refuses a token that expires more than 20 minutes (1200 seconds) after it was issued, by Apple's clock. 18
# minutes leaves two for a runner clock that runs ahead of Apple's: `exp` must not land too late.
TOKEN_LIFETIME = 1080
TOKEN_REFRESH = 900  # A long wait gets a new token well before the old one expires.
# The only hosts a local fake may use: an http API base URL, and then http upload URLs, are allowed only on these (the
# tests).
LOCAL_HOSTS = ("127.0.0.1", "localhost", "::1")
# How long one part of an upload may take.
PART_TIMEOUT = 300
# A header App Store Connect lists for a part: an HTTP token as its name and a value on one line.
HEADER_NAME = re.compile(r"[!#$%&'*+.^_`|~0-9A-Za-z-]+")
# A part is the same bytes to the same URL, so it is sent again as a read is.
PART_ATTEMPTS = 3
# The longest --timeout or --interval taken, a week: time.sleep fails for a larger one.
MAX_SECONDS = 604800
# How many polls in a row may fail in transit before the wait gives up. The state a poll waits for (an upload taken, a
# build processed) is decided on Apple's side, and the upload it follows cannot be made again.
POLL_FAILURES = 3
# How many pages of a list a command reads before it gives up: a list that long is not the one it was made for.
MAX_PAGES = 20

# The only endpoints this client may call, as (method, path pattern): exactly what the commands below call. An ID in a
# path is letters, digits and hyphens, so it can never add a segment or a query.
ALLOWED = [
    ("GET", r"^/v1/builds$"),
    ("POST", r"^/v1/buildUploads$"),
    ("POST", r"^/v1/buildUploadFiles$"),
    ("PATCH", r"^/v1/buildUploadFiles/[A-Za-z0-9-]+$"),
    ("GET", r"^/v1/buildUploads/[A-Za-z0-9-]+$"),
    ("GET", r"^/v1/apps/[0-9]+/appStoreVersions$"),
    ("POST", r"^/v1/appStoreVersions$"),
    ("PATCH", r"^/v1/appStoreVersions/[A-Za-z0-9-]+$"),
    ("GET", r"^/v1/appStoreVersions/[A-Za-z0-9-]+/appStoreVersionLocalizations$"),
    ("PATCH", r"^/v1/appStoreVersionLocalizations/[A-Za-z0-9-]+$"),
    ("PATCH", r"^/v1/appStoreVersions/[A-Za-z0-9-]+/relationships/build$"),
    ("GET", r"^/v1/reviewSubmissions$"),
    ("POST", r"^/v1/reviewSubmissions$"),
    ("GET", r"^/v1/reviewSubmissions/[A-Za-z0-9-]+$"),
    ("GET", r"^/v1/reviewSubmissions/[A-Za-z0-9-]+/items$"),
    ("POST", r"^/v1/reviewSubmissionItems$"),
    ("PATCH", r"^/v1/reviewSubmissions/[A-Za-z0-9-]+$"),
    ("GET", r"^/v1/appStoreVersions/[A-Za-z0-9-]+/alternativeDistributionPackage$"),
]

# Version states in which a version can still take a build and be submitted.
EDITABLE_VERSION_STATES = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED",
                           "INVALID_BINARY"}
# Review submission states: the open one that can still take items, and those that block a new submission.
OPEN_SUBMISSION_STATE = "READY_FOR_REVIEW"
BUSY_SUBMISSION_STATES = ["WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES", "CANCELING", "COMPLETING"]
# The states a submission is in once it has been submitted (and not cancelled): what a re-read after a lost submit
# call must show for the submission to count as submitted.
SUBMITTED_STATES = {"WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES", "COMPLETING", "COMPLETE"}
# App Store Connect's limit for a version's What's New, checked before anything is written.
WHATS_NEW_LIMIT = 4000
# What the Build Upload API is told about the .ipa, as Xcode's own upload of 3.1.0 (164) told it.
IPA_ASSET_TYPE = "ASSET"
IPA_UTI = "com.apple.ipa"
# An ADP ID as App Store Connect and AltStore give it: a bare UUID. adp-id prints nothing else, so nothing else can
# reach the workflow's outputs or AltStore.
ADP_ID_PATTERN = re.compile(r"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}")


class AscError(Exception):
    """A call or check that failed. `status` is the HTTP status of the answer that refused a call, or None when no
    answer did (a lost connection, a path off the allow-list, a check of this client's own)."""

    def __init__(self, message, status=None):
        super().__init__(message)
        self.status = status


class AscTransientError(AscError):
    """A call that may well succeed when it is made again: the connection failed, or the server answered 429 or with a
    server error. A poll for a state the server has already decided survives a few of these in a row (`Tolerance`)."""


def untrusted_certificate(error):
    """The `ssl.SSLCertVerificationError` behind a failed call (urllib wraps it in a URLError), or None. A certificate
    that does not verify (an unknown issuer, a wrong host, a bad date, a TLS-intercepting proxy) is not a lost
    connection: it fails the same way each time, so it is neither sent again nor tolerated."""
    for candidate in (error, getattr(error, "reason", None)):
        if isinstance(candidate, ssl.SSLCertVerificationError):
            return candidate
    return None


def certificate_failure(what, error):
    # OpenSSL sets `verify_message` and `reason` on the errors it raises; an error made any other way may lack both,
    # and then its own text is the best detail there is. Some of OpenSSL's messages end in a period (a host mismatch
    # does), which the parentheses below would leave stranded.
    detail = (getattr(error, "verify_message", None) or getattr(error, "reason", None)
              or (str(error) if error.args else None) or "no reason given").rstrip(".")
    return AscError(f"{what} failed: its TLS certificate could not be verified ({detail}). That does not pass with "
                    f"time, so it was not tried again; check the runner's clock and trust store and any proxy that "
                    f"intercepts TLS.")


def allowed(method, path):
    return any(method == allowed_method and re.fullmatch(pattern, path) for allowed_method, pattern in ALLOWED)


# Token

def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def der_to_raw(der):
    """The JWT form (`r || s`, 32 bytes each) of an ECDSA P-256 signature in DER, as `openssl dgst` writes it."""
    def length_at(index):
        if index >= len(der):
            raise AscError("The signature is truncated.")
        first = der[index]
        if first < 0x80:
            return first, index + 1
        count = first & 0x7F
        if count == 0 or count > 2 or index + 1 + count > len(der):
            raise AscError("The signature has a bad length.")
        return int.from_bytes(der[index + 1:index + 1 + count], "big"), index + 1 + count

    if len(der) < 2 or der[0] != 0x30:
        raise AscError("The signature is not a DER sequence.")
    length, index = length_at(1)
    if index + length != len(der):
        raise AscError("The signature's length does not match its content.")
    parts = []
    for _ in range(2):
        if index >= len(der) or der[index] != 0x02:
            raise AscError("The signature does not hold two integers.")
        length, index = length_at(index + 1)
        value = der[index:index + length].lstrip(b"\x00")
        if index + length > len(der) or len(value) > 32:
            raise AscError("The signature's integers are out of range.")
        parts.append(value.rjust(32, b"\x00"))
        index += length
    if index != len(der):
        raise AscError("The signature has trailing bytes.")
    return parts[0] + parts[1]


def make_token(key_id, key_path, now=None):
    """An ES256 token for an individual App Store Connect API key, signed by `openssl` with the `.p8` key. An
    individual key's token has no `iss` and carries `"sub": "user"` (Apple, "Generating tokens for API requests";
    owner decision, 2026-11-26)."""
    now = int(time.time()) if now is None else int(now)
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    claims = {"sub": "user", "iat": now, "exp": now + TOKEN_LIFETIME, "aud": "appstoreconnect-v1"}
    signing_input = (b64url(json.dumps(header, separators=(",", ":")).encode()) + "." +
                     b64url(json.dumps(claims, separators=(",", ":")).encode()))
    try:
        result = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path], input=signing_input.encode(),
                                capture_output=True)
    except OSError:
        # Not found, or not allowed to run. The message names the tool, not the key's path.
        raise AscError("openssl could not be run to sign the token; is it installed and on PATH?") from None
    if result.returncode != 0 or not result.stdout:
        # openssl's message names the file at most; it never prints the key.
        raise AscError("openssl could not sign the token with the key at ASC_KEY_PATH.")
    return signing_input + "." + b64url(der_to_raw(result.stdout))


class TokenSource:
    def __init__(self, key_id, key_path):
        self.key_id, self.key_path = key_id, key_path
        self.token, self.made = None, 0.0

    def __call__(self):
        if self.token is None or time.time() - self.made > TOKEN_REFRESH:
            self.token, self.made = make_token(self.key_id, self.key_path), time.time()
        return self.token


# HTTP

class Client:
    def __init__(self, base_url, token, key_id, record, log):
        try:
            parsed = urllib.parse.urlsplit(base_url)
            _ = parsed.port
        except ValueError:
            # The message names the variable, not its value.
            raise AscError("ASC_BASE_URL is not a valid URL.") from None
        if not base_url.isascii() or re.search(r"[\x00-\x20\x7f]", base_url) or not parsed.hostname:
            raise AscError("ASC_BASE_URL is not a valid URL.")
        local = parsed.scheme == "http" and parsed.hostname in LOCAL_HOSTS
        if parsed.scheme != "https" and not local:
            raise AscError(f"The API base URL must use https (got {parsed.scheme}://{parsed.hostname}).")
        self.base_url = base_url.rstrip("/")
        self.local = local
        self.token, self.key_id, self.record, self.log = token, key_id, record, log

    def write_record(self, entry):
        """Appends one call to the record (ASC_CALL_RECORD), the evidence of what was sent. A record that cannot be
        written ends the run, with a message that names the variable, not its path."""
        if not self.record:
            return
        try:
            with open(self.record, "a", encoding="utf-8") as handle:
                handle.write(json.dumps(entry) + "\n")
        except OSError:
            raise AscError("ASC_CALL_RECORD cannot be written; check that its folder exists and is writable.") from None

    def note(self, method, path, status):
        self.log(f"ASC {method} {path} {status} key={self.key_id}")
        self.write_record({"method": method, "path": path, "status": status, "keyID": self.key_id})

    def note_part(self, part, status):
        self.log(f"UPLOAD PUT {part.public} {status} part={part.number}")
        self.write_record({"method": "PUT", "url": part.public, "status": status, "part": part.number})

    def request(self, method, path, query=None, body=None, attempts=3, repeatable=False):
        """One API call. A read is sent again after a lost connection, a 429 or a server error, at most `attempts`
        times in all. A PATCH that sets a fixed value, so that sending it twice is the same as sending it once, passes
        `repeatable=True` and is sent again after a lost connection only: after a 429 or a server error the caller
        learns of the refusal. A create (POST) is never sent twice, whatever `repeatable` says, and neither is a PATCH
        that is not marked."""
        resend_after_loss = method == "GET" or (method == "PATCH" and repeatable)
        if not allowed(method, path):
            raise AscError(f"{method} {path} is not on the client's allow-list.")
        url = self.base_url + path
        if query:
            url += "?" + urllib.parse.urlencode(query)
        data = json.dumps(body).encode() if body is not None else None
        for attempt in range(1, attempts + 1):
            request = urllib.request.Request(url, data=data, method=method)
            request.add_header("Authorization", "Bearer " + self.token())
            request.add_header("Accept", "application/json")
            if data is not None:
                request.add_header("Content-Type", "application/json")
            try:
                with urllib.request.urlopen(request, timeout=60) as response:
                    status, raw = response.status, response.read()
            except urllib.error.HTTPError as error:
                status = error.code
                try:
                    raw = error.read()
                except (OSError, http.client.HTTPException):
                    raw = b""
            except (urllib.error.URLError, http.client.HTTPException, OSError) as error:
                # urllib hands a failure after the request went out on as it is (RemoteDisconnected, a reset, a read
                # timeout, IncompleteRead), not as a URLError: it is the same lost connection.
                self.note(method, path, 0)
                certificate = untrusted_certificate(error)
                if certificate is not None:
                    raise certificate_failure(f"{method} {path}", certificate) from None
                if resend_after_loss and attempt < attempts:
                    time.sleep(attempt * 5)
                    continue
                reason = getattr(error, "reason", None) or error
                raise AscTransientError(f"{method} {path} failed: {reason}") from None
            self.note(method, path, status)
            transient = status == 429 or status >= 500
            # Only a read is sent again after an answer; a create is never sent twice.
            if method == "GET" and transient and attempt < attempts:
                time.sleep(attempt * 5)
                continue
            try:
                payload = json.loads(raw) if raw else None
            except ValueError:
                # A proxy's HTML page, for one: the status still tells what happened.
                if status < 400:
                    raise AscError(f"{method} {path} returned {status} with a body that is not JSON.") from None
                payload = None
            if payload is not None and not isinstance(payload, dict):
                if status < 400:
                    raise AscError(f"{method} {path} returned {status} with a body that is not a JSON object.")
                payload = None
            if status >= 400:
                raise (AscTransientError if transient else AscError)(
                    f"{method} {path} returned {status}: {describe_errors(payload)}", status=status)
            return payload
        raise AscError(f"{method} {path} failed after {attempts} attempts.")

    def link_target(self, link):
        """The path and query of a `links.next` URL, for `request`. It must be on the API's own scheme and host: a link
        to anywhere else is refused, since the next call would carry the API token there."""
        try:
            parsed = urllib.parse.urlsplit(link) if isinstance(link, str) else None
        except ValueError:
            # A string that is not a URL, such as "https://[bad/x": refused like a link to somewhere else.
            parsed = None
        base = urllib.parse.urlsplit(self.base_url)
        if (parsed is None or (parsed.scheme, parsed.netloc.lower()) != (base.scheme, base.netloc.lower())
                or not parsed.path.startswith(base.path + "/")):
            where = f"{parsed.scheme}://{parsed.netloc}" if parsed is not None and parsed.netloc else "somewhere else"
            raise AscError(f"App Store Connect's next-page link goes to {where}, not to the API at {base.scheme}://"
                           f"{base.netloc}; it was not followed.")
        try:
            query = urllib.parse.parse_qsl(parsed.query, keep_blank_values=True)
            # The call encodes it again (`urlencode`), which fails for a lone surrogate that a JSON string can carry.
            urllib.parse.urlencode(query)
            return parsed.path[len(base.path):], query
        except (ValueError, UnicodeError):
            raise AscError("App Store Connect's next-page link has a query that cannot be read; it was not "
                           "followed.") from None

    def list_all(self, path, query=None, max_pages=MAX_PAGES):
        """Every entry of a list, reading the page after the one just read as long as it gives a `links.next`."""
        items, pages = [], 0
        while True:
            payload = self.request("GET", path, query)
            pages += 1
            items.extend(entries_of(payload))
            link = link_next(payload)
            if not link:
                return items
            if pages >= max_pages:
                raise AscError(f"GET {path} goes on after {pages} pages; stopped reading it.")
            path, query = self.link_target(link)

    def send_part(self, part, data):
        """PUTs one part to the storage URL App Store Connect gave for it: only the headers it listed, plus Host and
        Content-Length when it did not list them, and never the API token. No redirect is followed, and the reply's
        body is never shown: a storage error can echo the signature. 429, a server error or a lost connection get the
        part sent again, at most PART_ATTEMPTS times."""
        parsed = urllib.parse.urlsplit(part.url)
        target = (parsed.path or "/") + ("?" + parsed.query if parsed.query else "")
        listed = {name.lower() for name, _ in part.headers}
        # A part is sent again on 429, a server error or a lost connection, like a read; any other refusal is final.
        for attempt in range(1, PART_ATTEMPTS + 1):
            if parsed.scheme == "https":
                connection = http.client.HTTPSConnection(parsed.hostname, parsed.port, timeout=PART_TIMEOUT,
                                                         context=ssl.create_default_context())
            else:
                connection = http.client.HTTPConnection(parsed.hostname, parsed.port, timeout=PART_TIMEOUT)
            lost = None
            try:
                connection.putrequest("PUT", target, skip_host=True, skip_accept_encoding=True)
                if "host" not in listed:
                    connection.putheader("Host", parsed.netloc)
                for name, value in part.headers:
                    connection.putheader(name, value)
                if "content-length" not in listed:
                    connection.putheader("Content-Length", str(len(data)))
                connection.endheaders(message_body=data)
                response = connection.getresponse()
                response.read()
                status = response.status
            except (OSError, http.client.HTTPException) as error:
                certificate = untrusted_certificate(error)
                if certificate is not None:
                    self.note_part(part, 0)
                    raise certificate_failure(f"PUT {part.public}", certificate) from None
                lost, status = error, 0
            except UnicodeError:
                # `upload_parts` refuses what cannot be encoded before any part is sent; this is the defence for what
                # it did not foresee (a host that cannot be encoded, say). Sending it again would fail the same way.
                self.note_part(part, 0)
                raise AscError(f"PUT {part.public} could not be sent: its URL or a header cannot be encoded. The "
                               f"file was not marked uploaded.") from None
            finally:
                connection.close()
            self.note_part(part, status)
            if lost is None and 200 <= status < 300:
                return
            if lost is None and status != 429 and status < 500:
                raise AscError(f"PUT {part.public} returned {status}; the file was not marked uploaded.")
            if attempt < PART_ATTEMPTS:
                time.sleep(attempt * 5)
        if lost is not None:
            raise AscError(f"PUT {part.public} failed {PART_ATTEMPTS} times ({type(lost).__name__}); the file was "
                           f"not marked uploaded.")
        raise AscError(f"PUT {part.public} returned {status} {PART_ATTEMPTS} times; the file was not marked "
                       f"uploaded.")


def describe_errors(payload):
    errors = payload.get("errors") if isinstance(payload, dict) else None
    if not isinstance(errors, list):
        return "no details"
    parts = [describe_error(error) for error in errors if isinstance(error, dict)]
    return "; ".join(part for part in parts if part) or "no details"


def error_text(error):
    return " ".join(str(error.get(key)) for key in ("code", "title", "detail") if error.get(key))


def describe_error(error):
    """One error of an answer: its code, title and detail, then, when Apple gives them, the errors it associates with
    other resources (`meta.associatedErrors`: a resource path mapped to a list of errors), which hold the reason a call
    such as adding a version to a review submission was refused. Only what Apple's answer holds is shown."""
    text = error_text(error)
    meta = error.get("meta")
    associated = meta.get("associatedErrors") if isinstance(meta, dict) else None
    if not isinstance(associated, dict):
        return text
    entries = []
    for resource, listed in associated.items():
        if isinstance(listed, dict):
            listed = [listed]
        reasons = [error_text(entry) for entry in listed if isinstance(entry, dict)] if isinstance(listed, list) else []
        reasons = [reason for reason in reasons if reason]
        if reasons:
            entries.append(f"{resource}: {' | '.join(reasons)}")
    if not entries:
        return text
    detail = "associated errors: " + "; ".join(entries)
    return f"{text} ({detail})" if text else detail


# Everything App Store Connect answers is read through these, never with a bare `or` default after `.get(...)`, which
# passes a truthy value of another type on: a list or a string where an object is expected ends in a traceback instead
# of a message.

def object_of(value):
    """`value` if it is an object, else an empty one."""
    return value if isinstance(value, dict) else {}


def list_of(value):
    """`value` if it is a list, else an empty one."""
    return value if isinstance(value, list) else []


def data_of(answer):
    """The `data` of an answer for one resource; empty unless it is an object, so a reader of it never meets a list."""
    return object_of(object_of(answer).get("data"))


def attributes_of(item):
    """A listed resource's attributes; empty for an entry of an unexpected shape, which is then not a usable match."""
    return object_of(object_of(item).get("attributes"))


def entries_of(answer):
    """The `data` of an answer for a list of resources; empty unless it is a list."""
    return list_of(object_of(answer).get("data"))


def link_next(answer):
    """The `links.next` of an answer, or None."""
    return object_of(object_of(answer).get("links")).get("next")


def resource_id(item, problem):
    """The `id` of a resource as App Store Connect gives it, listed or just created: a version, a build, a build upload
    and its file, a localization, a review submission. It must be a non-empty string, and it is checked before any
    later call or print: a missing ID would otherwise end in a traceback, and a null one would go on as the text
    "None", which the allow-list's ID pattern accepts. It must also have the form of an ID, letters, digits and
    hyphens (the allow-list's pattern for a path segment): an ID is printed for the workflow to write to its outputs,
    where a line break or an `=` would forge another output. `problem` is the message a resource without one fails
    with."""
    value = item.get("id") if isinstance(item, dict) else None
    if not isinstance(value, str) or not re.fullmatch(r"[A-Za-z0-9-]+", value):
        raise AscError(problem)
    return value


def created_resource(answer, problem):
    """The `data` of the answer to a create: the resource App Store Connect made, which must be a JSON object.
    `problem` is the message an answer without one fails with."""
    data = answer.get("data") if isinstance(answer, dict) else None
    if not isinstance(data, dict):
        raise AscError(problem)
    return data


class Tolerance:
    """Lets a poll survive a few failed attempts in a row. A call that fails in transit (`AscTransientError`) is
    logged and answers None; the one after `limit` failures in a row is raised. Any other error is raised at once, and
    a poll that goes through starts the count again."""

    def __init__(self, log, limit=POLL_FAILURES):
        self.log, self.limit, self.failed = log, limit, 0

    def __call__(self, call):
        try:
            result = call()
        except AscTransientError as error:
            self.failed += 1
            if self.failed > self.limit:
                raise
            self.log(f"The poll failed ({self.failed} of {self.limit} tolerated in a row): {error}")
            return None
        self.failed = 0
        return result


# Upload

@dataclasses.dataclass(frozen=True)
class Part:
    """One upload operation, checked: the byte range it takes, where it goes and the headers App Store Connect listed
    for it. `public` is the URL without its query, for the log, the record and errors."""
    number: int
    offset: int
    length: int
    url: str
    public: str
    headers: tuple


def check_part_url(url, local):
    """The URL of an upload operation without its query (the query holds the signature), or AscError. It must use
    https; http is allowed only on a loopback host, and only while the API itself is a local fake (`local`)."""
    if not isinstance(url, str):
        raise AscError("An upload operation has no URL. Nothing was uploaded.")
    # A request line is ASCII with no space or control character: http.client refuses anything else, and it would do so
    # mid-upload, after earlier parts were sent. The message does not repeat the URL: its query holds the signature.
    if not url.isascii() or re.search(r"[\x00-\x20\x7f]", url):
        raise AscError("An upload operation's URL is not a valid URL. Nothing was uploaded.")
    try:
        parsed = urllib.parse.urlsplit(url)
    except ValueError:
        # The message does not repeat the URL: its query holds the signature.
        raise AscError("An upload operation's URL is not a valid URL. Nothing was uploaded.") from None
    if parsed.username or parsed.password:
        raise AscError("An upload operation's URL carries a user name or password. Nothing was uploaded.")
    if not parsed.hostname:
        raise AscError("An upload operation's URL has no host. Nothing was uploaded.")
    try:
        _ = parsed.port
    except ValueError:
        raise AscError("An upload operation's URL has a bad port. Nothing was uploaded.") from None
    if parsed.scheme != "https" and not (local and parsed.scheme == "http" and parsed.hostname in LOCAL_HOSTS):
        raise AscError(f"An upload operation's URL must use https, not {parsed.scheme or 'no scheme'} on "
                       f"{parsed.hostname}. Nothing was uploaded.")
    return f"{parsed.scheme}://{parsed.netloc}{parsed.path}"


def latin1(value):
    """True if `value` can be sent as a header value, which http.client encodes as Latin-1."""
    try:
        value.encode("latin-1")
    except UnicodeEncodeError:
        return False
    return True


def upload_parts(operations, size, local):
    """The upload operations App Store Connect gave for a file of `size` bytes, checked before any byte is sent, in
    file order."""
    if not isinstance(operations, list) or not operations:
        raise AscError("App Store Connect gave no upload operations for the file. Nothing was uploaded.")
    checked = []
    for number, item in enumerate(operations, start=1):
        if not isinstance(item, dict):
            raise AscError(f"Upload operation {number} is not an object. Nothing was uploaded.")
        method = item.get("method")
        if method != "PUT":
            raise AscError(f"Upload operation {number} asks for {method!r}; only PUT is sent. Nothing was uploaded.")
        offset, length = item.get("offset"), item.get("length")
        if type(offset) is not int or offset < 0 or type(length) is not int or length <= 0:
            raise AscError(f"Upload operation {number} has no usable byte range. Nothing was uploaded.")
        url = item.get("url")
        public = check_part_url(url, local)
        listed = item.get("requestHeaders")
        if listed is not None and not isinstance(listed, list):
            raise AscError(f"Upload operation {number} lists its headers in an unknown form. Nothing was uploaded.")
        headers = []
        for header in list_of(listed):
            name = header.get("name") if isinstance(header, dict) else None
            value = header.get("value") if isinstance(header, dict) else None
            if (not isinstance(name, str) or not HEADER_NAME.fullmatch(name) or not isinstance(value, str)
                    or not latin1(value) or any(character in value for character in "\r\n\0")):
                raise AscError(f"Upload operation {number} lists a header that cannot be sent. "
                               f"Nothing was uploaded.")
            if name.lower() == "content-length" and value != str(length):
                raise AscError(f"Upload operation {number} gives a Content-Length other than its length. "
                               f"Nothing was uploaded.")
            headers.append((name, value))
        checked.append((offset, length, url, public, tuple(headers)))
    checked.sort(key=lambda entry: entry[0])
    end = 0
    for offset, length, _, _, _ in checked:
        if offset != end:
            raise AscError(f"The upload operations do not meet: one ends at byte {end}, the next starts at "
                           f"{offset}. Nothing was uploaded.")
        end = offset + length
    if end != size:
        raise AscError(f"The upload operations cover {end} of the file's {size} bytes. Nothing was uploaded.")
    return [Part(number=number, offset=offset, length=length, url=url, public=public, headers=headers)
            for number, (offset, length, url, public, headers) in enumerate(checked, start=1)]


def issue_entries(details, kind):
    """The entries of an upload's `errors`, `warnings` or `infos` that are objects; anything else is skipped."""
    return [entry for entry in list_of(object_of(details).get(kind)) if isinstance(entry, dict)]


def describe_upload_issues(details):
    kinds = []
    for kind in ("errors", "warnings"):
        entries = issue_entries(details, kind)
        if entries:
            kinds.append(f"{kind}: " + "; ".join(f"{entry.get('code')}: {entry.get('description')}"
                                                 for entry in entries))
    return " ".join(kinds) or "Apple gave no errors or warnings."


# Commands

def find_builds(client, app, version, build=None):
    query = {"filter[app]": app, "filter[preReleaseVersion.version]": version, "limit": "200"}
    if build is not None:
        query["filter[version]"] = build
    return entries_of(client.request("GET", "/v1/builds", query))


def check_build(client, args):
    builds = find_builds(client, args.app, args.version)
    # A build without a number cannot be the one asked for, and cannot be listed.
    numbers = [number for number in (attributes_of(item).get("version") for item in builds)
               if isinstance(number, str) and number]
    if args.build in numbers:
        raise AscError(f"Build {args.build} of version {args.version} was already uploaded to App Store Connect; "
                       f"build numbers are single-use. Bump the build number and release again.")
    listed = ", ".join(sorted(numbers, key=lambda n: int(n) if re.fullmatch(r"[0-9]{1,18}", n) else 0)) or "none"
    print(f"Build {args.build} of version {args.version} is new to App Store Connect (listed: {listed}).",
          file=sys.stderr)


def upload(client, args, sleep=time.sleep):
    """Owner decision 2 (2026-11-26): the build goes up through the Build Upload API, not xcodebuild or altool. Only
    the .ipa is sent (ASSET, com.apple.ipa), part by part as App Store Connect's upload operations say, with the MD5
    checksums of the file and of its parts; then the build upload is polled until App Store Connect reports it
    COMPLETE or FAILED."""
    if not os.path.isfile(args.ipa) or os.path.getsize(args.ipa) <= 0:
        raise AscError(f"{args.ipa} is not a file with content.")
    if not os.access(args.ipa, os.R_OK):
        raise AscError(f"{args.ipa} cannot be read. Nothing was uploaded.")
    size = os.path.getsize(args.ipa)
    body = {"data": {"type": "buildUploads",
                     "attributes": {"cfBundleShortVersionString": args.version, "cfBundleVersion": args.build,
                                    "platform": "IOS"},
                     "relationships": {"app": {"data": {"type": "apps", "id": args.app}}}}}
    what = f"the build upload of {args.version} ({args.build})"
    created = created_resource(client.request("POST", "/v1/buildUploads", body=body),
                               f"App Store Connect created {what}, but its answer holds no upload. Nothing was "
                               f"uploaded.")
    upload_id = resource_id(created, f"App Store Connect created {what}, but its answer gives it no ID. Nothing was "
                                     f"uploaded.")
    print(f"Created build upload {upload_id} for {args.version} ({args.build}).", file=sys.stderr)
    body = {"data": {"type": "buildUploadFiles",
                     "attributes": {"assetType": IPA_ASSET_TYPE, "fileName": os.path.basename(args.ipa),
                                    "fileSize": size, "uti": IPA_UTI},
                     "relationships": {"buildUpload": {"data": {"type": "buildUploads", "id": upload_id}}}}}
    created = created_resource(client.request("POST", "/v1/buildUploadFiles", body=body),
                               f"App Store Connect created the file of {what}, but its answer holds no file. Nothing "
                               f"was uploaded.")
    file_id = resource_id(created, f"App Store Connect created the file of {what}, but its answer gives it no ID. "
                                   f"Nothing was uploaded.")
    parts = upload_parts(attributes_of(created).get("uploadOperations"), size, client.local)
    whole, digests = hashlib.md5(usedforsecurity=False), []
    def unreadable(error):
        return AscError(f"{args.ipa} could not be read ({error.strerror or type(error).__name__}); the file was not "
                        f"marked uploaded.")

    with contextlib.ExitStack() as stack:
        try:
            handle = stack.enter_context(open(args.ipa, "rb"))
        except OSError as error:
            raise unreadable(error) from None
        for part in parts:
            try:
                handle.seek(part.offset)
                data = handle.read(part.length)
            except OSError as error:
                raise unreadable(error) from None
            if len(data) < part.length:
                raise AscError(f"{args.ipa} changed while it was uploaded; the file was not marked uploaded.")
            whole.update(data)
            digests.append(hashlib.md5(data, usedforsecurity=False).digest())
            client.send_part(part, data)
    # As Xcode's own upload reported them: the composite is the MD5 of the parts' raw MD5 digests, the part count and
    # the part size (the whole size for one part).
    composite = hashlib.md5(b"".join(digests), usedforsecurity=False).hexdigest()
    body = {"data": {"type": "buildUploadFiles", "id": file_id, "attributes": {
        "uploaded": True,
        "sourceFileChecksums": {"file": {"algorithm": "MD5", "hash": whole.hexdigest()},
                                "composite": {"algorithm": "MD5",
                                              "hash": f"{composite}-{len(parts)}-{parts[0].length}"}}}}}
    client.request("PATCH", f"/v1/buildUploadFiles/{file_id}", body=body)
    deadline = time.monotonic() + args.timeout
    last = None
    tolerate = Tolerance(client.log)
    while True:
        # The file is already uploaded and marked, which cannot be done again: a few lost polls do not end the run.
        payload = tolerate(lambda: client.request("GET", f"/v1/buildUploads/{upload_id}"))
        state = object_of(attributes_of(data_of(payload)).get("state"))
        last = state.get("state") or last
        if last == "COMPLETE":
            for kind in ("warnings", "infos"):
                for entry in issue_entries(state, kind):
                    print(f"Apple: {entry.get('code')}: {entry.get('description')}", file=sys.stderr)
            print(f"Build upload {upload_id} is COMPLETE.", file=sys.stderr)
            print(upload_id)
            return
        if last == "FAILED":
            raise AscError(f"Build upload {upload_id} FAILED in App Store Connect. {describe_upload_issues(state)}")
        if time.monotonic() + args.interval > deadline:
            raise AscError(f"Waiting for build upload {upload_id} timed out after {args.timeout:g}s; its last state "
                           f"was {last}.")
        sleep(args.interval)


def wait_build(client, args, sleep=time.sleep):
    deadline = time.monotonic() + args.timeout
    state = None
    tolerate = Tolerance(client.log)
    while True:
        builds = tolerate(lambda: find_builds(client, args.app, args.version, args.build))
        if builds:
            item = builds[0]
            state = attributes_of(item).get("processingState")
            if state == "VALID":
                print(resource_id(item, f"App Store Connect lists build {args.build} of version {args.version} "
                                        f"without an ID."))
                return
            if state in ("INVALID", "FAILED"):
                raise AscError(f"Build {args.build} of version {args.version} is {state} in App Store Connect.")
        if time.monotonic() + args.interval > deadline:
            seen = f"its last state was {state}" if state else "it is not listed yet"
            raise AscError(f"Waiting for build {args.build} of version {args.version} timed out after "
                           f"{args.timeout:g}s; {seen}.")
        sleep(args.interval)


def find_versions(client, app, version):
    query = {"filter[platform]": "IOS", "filter[versionString]": version, "limit": "10"}
    return entries_of(client.request("GET", f"/v1/apps/{app}/appStoreVersions", query))


def list_versions(client, app):
    """Every iOS version of the app, whatever its version string (the filtered lookup's fallback)."""
    return client.list_all(f"/v1/apps/{app}/appStoreVersions", {"filter[platform]": "IOS", "limit": "200"})


def locate_version(client, app, version):
    """The app's iOS version with exactly the version string `version`, or None. The lookup filtered by the string comes
    first; if it finds no exact match, all the app's iOS versions are read and matched the same way."""
    for listing in (lambda: find_versions(client, app, version), lambda: list_versions(client, app)):
        for item in listing():
            if attributes_of(item).get("versionString") == version:
                return item
    return None


# What a version submitted for notarization must carry. A notarization version is released after approval: Apple
# refuses a manual release setting for it (RELEASE_TYPE_NOT_ALLOWED), since the Version Release setting is not part of
# a notarization submit. Each entry is (attribute, how a message names it, the value it must have).
NOTARIZATION_VERSION_SETTINGS = (("reviewType", "review type", "NOTARIZATION"),
                                 ("releaseType", "release type", "AFTER_APPROVAL"))


def reuse_version(client, args, item):
    """Prints the ID of a version that already exists, if it can take a build: one in an editable state. A notarization
    version has review type NOTARIZATION and is released after approval (release type AFTER_APPROVAL); Apple refuses a
    manual release setting for it. One with another review type or release type is switched to those first, in one
    update that carries only what differs; one that is already right is not updated. A version that is no longer
    editable is refused."""
    attributes = attributes_of(item)
    # A state is a string; one of another type (a list or an object is not even hashable) is no state.
    state = next((value for value in (attributes.get("appVersionState"), attributes.get("appStoreState"))
                  if isinstance(value, str) and value), None)
    if state not in EDITABLE_VERSION_STATES:
        raise AscError(f"Version {args.version} is {state} in App Store Connect and cannot take a new build. Its "
                       f"build cannot be changed now; use a new version number, or wait for or withdraw its review.")
    version_id = resource_id(item, f"App Store Connect lists iOS version {args.version} without an ID.")
    changes = [(name, label, attributes.get(name), wanted) for name, label, wanted in NOTARIZATION_VERSION_SETTINGS
               if attributes.get(name) != wanted]
    if changes:
        had = " and ".join(f"{label} {current or 'none'}" for _, label, current, _ in changes)
        wanted_text = " and ".join(wanted for *_, wanted in changes)
        body = {"data": {"type": "appStoreVersions", "id": version_id,
                         "attributes": {name: wanted for name, _, _, wanted in changes}}}
        try:
            # Sets fixed values, so a lost connection may be answered by sending them again.
            updated = client.request("PATCH", f"/v1/appStoreVersions/{version_id}", body=body, repeatable=True)
        except AscError as error:
            raise AscError(f"Version {args.version} exists with {had}, and switching it to {wanted_text} was "
                           f"refused: {error}. Change it in App Store Connect, or remove it, before submitting.",
                           status=error.status) from None
        returned = attributes_of(data_of(updated))
        still = [(label, returned.get(name)) for name, label, _, wanted in changes
                 if returned.get(name) not in (None, wanted)]
        if still:
            now = " and ".join(f"{label} {value}" for label, value in still)
            raise AscError(f"Version {args.version} has {now} after it was switched to {wanted_text}. Change it in "
                           f"App Store Connect before submitting.")
        pronoun = "it" if len(changes) == 1 else "them"
        print(f"Version {args.version} had {had}; switched {pronoun} to {wanted_text}.", file=sys.stderr)
    print(f"Reusing version {args.version} ({state}).", file=sys.stderr)
    print(version_id)


def ensure_version(client, args):
    """Prints the ID of the version `--version`, creating it for notarization if the app has none. A notarization
    version is released after approval (release type AFTER_APPROVAL); Apple refuses a manual release setting for it.
    A version that is already on App Store Connect is reused, never a failure (`reuse_version`). It is looked up by its
    string, then among all the app's iOS versions; a create that is refused with 409 reads the versions again, since
    the version may have appeared meanwhile or have been missed, and reuses the one it finds."""
    item = locate_version(client, args.app, args.version)
    if item is None:
        body = {"data": {
            "type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": args.version, "reviewType": "NOTARIZATION",
                           "releaseType": "AFTER_APPROVAL"},
            "relationships": {"app": {"data": {"type": "apps", "id": args.app}}},
        }}
        try:
            created = client.request("POST", "/v1/appStoreVersions", body=body)
        except AscError as error:
            if error.status != 409:
                raise
            item = locate_version(client, args.app, args.version)
            if item is None:
                raise AscError(f"{error} (the app's iOS versions do not list version {args.version}, so there is "
                               f"none to reuse)", status=409) from None
            print(f"Creating version {args.version} was refused with 409, and it is listed: reusing it.",
                  file=sys.stderr)
        else:
            # The new version's ID comes from the answer, which is checked as a listed version's is (`resource_id`).
            data = created_resource(created, f"App Store Connect created iOS version {args.version}, but its answer "
                                             f"holds no version. Check the version in App Store Connect and dispatch "
                                             f"again.")
            version_id = resource_id(data, f"App Store Connect created iOS version {args.version}, but its answer "
                                             f"gives the version no ID. Check the version in App Store Connect and "
                                             f"dispatch again.")
            print(f"Created version {args.version} for notarization.", file=sys.stderr)
            print(version_id)
            return
    reuse_version(client, args, item)


def whats_new(client, args):
    """Owner decision 3 (2026-11-26): each localization of the version gets its language's section of the release
    notes, matched as AltStore matches a language (`altstore_languages.localized_value`). A localization whose
    language has none stops the run before anything is written; there is no fallback."""
    try:
        notes = release_notes.read(args.notes)
    except release_notes.NotesError as error:
        raise AscError(str(error)) from None
    except OSError as error:
        raise AscError(f"{args.notes} could not be read ({error.strerror or type(error).__name__}). Nothing was "
                       f"written.") from None
    path = f"/v1/appStoreVersions/{args.version_id}/appStoreVersionLocalizations"
    localizations = entries_of(client.request("GET", path, {"limit": "200"}))
    if not localizations:
        raise AscError(f"Version {args.version_id} has no localizations in App Store Connect, so What's New has "
                       f"nowhere to go.")
    missing, writes = [], []
    for item in localizations:
        locale = attributes_of(item).get("locale")
        if not isinstance(locale, str) or not locale:
            raise AscError(f"App Store Connect lists a localization of version {args.version_id} without a locale. "
                           f"Nothing was written.")
        text = altstore_languages.localized_value(notes, [locale])
        if text is None:
            missing.append(locale)
            continue
        if len(text) > WHATS_NEW_LIMIT:
            raise AscError(f"The {locale} section of {args.notes} has {len(text)} characters; What's New takes at "
                           f"most {WHATS_NEW_LIMIT}. Nothing was written.")
        localization_id = resource_id(item, f"App Store Connect lists the {locale} localization of version "
                                            f"{args.version_id} without an ID. Nothing was written.")
        writes.append((localization_id, locale, text))
    if missing:
        raise AscError(f"{args.notes} has no section for {', '.join(missing)}, and What's New has no fallback to "
                       f"another language. Add the section, or remove that localization in App Store Connect. "
                       f"Nothing was written.")
    for localization_id, locale, text in writes:
        body = {"data": {"type": "appStoreVersionLocalizations", "id": localization_id,
                         "attributes": {"whatsNew": text}}}
        # Sets the same text each time it is sent, so a lost connection may be answered by sending it again.
        client.request("PATCH", f"/v1/appStoreVersionLocalizations/{localization_id}", body=body, repeatable=True)
        print(f"Wrote What's New for {locale}.", file=sys.stderr)


def attach_build(client, args):
    body = {"data": {"type": "builds", "id": args.build_id}}
    # Sets the same build each time it is sent, so a lost connection may be answered by sending it again.
    client.request("PATCH", f"/v1/appStoreVersions/{args.version_id}/relationships/build", body=body,
                   repeatable=True)
    print(f"Attached build {args.build_id} to version {args.version_id}.", file=sys.stderr)


def item_version_id(item):
    """The ID of the App Store version a review submission item holds, or None for an item of another kind (a custom
    product page, say), whose `appStoreVersion` relationship is null."""
    relationship = object_of(object_of(object_of(item).get("relationships")).get("appStoreVersion"))
    return object_of(relationship.get("data")).get("id")


def foreign_items(items, version_id, more):
    """What a review submission's items hold besides the version `version_id`, as phrases for an error: items for
    another version, items whose version cannot be read (another kind of item, say a custom product page, or one the
    API gave without its linkage), and, when `more` is true, items this client has not read because the list goes on.
    Each names the IDs, so the operator knows which to open. Empty when the submission holds nothing else."""
    other, unreadable = [], []
    for item in items:
        held = item_version_id(item)
        if held == version_id:
            continue
        item_id = object_of(item).get("id") or "(no ID)"
        if held:
            other.append(f"{item_id} for version {held}")
        else:
            unreadable.append(str(item_id))
    problems = []
    if other:
        problems.append(f"items for another version ({', '.join(other)})")
    if unreadable:
        problems.append(f"items whose version could not be read ({', '.join(unreadable)})")
    if more:
        problems.append("more items than this client has read")
    return problems


def send_submission(client, submission_id):
    """Sets `submitted` on the review submission. The call is not simply sent again after a lost connection: it may
    have gone through, and the submission cannot be submitted a second time. So the submission is read again: one that
    is submitted counts as done, one that is still open gets the call once more (and a second loss is final), and any
    other state is an error, since it is not known what happened. Each error says that the outcome is not known."""
    path = f"/v1/reviewSubmissions/{submission_id}"
    body = {"data": {"type": "reviewSubmissions", "id": submission_id, "attributes": {"submitted": True}}}
    try:
        client.request("PATCH", path, body=body)
        return
    except AscTransientError as error:
        lost = error
    client.log(f"The submit call failed ({lost}); reading submission {submission_id} to see whether it went through.")
    state = attributes_of(data_of(client.request("GET", path))).get("state")
    state = state if isinstance(state, str) else None
    if state in SUBMITTED_STATES:
        client.log(f"Submission {submission_id} is {state}: the call went through.")
        return
    if state != OPEN_SUBMISSION_STATE:
        raise AscError(f"The submit call failed ({lost}), and submission {submission_id} is "
                       f"{state or 'in a state that was not given'}, so it is not known whether it was submitted; "
                       f"check it in App Store Connect.")
    client.log(f"Submission {submission_id} is still {state}: sending the submit call once more.")
    try:
        client.request("PATCH", path, body=body)
    except AscTransientError as error:
        raise AscError(f"The submit call failed twice ({lost}; then {error}), so it is not known whether submission "
                       f"{submission_id} was submitted; check it in App Store Connect.") from None


def submit(client, args):
    query = {"filter[app]": args.app, "filter[platform]": "IOS",
             "filter[state]": ",".join([OPEN_SUBMISSION_STATE] + BUSY_SUBMISSION_STATES), "limit": "10"}
    submissions = entries_of(client.request("GET", "/v1/reviewSubmissions", query))
    for item in submissions:
        # One whose state is unknown could be a busy one, so it is not skipped.
        if not isinstance(attributes_of(item).get("state"), str):
            raise AscError("App Store Connect lists a review submission without a state. Nothing was submitted.")
    busy = [item for item in submissions if attributes_of(item).get("state") in BUSY_SUBMISSION_STATES]
    if busy:
        state = attributes_of(busy[0]).get("state")
        busy_id = resource_id(busy[0], f"App Store Connect lists a review submission that is {state} without an ID. "
                                       f"Resolve it in App Store Connect before submitting again.")
        raise AscError(f"Review submission {busy_id} is {state}; resolve it in App Store Connect before submitting "
                       f"again.")
    open_submissions = [item for item in submissions if attributes_of(item).get("state") == OPEN_SUBMISSION_STATE]
    holds_version = False
    if open_submissions:
        submission_id = resource_id(open_submissions[0], "App Store Connect lists an open review submission without "
                                                         "an ID. Nothing was submitted.")
        listing = client.request("GET", f"/v1/reviewSubmissions/{submission_id}/items",
                                 {"include": "appStoreVersion", "limit": "50"})
        items = entries_of(listing)
        # Submitting sends every item of the submission to review, so one that is not this version must not be in it.
        problems = foreign_items(items, args.version_id, bool(link_next(listing)))
        if problems:
            raise AscError(f"Review submission {submission_id} already holds {' and '.join(problems)}, and "
                           f"submitting it would send them to review too. Resolve it in App Store Connect before "
                           f"submitting.")
        holds_version = bool(items)
    else:
        body = {"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"},
                         "relationships": {"app": {"data": {"type": "apps", "id": args.app}}}}}
        created = created_resource(client.request("POST", "/v1/reviewSubmissions", body=body),
                                   "App Store Connect created a review submission, but its answer holds no "
                                   "submission. Nothing was submitted.")
        submission_id = resource_id(created, "App Store Connect created a review submission, but its answer gives it "
                                             "no ID. Nothing was submitted.")
    if not holds_version:
        body = {"data": {"type": "reviewSubmissionItems", "relationships": {
            "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": submission_id}},
            "appStoreVersion": {"data": {"type": "appStoreVersions", "id": args.version_id}},
        }}}
        client.request("POST", "/v1/reviewSubmissionItems", body=body)
    send_submission(client, submission_id)
    print(f"Submitted review submission {submission_id}.", file=sys.stderr)
    print(submission_id)


def not_accepted(version):
    """The error for a version without an ADP: Apple has not accepted it yet (owner decision, 2026-11-30)."""
    return AscError(f"Apple has not accepted version {version} yet (no ADP); dispatch again after the acceptance "
                    f"email.")


def adp_id(client, args):
    """Owner decision 2 (2026-11-30): prints the ID of the alternative distribution package (ADP) that Apple made for
    iOS version `--version` when it accepted it for notarization. A version Apple has not accepted yet has no ADP. App
    Store Connect's answer for that is not documented, so a 404 and an answer of `data: null` both stop the run with
    `not_accepted`, before anything is published; any other refusal names its status. Only a bare UUID is ever
    printed."""
    versions = [item for item in find_versions(client, args.app, args.version)
                if attributes_of(item).get("versionString") == args.version]
    if not versions:
        raise AscError(f"App Store Connect lists no iOS version {args.version} for app {args.app}. Check the version "
                       f"and dispatch again.")
    version_id = resource_id(versions[0], f"App Store Connect lists iOS version {args.version} without an ID.")
    try:
        package = client.request("GET", f"/v1/appStoreVersions/{version_id}/alternativeDistributionPackage")
    except AscError as error:
        if error.status == 404:
            raise not_accepted(args.version) from None
        raise
    if isinstance(package, dict) and "data" in package and package.get("data") is None:
        raise not_accepted(args.version)
    package_id = data_of(package).get("id")
    if not isinstance(package_id, str) or ADP_ID_PATTERN.fullmatch(package_id) is None:
        raise AscError(f"App Store Connect's answer for the ADP of version {args.version} has no ID that is a bare "
                       f"UUID, so nothing was printed.")
    print(f"Version {args.version} has ADP {package_id}.", file=sys.stderr)
    print(package_id)


def parse(argv):
    parser = argparse.ArgumentParser(description="App Store Connect calls for the AltStore PAL upload, its "
                                                 "notarization submission and its ADP.")
    commands = parser.add_subparsers(dest="command", required=True)

    def number(text):
        if not re.fullmatch(r"[0-9]+", text):
            raise argparse.ArgumentTypeError(f"{text!r} is not a whole number")
        return text

    def version(text):
        if not re.fullmatch(r"[0-9]+(\.[0-9]+){1,2}", text):
            raise argparse.ArgumentTypeError(f"{text!r} is not a version like 3.0.0")
        return text

    def seconds(text):
        try:
            value = float(text)
        except ValueError:
            raise argparse.ArgumentTypeError(f"{text!r} is not a number of seconds") from None
        # time.sleep raises for a value that is negative, not a number or too large.
        if not math.isfinite(value) or not 0 <= value <= MAX_SECONDS:
            raise argparse.ArgumentTypeError(f"{text!r} is not between 0 and {MAX_SECONDS} seconds")
        return value

    def identifier(text):
        if not re.fullmatch(r"[A-Za-z0-9-]+", text):
            raise argparse.ArgumentTypeError(f"{text!r} is not an App Store Connect ID")
        return text

    for name in ("check-build", "upload", "wait-build"):
        command = commands.add_parser(name)
        command.add_argument("--app", required=True, type=number)
        command.add_argument("--version", required=True, type=version)
        command.add_argument("--build", required=True, type=number)
        if name == "upload":
            command.add_argument("--ipa", required=True)
            command.add_argument("--timeout", type=seconds, default=3600.0)
            command.add_argument("--interval", type=seconds, default=15.0)
        if name == "wait-build":
            command.add_argument("--timeout", type=seconds, default=3600.0)
            command.add_argument("--interval", type=seconds, default=30.0)
    command = commands.add_parser("ensure-version")
    command.add_argument("--app", required=True, type=number)
    command.add_argument("--version", required=True, type=version)
    command = commands.add_parser("whats-new")
    command.add_argument("--version-id", required=True, type=identifier)
    command.add_argument("--notes", required=True)
    command = commands.add_parser("attach-build")
    command.add_argument("--version-id", required=True, type=identifier)
    command.add_argument("--build-id", required=True, type=identifier)
    command = commands.add_parser("submit")
    command.add_argument("--app", required=True, type=number)
    command.add_argument("--version-id", required=True, type=identifier)
    command = commands.add_parser("adp-id")
    command.add_argument("--app", required=True, type=number)
    command.add_argument("--version", required=True, type=version)
    return parser.parse_args(argv)


COMMANDS = {"check-build": check_build, "upload": upload, "wait-build": wait_build,
            "ensure-version": ensure_version, "whats-new": whats_new, "attach-build": attach_build,
            "submit": submit, "adp-id": adp_id}


def main(argv=None):
    args = parse(sys.argv[1:] if argv is None else argv)
    try:
        missing = [name for name in ("APP_STORE_CONNECT_KEY_ID", "ASC_KEY_PATH") if not os.environ.get(name)]
        if missing:
            raise AscError(f"Missing environment: {', '.join(missing)}.")
        if not os.path.isfile(os.environ["ASC_KEY_PATH"]):
            raise AscError("ASC_KEY_PATH does not name a file.")
        key_id = os.environ["APP_STORE_CONNECT_KEY_ID"]
        client = Client(os.environ.get("ASC_BASE_URL") or DEFAULT_BASE_URL,
                        token=TokenSource(key_id, os.environ["ASC_KEY_PATH"]),
                        key_id=key_id,
                        record=os.environ.get("ASC_CALL_RECORD") or None,
                        log=lambda line: print(line, file=sys.stderr, flush=True))
        COMMANDS[args.command](client, args)
    except AscError as error:
        print(f"::error::{error}", file=sys.stderr)
        return 1
    except (OSError, UnicodeError) as error:
        # The last resort for an input or a file that no check above foresaw, so that a run never ends in a traceback.
        # It names the kind of failure and the system's reason, never a path or a value.
        reason = getattr(error, "strerror", None) or type(error).__name__
        print(f"::error::The command stopped on {type(error).__name__} ({reason}); check the files and "
              f"environment it uses.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
