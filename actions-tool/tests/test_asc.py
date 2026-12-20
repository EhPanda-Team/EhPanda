"""The App Store Connect client (`asc.py`) against a local fake server (Phase 20 plan 20-04; D-07, D-21).

Nothing here reaches Apple: the client runs with its base URL pointed at an `http.server` on 127.0.0.1, the upload's
parts go to a second one standing in for Apple's storage URLs, and a P-256 key made for the test signs individual-key
tokens. The tests check the token, the requests and bodies of each command (App Store Connect OpenAPI 4.6), the
upload's parts and checksums, the endpoint allow-list, and that neither the key nor a token ever reaches the logs or
the call record. Since 2026-11-26 (owner decisions) it submits again: after the upload it waits for the build, creates
or reuses the version, attaches the build and submits it. Since 2026-11-26 the build goes up through the Build Upload
API with an individual key (owner decisions). Since 2026-11-30 (owner decisions) it also reads a version's ADP ID for
`publish-pal.yml`.
"""

import base64
import contextlib
import hashlib
import io
import http.server
import json
import os
import pathlib
import re
import shutil
import socket
import ssl
import subprocess
import sys
import tempfile
import threading
import types
import unittest
import urllib.parse
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))

import asc
import release_notes

TOOLS = pathlib.Path(__file__).resolve().parents[1]
ASC = TOOLS / "asc.py"

OPENSSL = shutil.which("openssl")
KEY_ID = "FAKEKEY123"
APP_ID = "1234567890"
ADP_ID = "453ead28-2d2b-49d1-a398-5a06ca29186b"
NOTES = TOOLS / "tests" / "fixtures" / "release-notes" / "9.9.9.md"


def b64url_decode(text):
    return base64.urlsafe_b64decode(text + "=" * (-len(text) % 4))


def der_from_raw(raw):
    """The DER `ECDSA-Sig-Value` for a JWT's raw `r || s`, which is what `openssl dgst -verify` reads."""
    def integer(value):
        value = value.lstrip(b"\x00") or b"\x00"
        if value[0] & 0x80:
            value = b"\x00" + value
        return b"\x02" + bytes([len(value)]) + value
    body = integer(raw[:32]) + integer(raw[32:])
    return b"\x30" + bytes([len(body)]) + body


def make_key(directory):
    key = pathlib.Path(directory) / f"AuthKey_{KEY_ID}.p8"
    pem = subprocess.run([OPENSSL, "ecparam", "-name", "prime256v1", "-genkey", "-noout"], capture_output=True,
                         check=True).stdout
    pkcs8 = subprocess.run([OPENSSL, "pkcs8", "-topk8", "-nocrypt"], input=pem, capture_output=True,
                           check=True).stdout
    key.write_bytes(pkcs8)
    return key


class FakeASC:
    """A local App Store Connect stand-in. `routes` maps (method, path) to a list of (status, body) replies;
    each call takes the first reply and the last one repeats. Every request is kept in `requests`."""

    def __init__(self):
        self.routes = {}
        self.requests = []
        fake = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def handle_any(self):
                parsed = urllib.parse.urlsplit(self.path)
                length = int(self.headers.get("Content-Length") or 0)
                raw = self.rfile.read(length) if length else b""
                fake.requests.append({
                    "method": self.command,
                    "path": parsed.path,
                    "query": urllib.parse.parse_qs(parsed.query),
                    "authorization": self.headers.get("Authorization", ""),
                    "body": json.loads(raw) if raw else None,
                })
                replies = fake.routes.get((self.command, parsed.path))
                if not replies:
                    status, body = 404, {"errors": [{"status": "404", "title": "Not found", "detail": parsed.path}]}
                else:
                    status, body = replies[0] if len(replies) == 1 else replies.pop(0)
                payload = json.dumps(body).encode() if body is not None else b""
                self.send_response(status)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(payload)))
                self.end_headers()
                self.wfile.write(payload)

            do_GET = do_POST = do_PATCH = do_DELETE = handle_any

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base_url = f"http://127.0.0.1:{self.server.server_address[1]}"

    def close(self):
        self.server.shutdown()
        self.server.server_close()


class FakeStorage:
    """A local stand-in for the storage URLs App Store Connect hands out for an upload. `replies` maps a path to a
    list of statuses; each call takes the first and the last one repeats (200 when none). Every request is kept in
    `requests` with its method, path, query, headers (as received, in order) and body."""

    def __init__(self):
        self.replies = {}
        self.requests = []
        storage = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def handle_any(self):
                parsed = urllib.parse.urlsplit(self.path)
                length = int(self.headers.get("Content-Length") or 0)
                raw = self.rfile.read(length) if length else b""
                storage.requests.append({
                    "method": self.command,
                    "path": parsed.path,
                    "query": urllib.parse.parse_qs(parsed.query),
                    "headers": list(self.headers.items()),
                    "body": raw,
                })
                replies = storage.replies.get(parsed.path)
                status = 200 if not replies else replies[0] if len(replies) == 1 else replies.pop(0)
                self.send_response(status)
                self.send_header("ETag", f'"{hashlib.md5(raw).hexdigest()}"')
                self.send_header("Content-Length", "0")
                self.end_headers()

            do_PUT = do_GET = do_POST = do_PATCH = do_DELETE = handle_any

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base_url = f"http://127.0.0.1:{self.server.server_address[1]}"

    def close(self):
        self.server.shutdown()
        self.server.server_close()


class ScriptedServer:
    """A local server that answers each request with the next scripted behavior (the last one repeats): `"drop"`
    closes the connection after the request without an answer, `"short"` promises a body and closes after part of it,
    and `(status, bytes)` is a plain answer with that body. Every request path is kept in `paths`, and every method
    and path as a pair in `calls`."""

    def __init__(self, behaviors):
        self.behaviors = list(behaviors)
        self.paths = []
        self.calls = []
        server = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def handle_any(self):
                length = int(self.headers.get("Content-Length") or 0)
                if length:
                    self.rfile.read(length)
                server.paths.append(self.path)
                server.calls.append((self.command, urllib.parse.urlsplit(self.path).path))
                behavior = server.behaviors.pop(0) if len(server.behaviors) > 1 else server.behaviors[0]
                if behavior == "drop":
                    self.close_connection = True
                    return
                if behavior == "short":
                    self.send_response(200)
                    self.send_header("Content-Length", "100")
                    self.end_headers()
                    self.wfile.write(b'{"data":')
                    self.close_connection = True
                    return
                status, body = behavior
                self.send_response(status)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            do_GET = do_POST = do_PATCH = handle_any

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base_url = f"http://127.0.0.1:{self.server.server_address[1]}"

    def close(self):
        self.server.shutdown()
        self.server.server_close()


def build(build_id, number, state):
    return {"type": "builds", "id": build_id, "attributes": {"version": number, "processingState": state}}


def version(version_id, string, state, review_type="NOTARIZATION", release_type="AFTER_APPROVAL"):
    return {"type": "appStoreVersions", "id": version_id,
            "attributes": {"platform": "IOS", "versionString": string, "appVersionState": state,
                           "reviewType": review_type, "releaseType": release_type}}


def localization(localization_id, locale):
    return {"type": "appStoreVersionLocalizations", "id": localization_id,
            "attributes": {"locale": locale, "whatsNew": None}}


def package(package_id):
    return {"type": "alternativeDistributionPackages", "id": package_id}


def operation(storage, number, offset, length):
    return {"method": "PUT",
            "url": f"{storage.base_url}/upload/part-{number}?X-Signature=secret-sig-{number}&X-Expires=600",
            "offset": offset, "length": length, "partNumber": number,
            "requestHeaders": [{"name": "Content-Type", "value": "application/octet-stream"},
                               {"name": "x-apple-part", "value": str(number)}],
            "entityTag": None, "expiration": "2026-11-27T00:00:00Z"}


def upload_state(state, errors=(), warnings=()):
    return {"data": {"type": "buildUploads", "id": "u-1",
                     "attributes": {"state": {"state": state, "errors": list(errors), "warnings": list(warnings),
                                              "infos": []}}}}


@unittest.skipUnless(OPENSSL, "openssl is not installed")
class TokenTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.key = make_key(cls.tmp.name)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_the_token_verifies_with_openssl(self):
        token = asc.make_token(KEY_ID, str(self.key), now=1_800_000_000)
        header_b64, claims_b64, signature_b64 = token.split(".")
        header = json.loads(b64url_decode(header_b64))
        claims = json.loads(b64url_decode(claims_b64))
        self.assertEqual(header, {"alg": "ES256", "kid": KEY_ID, "typ": "JWT"})
        self.assertEqual(claims, {"sub": "user", "iat": 1_800_000_000, "exp": 1_800_001_080,
                                  "aud": "appstoreconnect-v1"})

        raw = b64url_decode(signature_b64)
        self.assertEqual(len(raw), 64)
        directory = pathlib.Path(self.tmp.name)
        (directory / "signature.der").write_bytes(der_from_raw(raw))
        (directory / "input").write_bytes(f"{header_b64}.{claims_b64}".encode())
        public = subprocess.run([OPENSSL, "ec", "-pubout", "-in", str(self.key)], capture_output=True,
                                check=True).stdout
        (directory / "public.pem").write_bytes(public)
        result = subprocess.run([OPENSSL, "dgst", "-sha256", "-verify", str(directory / "public.pem"),
                                 "-signature", str(directory / "signature.der"), str(directory / "input")],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Verified OK", result.stdout)

    def test_a_token_from_a_runner_clock_two_minutes_ahead_is_not_too_long_lived_for_apple(self):
        # Apple refuses a token whose `exp` is more than 20 minutes after it was issued, judged by Apple's own clock;
        # a runner clock up to two minutes ahead of it must still be inside that. The limit and the skew are Apple's
        # and the runner's, so they are stated here, and the check reads the claims of the token that is really made.
        apple_limit, apple_now = 1200, 1_800_000_000
        for skew in (0, 60, 120):
            with self.subTest(skew=skew):
                token = asc.make_token(KEY_ID, str(self.key), now=apple_now + skew)
                claims = json.loads(b64url_decode(token.split(".")[1]))
                self.assertLessEqual(claims["exp"] - apple_now, apple_limit)
                self.assertGreater(claims["exp"], claims["iat"])
        # A long wait renews the token before it expires.
        self.assertLess(asc.TOKEN_REFRESH, asc.TOKEN_LIFETIME)

    def test_a_tampered_token_does_not_verify(self):
        token = asc.make_token(KEY_ID, str(self.key), now=1_800_000_000)
        header_b64, _, signature_b64 = token.split(".")
        other = base64.urlsafe_b64encode(json.dumps({"sub": "someone-else"}).encode()).rstrip(b"=").decode()
        directory = pathlib.Path(self.tmp.name)
        (directory / "signature.der").write_bytes(der_from_raw(b64url_decode(signature_b64)))
        (directory / "input").write_bytes(f"{header_b64}.{other}".encode())
        public = subprocess.run([OPENSSL, "ec", "-pubout", "-in", str(self.key)], capture_output=True,
                                check=True).stdout
        (directory / "public.pem").write_bytes(public)
        result = subprocess.run([OPENSSL, "dgst", "-sha256", "-verify", str(directory / "public.pem"),
                                 "-signature", str(directory / "signature.der"), str(directory / "input")],
                                capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)

    def test_der_signatures_become_raw_r_and_s(self):
        # r with a sign-padding zero byte, s shorter than 32 bytes.
        r = b"\x80" + b"\x11" * 31
        s = b"\x22" * 30
        der = b"\x30\x43" + b"\x02\x21\x00" + r + b"\x02\x1e" + s
        self.assertEqual(asc.der_to_raw(der), r + b"\x00\x00" + s)

    def test_a_malformed_signature_is_refused(self):
        for der in (b"", b"\x31\x02\x02\x00", b"\x30\x06\x02\x01\x01\x03\x01\x01"):
            with self.subTest(der=der), self.assertRaises(asc.AscError):
                asc.der_to_raw(der)


class AllowListTests(unittest.TestCase):
    def test_the_allow_list_is_exactly_what_the_commands_call(self):
        self.assertEqual(asc.ALLOWED, [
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
        ])

    def test_the_allow_list_has_no_record_making_endpoint(self):
        # D-07: no app, bundle ID, certificate, profile, user or key is ever created by this client.
        for method, pattern in asc.ALLOWED:
            with self.subTest(method=method, pattern=pattern):
                for word in ("bundleIds", "certificates", "profiles", "users", "apiKeys", "devices",
                             "userInvitations", "alternativeDistributionKeys", "alternativeDistributionDomains"):
                    self.assertNotIn(word, pattern)
                if method != "GET":
                    self.assertFalse(re.match(pattern, "/v1/apps"), pattern)
                    self.assertNotIn("/apps", pattern)
                    self.assertNotIn("alternativeDistribution", pattern)
        self.assertFalse(asc.allowed("POST", "/v1/apps"))
        self.assertFalse(asc.allowed("PATCH", "/v1/apps/1"))
        self.assertFalse(asc.allowed("POST", "/v1/bundleIds"))
        self.assertFalse(asc.allowed("POST", "/v1/certificates"))
        self.assertFalse(asc.allowed("POST", "/v1/profiles"))
        self.assertFalse(asc.allowed("GET", "/v1/users"))
        self.assertFalse(asc.allowed("POST", "/v1/alternativeDistributionPackages"))
        self.assertFalse(asc.allowed("DELETE", "/v1/appStoreVersions/1"))

    def test_the_paths_the_client_uses_are_allowed(self):
        for method, path in (("GET", "/v1/builds"), ("POST", "/v1/buildUploads"),
                             ("POST", "/v1/buildUploadFiles"), ("PATCH", "/v1/buildUploadFiles/f-1"),
                             ("GET", "/v1/buildUploads/u-1"), ("GET", "/v1/apps/1/appStoreVersions"),
                             ("POST", "/v1/appStoreVersions"), ("PATCH", "/v1/appStoreVersions/v-1"),
                             ("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations"),
                             ("PATCH", "/v1/appStoreVersionLocalizations/l-1"),
                             ("PATCH", "/v1/appStoreVersions/v-1/relationships/build"),
                             ("GET", "/v1/reviewSubmissions"), ("POST", "/v1/reviewSubmissions"),
                             ("GET", "/v1/reviewSubmissions/s-1"), ("GET", "/v1/reviewSubmissions/s-1/items"),
                             ("POST", "/v1/reviewSubmissionItems"),
                             ("PATCH", "/v1/reviewSubmissions/s-1"),
                             ("GET", "/v1/appStoreVersions/v-1/alternativeDistributionPackage")):
            with self.subTest(method=method, path=path):
                self.assertTrue(asc.allowed(method, path))

    def test_paths_no_command_calls_are_refused(self):
        for method, path in (("GET", "/v1/appStoreVersions/1"), ("PATCH", "/v1/appStoreVersions/a/b"),
                             ("PATCH", "/v1/appStoreVersions/1?x=1"), ("PATCH", "/v1/appStoreVersions/../x"),
                             ("DELETE", "/v1/appStoreVersions/1"), ("POST", "/v1/appStoreVersions/1"),
                             ("PATCH", "/v1/appStoreVersions/1/alternativeDistributionPackage"),
                             ("DELETE", "/v1/appStoreVersions/1/alternativeDistributionPackage"),
                             ("GET", "/v1/appStoreVersions/a/b/alternativeDistributionPackage"),
                             ("GET", "/v1/appStoreVersions/1/alternativeDistributionPackage?x=1"),
                             ("GET", "/v1/appStoreVersions/1/alternativeDistributionPackage/versions"),
                             ("GET", "/v1/alternativeDistributionPackages/p-1"),
                             ("GET", "/v1/builds/1"), ("GET", "/v1/preReleaseVersions"),
                             ("DELETE", "/v1/reviewSubmissions/1"), ("PATCH", "/v1/reviewSubmissionItems/1"),
                             ("GET", "/v1/apps/app-1/appStoreVersions"),
                             ("PATCH", "/v1/appStoreVersions/a/b/relationships/build"),
                             ("PATCH", "/v1/appStoreVersions/../relationships/build"),
                             ("PATCH", "/v1/reviewSubmissions/s-1?x=1"), ("GET", "/v1/builds\n"),
                             ("POST", "/v1/apps"), ("GET", "/v1/apps/1"),
                             ("POST", "/v1/appStoreVersionLocalizations"),
                             ("GET", "/v1/appStoreVersionLocalizations/l-1"),
                             ("DELETE", "/v1/appStoreVersionLocalizations/l-1"),
                             ("PATCH", "/v1/appStoreVersionLocalizations/l-1/appScreenshotSets"),
                             ("GET", "/v1/buildUploads"), ("PATCH", "/v1/buildUploads/u-1"),
                             ("DELETE", "/v1/buildUploads/u-1"), ("GET", "/v1/buildUploadFiles/f-1"),
                             ("DELETE", "/v1/buildUploadFiles/f-1"), ("GET", "/v1/apps/1/buildUploads"),
                             ("POST", "/v1/buildUploads/u-1/buildUploadFiles"),
                             ("PATCH", "/v1/buildUploadFiles/f-1?x=1"), ("GET", "/v1/buildUploads/u/1")):
            with self.subTest(method=method, path=path):
                self.assertFalse(asc.allowed(method, path))

    def test_the_commands_are_the_upload_the_submission_and_the_adp_read(self):
        self.assertEqual(set(asc.COMMANDS), {"check-build", "upload", "wait-build", "ensure-version",
                                             "whats-new", "attach-build", "submit", "adp-id"})
        result = subprocess.run([sys.executable, str(ASC), "adp-id", "--help"], capture_output=True, text=True,
                                timeout=60)
        self.assertEqual(result.returncode, 0)
        self.assertIn("--version", result.stdout)

    def test_adp_id_takes_only_an_app_number_and_a_version(self):
        for args, text in ((("adp-id", "--app", "app-1", "--version", "3.1.0"), "is not a whole number"),
                           (("adp-id", "--app", APP_ID, "--version", "3.1.0\n"), "is not a version like 3.0.0"),
                           (("adp-id", "--app", APP_ID, "--version", "../1"), "is not a version like 3.0.0")):
            with self.subTest(args=args):
                result = subprocess.run([sys.executable, str(ASC), *args], capture_output=True, text=True,
                                        timeout=60)
                self.assertEqual(result.returncode, 2)
                self.assertIn(text, result.stderr)

    def test_an_id_that_could_change_the_path_is_refused_by_the_parser(self):
        for args in (("attach-build", "--version-id", "v/1", "--build-id", "b-1"),
                     ("attach-build", "--version-id", "v-1", "--build-id", "b-1?x=1"),
                     ("submit", "--app", APP_ID, "--version-id", "../1"),
                     ("whats-new", "--version-id", "v/1", "--notes", str(NOTES))):
            with self.subTest(args=args):
                result = subprocess.run([sys.executable, str(ASC), *args], capture_output=True, text=True,
                                        timeout=60)
                self.assertEqual(result.returncode, 2)
                self.assertIn("is not an App Store Connect ID", result.stderr)

    def test_a_path_off_the_list_is_refused_before_any_request(self):
        fake = FakeASC()
        self.addCleanup(fake.close)
        client = asc.Client(fake.base_url, token=lambda: "unused", key_id=KEY_ID, record=None, log=lambda _line: None)
        for method, path in (("POST", "/v1/apps"), ("POST", "/v1/bundleIds"), ("POST", "/v1/certificates"),
                             ("POST", "/v1/profiles"), ("GET", "/v1/users")):
            with self.subTest(method=method, path=path), self.assertRaises(asc.AscError):
                client.request(method, path)
        self.assertEqual(fake.requests, [])

    def test_the_base_url_must_be_https_unless_it_is_local(self):
        for url in ("http://api.appstoreconnect.apple.com", "ftp://127.0.0.1", "http://example.com"):
            with self.subTest(url=url), self.assertRaises(asc.AscError):
                asc.Client(url, token=lambda: "", key_id="", record=None, log=lambda _line: None)
        asc.Client("https://api.appstoreconnect.apple.com", token=lambda: "", key_id="", record=None,
                   log=lambda _line: None)
        asc.Client("http://127.0.0.1:8080", token=lambda: "", key_id="", record=None, log=lambda _line: None)


class UploadUrlTests(unittest.TestCase):
    def test_parts_go_over_https_and_http_only_to_a_local_fake(self):
        self.assertEqual(asc.check_part_url("https://storage.example.com/a/b?X-Signature=secret-sig#f", False),
                         "https://storage.example.com/a/b")
        self.assertEqual(asc.check_part_url("http://127.0.0.1:9/p?X-Signature=secret-sig", True),
                         "http://127.0.0.1:9/p")
        for url, local in (("http://127.0.0.1:9/p?X-Signature=secret-sig", False),
                           ("http://storage.example.com/p?X-Signature=secret-sig", True),
                           ("ftp://storage.example.com/p?X-Signature=secret-sig", True),
                           ("https://user:pw@storage.example.com/p?X-Signature=secret-sig", False),
                           ("https:///p?X-Signature=secret-sig", False),
                           ("//storage.example.com/p?X-Signature=secret-sig", False),
                           ("https://storage.example.com:99999/p?X-Signature=secret-sig", False),
                           ("https://[bad/x?X-Signature=secret-sig", False),
                           (None, False)):
            with self.subTest(url=url, local=local):
                with self.assertRaises(asc.AscError) as raised:
                    asc.check_part_url(url, local)
                message = str(raised.exception)
                self.assertTrue(message.endswith("Nothing was uploaded."), message)
                self.assertNotIn("secret-sig", message)
                self.assertNotIn("pw", message)


class UploadPlanTests(unittest.TestCase):
    SIZE = 2563
    RANGES = ((0, 1024), (1024, 1024), (2048, 515))
    STORAGE = types.SimpleNamespace(base_url="https://storage.example.com")
    REMOVE = object()

    def plan(self, ranges=RANGES, **second):
        operations = [operation(self.STORAGE, number, offset, length)
                      for number, (offset, length) in enumerate(ranges, start=1)]
        for key, value in second.items():
            if value is self.REMOVE:
                del operations[1][key]
            else:
                operations[1][key] = value
        return operations

    def test_the_parts_come_back_in_file_order(self):
        parts = asc.upload_parts(self.plan(((2048, 515), (0, 1024), (1024, 1024))), self.SIZE, False)
        self.assertEqual([part.number for part in parts], [1, 2, 3])
        self.assertEqual([part.offset for part in parts], [0, 1024, 2048])
        self.assertEqual([part.public for part in parts], [f"https://storage.example.com/upload/part-{n}"
                                                          for n in (2, 3, 1)])
        self.assertEqual([part.headers for part in parts],
                         [(("Content-Type", "application/octet-stream"), ("x-apple-part", str(n)))
                          for n in (2, 3, 1)])

    def test_no_headers_is_allowed(self):
        parts = asc.upload_parts(self.plan(requestHeaders=None), self.SIZE, False)
        self.assertEqual(parts[1].headers, ())

    def test_a_header_value_in_latin_1_is_allowed(self):
        parts = asc.upload_parts(self.plan(requestHeaders=[{"name": "X-A", "value": "caf\u00e9"}]), self.SIZE, False)
        self.assertEqual(parts[1].headers, (("X-A", "caf\u00e9"),))

    def test_a_malformed_plan_is_refused_before_any_byte(self):
        cases = {
            "none": None,
            "empty": [],
            "not an object": ["PUT"],
            "method POST": self.plan(method="POST"),
            "method missing": self.plan(method=self.REMOVE),
            "offset text": self.plan(offset="1024"),
            "offset boolean": self.plan(offset=True),
            "length zero": self.plan(length=0),
            "headers text": self.plan(requestHeaders="Content-Type: application/octet-stream"),
            "header without a name": self.plan(requestHeaders=[{"value": "x"}]),
            "header name not a token": self.plan(requestHeaders=[{"name": "Content Type", "value": "x"}]),
            "header value with a line break": self.plan(
                requestHeaders=[{"name": "X-A", "value": "a\r\nAuthorization: Bearer t"}]),
            "header value with NUL": self.plan(requestHeaders=[{"name": "X-A", "value": "a\0"}]),
            "header value that is not Latin-1": self.plan(requestHeaders=[{"name": "X-A", "value": "日本"}]),
            "header value with a lone surrogate": self.plan(requestHeaders=[{"name": "X-A", "value": "\ud800"}]),
            "header name that is not ASCII": self.plan(requestHeaders=[{"name": "X-Ü", "value": "x"}]),
            "header name in Japanese": self.plan(requestHeaders=[{"name": "日本", "value": "x"}]),
            "url with a non-ASCII path": self.plan(url="https://storage.example.com/upload/ü?X-Signature=secret-sig"),
            "url with a non-ASCII query": self.plan(url="https://storage.example.com/p?X-Signature=secret-sig-日本"),
            "url with a non-ASCII host": self.plan(url="https://störage.example.com/p?X-Signature=secret-sig"),
            "url with a lone surrogate": self.plan(url="https://storage.example.com/p?X-Signature=secret-sig\ud800"),
            "url with a space": self.plan(url="https://storage.example.com/a b?X-Signature=secret-sig"),
            "url with a control character": self.plan(url="https://storage.example.com/a\x01?X-Signature=secret-sig"),
            "content length other than the length": self.plan(
                requestHeaders=[{"name": "content-length", "value": "1"}]),
            "starts at 1": self.plan(((1, 1023), (1024, 1024), (2048, 515))),
            "negative offset": self.plan(((-1, 1025), (1024, 1024), (2048, 515))),
            "gap": self.plan(((0, 1000), (1024, 1024), (2048, 515))),
            "overlap": self.plan(((0, 1100), (1024, 1024), (2048, 515))),
            "short of the file": self.plan(((0, 1024), (1024, 1024), (2048, 514))),
            "past the file": self.plan(((0, 1024), (1024, 1024), (2048, 516))),
        }
        for label, operations in cases.items():
            with self.subTest(case=label):
                with self.assertRaises(asc.AscError) as raised:
                    asc.upload_parts(operations, self.SIZE, False)
                message = str(raised.exception)
                self.assertTrue(message.endswith("Nothing was uploaded."), message)
                self.assertNotIn("secret-sig", message)


class PartRetryTests(unittest.TestCase):
    DATA = b"part-data"

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.storage = FakeStorage()
        self.addCleanup(self.storage.close)
        self.record = pathlib.Path(self.tmp.name) / "calls.jsonl"
        self.lines = []
        # A loopback base URL that is never contacted, so loopback http parts are allowed.
        self.client = asc.Client("http://127.0.0.1:1", token=self.no_token, key_id=KEY_ID, record=str(self.record),
                                 log=self.lines.append)

    def no_token(self):
        self.fail("sending a part read the API token")

    def part(self, url=None):
        part_operation = operation(self.storage, 1, 0, 9)
        if url is not None:
            part_operation["url"] = url
        return asc.upload_parts([part_operation], 9, True)[0]

    def statuses(self):
        return [json.loads(line)["status"] for line in self.record.read_text(encoding="utf-8").splitlines()]

    def test_a_part_is_sent_again_after_a_server_error(self):
        self.storage.replies["/upload/part-1"] = [500, 200]
        with mock.patch.object(asc.time, "sleep") as slept:
            self.client.send_part(self.part(), self.DATA)
        self.assertEqual([request["body"] for request in self.storage.requests], [self.DATA, self.DATA])
        self.assertEqual(self.statuses(), [500, 200])
        slept.assert_called_once_with(5)

    def test_a_part_that_keeps_failing_stops_after_three_attempts(self):
        self.storage.replies["/upload/part-1"] = [429]
        with mock.patch.object(asc.time, "sleep"), self.assertRaises(asc.AscError) as raised:
            self.client.send_part(self.part(), self.DATA)
        message = str(raised.exception)
        self.assertIn("429", message)
        self.assertIn("3 times", message)
        self.assertNotIn("secret-sig", message)
        self.assertEqual(len(self.storage.requests), 3)
        self.assertEqual(self.statuses(), [429, 429, 429])

    def test_a_refused_part_is_not_sent_again(self):
        self.storage.replies["/upload/part-1"] = [403]
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscError) as raised:
            self.client.send_part(self.part(), self.DATA)
        self.assertIn("403", str(raised.exception))
        self.assertEqual(len(self.storage.requests), 1)
        self.assertEqual(self.statuses(), [403])
        slept.assert_not_called()

    def test_a_part_that_cannot_be_encoded_fails_with_a_message_and_is_not_sent_again(self):
        # `upload_parts` refuses these first; this is the defence behind it, with the part built by hand.
        for label, url, headers in (("path", "http://127.0.0.1:1/\u00fc?X-Signature=secret-sig-1", ()),
                                    ("header", "http://127.0.0.1:1/p?X-Signature=secret-sig-1",
                                     (("X-A", "日本"),))):
            with self.subTest(case=label):
                part = asc.Part(number=1, offset=0, length=9, url=url, public="http://127.0.0.1:1/p", headers=headers)
                with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscError) as raised:
                    self.client.send_part(part, self.DATA)
                message = str(raised.exception)
                self.assertIn("cannot be encoded", message)
                self.assertIn("file was not marked uploaded", message)
                self.assertNotIn("secret-sig", message)
                slept.assert_not_called()
                self.assertEqual(self.storage.requests, [])

    def test_a_lost_connection_is_tried_again_then_fails(self):
        with socket.socket() as listener:
            listener.bind(("127.0.0.1", 0))
            port = listener.getsockname()[1]
        url = f"http://127.0.0.1:{port}/upload/part-1?X-Signature=secret-sig-1"
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscError) as raised:
            self.client.send_part(self.part(url), self.DATA)
        self.assertIn("3 times", str(raised.exception))
        self.assertNotIn("secret-sig", str(raised.exception))
        self.assertEqual(self.statuses(), [0, 0, 0])
        self.assertEqual(slept.call_args_list, [mock.call(5), mock.call(10)])


class SelfSignedServer:
    """A local HTTPS server whose certificate no client trusts: a made-for-the-test self-signed one. A TLS handshake
    with it fails certificate verification the way a bad chain or a TLS-intercepting proxy does."""

    def __init__(self, directory):
        certificate, key = pathlib.Path(directory) / "cert.pem", pathlib.Path(directory) / "key.pem"
        subprocess.run([OPENSSL, "req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1",
                        "-nodes", "-keyout", str(key), "-out", str(certificate), "-subj", "/CN=127.0.0.1",
                        "-days", "1", "-addext", "subjectAltName=IP:127.0.0.1"], capture_output=True, check=True)

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *args):
                pass

            def do_GET(self):
                self.send_response(200)
                self.send_header("Content-Length", "2")
                self.end_headers()
                self.wfile.write(b"{}")

            do_PUT = do_GET

        class Server(http.server.ThreadingHTTPServer):
            def handle_error(self, request, client_address):
                pass  # a client that refuses the certificate ends the handshake; that is the point of the test

        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.load_cert_chain(str(certificate), str(key))
        self.server = Server(("127.0.0.1", 0), Handler)
        self.server.socket = context.wrap_socket(self.server.socket, server_side=True)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base_url = f"https://127.0.0.1:{self.server.server_address[1]}"

    def close(self):
        self.server.shutdown()
        self.server.server_close()


@unittest.skipUnless(OPENSSL, "openssl is not installed")
class CertificateFailureTests(unittest.TestCase):
    """A certificate that does not verify is not a lost connection: it fails at once, with its own message, and is
    neither sent again nor counted by a poll's tolerance."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.server = SelfSignedServer(self.tmp.name)
        self.addCleanup(self.server.close)
        self.record = pathlib.Path(self.tmp.name) / "calls.jsonl"
        self.client = asc.Client(self.server.base_url, token=lambda: "unused", key_id=KEY_ID,
                                 record=str(self.record), log=lambda _line: None)

    def assert_refused_at_once(self, raised):
        self.assertNotIsInstance(raised.exception, asc.AscTransientError)
        self.assertIn("TLS certificate could not be verified", str(raised.exception))
        self.assertIn("not tried again", str(raised.exception))

    def test_a_read_with_a_certificate_that_does_not_verify_is_not_sent_again(self):
        with mock.patch.object(asc.time, "sleep") as slept, \
                mock.patch.object(asc.urllib.request, "urlopen", wraps=asc.urllib.request.urlopen) as opened, \
                self.assertRaises(asc.AscError) as raised:
            self.client.request("GET", "/v1/builds")
        self.assert_refused_at_once(raised)
        self.assertEqual(opened.call_count, 1)
        slept.assert_not_called()
        self.assertEqual([json.loads(line)["status"] for line in self.record.read_text().splitlines()], [0])

    def test_a_poll_does_not_tolerate_a_certificate_that_does_not_verify(self):
        args = types.SimpleNamespace(app=APP_ID, version="3.0.0", build="159", timeout=3600.0, interval=0.0)
        with mock.patch.object(asc.urllib.request, "urlopen", wraps=asc.urllib.request.urlopen) as opened, \
                self.assertRaises(asc.AscError) as raised:
            asc.wait_build(self.client, args, sleep=lambda _seconds: None)
        self.assert_refused_at_once(raised)
        self.assertEqual(opened.call_count, 1)

    def test_the_error_comes_the_same_whether_urllib_wraps_the_failure_or_not(self):
        failure = ssl.SSLCertVerificationError(1, "[SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed")
        failure.verify_message = "self-signed certificate"
        for name, error in (("wrapped", asc.urllib.error.URLError(failure)), ("bare", failure)):
            with self.subTest(name), mock.patch.object(asc.urllib.request, "urlopen", side_effect=error) as opened, \
                    mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscError) as raised:
                self.client.request("GET", "/v1/builds")
            self.assert_refused_at_once(raised)
            self.assertIn("self-signed certificate", str(raised.exception))
            self.assertEqual(opened.call_count, 1)
            slept.assert_not_called()

    def test_the_certificate_message_takes_the_best_detail_the_error_has(self):
        # OpenSSL sets `verify_message` and `reason`; an error made any other way may lack both.
        def made(args=(), **attributes):
            error = ssl.SSLCertVerificationError(*args)
            for name, value in attributes.items():
                setattr(error, name, value)
            return error

        cases = (
            ("verify message", made((1, "verify failed"), verify_message="self-signed", reason="VERIFY_FAILED"),
             "(self-signed)"),
            ("message with a period", made((1, "verify failed"),
                                           verify_message="Hostname mismatch, certificate is not valid for 'x'."),
             "(Hostname mismatch, certificate is not valid for 'x')"),
            ("reason only", made((1, "verify failed"), reason="CERTIFICATE_VERIFY_FAILED"),
             "(CERTIFICATE_VERIFY_FAILED)"),
            ("own text only", made((1, "certificate verify failed")), "(certificate verify failed)"),
            ("nothing", made(), "(no reason given)"),
        )
        for name, error, detail in cases:
            with self.subTest(name), mock.patch.object(asc.urllib.request, "urlopen", side_effect=error), \
                    mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscError) as raised:
                self.client.request("GET", "/v1/builds")
            self.assert_refused_at_once(raised)
            self.assertIn(f"certificate could not be verified {detail}.", str(raised.exception))
            slept.assert_not_called()

    def test_other_lost_connections_are_still_transient(self):
        for error in (ConnectionResetError("reset"), asc.urllib.error.URLError(TimeoutError("timed out")),
                      ssl.SSLEOFError(8, "EOF occurred in violation of protocol")):
            with self.subTest(error=type(error).__name__), \
                    mock.patch.object(asc.urllib.request, "urlopen", side_effect=error), \
                    mock.patch.object(asc.time, "sleep"), self.assertRaises(asc.AscTransientError):
                self.client.request("GET", "/v1/builds")

    def test_a_part_with_a_certificate_that_does_not_verify_is_not_sent_again(self):
        url = f"{self.server.base_url}/upload/part-1?X-Signature=secret-sig-1"
        part = asc.Part(number=1, offset=0, length=9, url=url, public=f"{self.server.base_url}/upload/part-1",
                        headers=())
        with mock.patch.object(asc.time, "sleep") as slept, \
                mock.patch.object(asc.ssl, "create_default_context", wraps=ssl.create_default_context) as made, \
                self.assertRaises(asc.AscError) as raised:
            self.client.send_part(part, b"part-data")
        self.assert_refused_at_once(raised)
        self.assertNotIn("secret-sig", str(raised.exception))
        self.assertEqual(made.call_count, 1)  # one connection, so one send
        slept.assert_not_called()
        self.assertEqual([json.loads(line)["status"] for line in self.record.read_text().splitlines()], [0])


OK_BODY = json.dumps({"data": [{"type": "builds", "id": "b-1"}]}).encode()


class TransportTests(unittest.TestCase):
    """What `request()` does when the connection or the body is not what the API promised (WR-03). urllib raises a
    failure after the request went out (RemoteDisconnected, IncompleteRead) as it is, not as a URLError; the client
    must treat it as the lost connection it is, with the `::error::` message `main()` makes of an AscError, because
    the upload it follows cannot be made again."""

    def served(self, *behaviors):
        server = ScriptedServer(behaviors)
        self.addCleanup(server.close)
        self.lines = []
        self.client = asc.Client(server.base_url, token=lambda: "unused", key_id=KEY_ID, record=None,
                                 log=self.lines.append)
        return server

    def test_a_read_that_loses_the_connection_after_the_request_is_tried_again(self):
        server = self.served("drop", (200, OK_BODY))
        with mock.patch.object(asc.time, "sleep") as slept:
            payload = self.client.request("GET", "/v1/builds")
        self.assertEqual(payload["data"][0]["id"], "b-1")
        self.assertEqual(len(server.paths), 2)
        slept.assert_called_once_with(5)

    def test_a_read_that_keeps_losing_the_connection_fails_as_an_asc_error(self):
        server = self.served("drop")
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscTransientError) as raised:
            self.client.request("GET", "/v1/builds")
        self.assertIn("GET /v1/builds failed", str(raised.exception))
        self.assertIsNone(raised.exception.status)
        self.assertEqual(len(server.paths), 3)
        self.assertEqual(slept.call_args_list, [mock.call(5), mock.call(10)])
        self.assertEqual([line for line in self.lines if line.endswith("key=" + KEY_ID)],
                         ["ASC GET /v1/builds 0 key=" + KEY_ID] * 3)

    def test_a_body_cut_short_is_a_lost_connection_too(self):
        server = self.served("short", (200, OK_BODY))
        with mock.patch.object(asc.time, "sleep"):
            payload = self.client.request("GET", "/v1/builds")
        self.assertEqual(payload["data"][0]["id"], "b-1")
        self.assertEqual(len(server.paths), 2)

    def test_a_create_is_never_sent_twice_after_a_lost_connection(self):
        server = self.served("drop", (201, b"{}"))
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscError) as raised:
            self.client.request("POST", "/v1/buildUploads", body={"data": {}})
        self.assertIn("POST /v1/buildUploads failed", str(raised.exception))
        self.assertEqual(len(server.paths), 1)
        slept.assert_not_called()

    def test_a_patch_that_sets_a_fixed_value_is_sent_again_after_a_lost_connection(self):
        server = self.served("drop", (204, b""))
        with mock.patch.object(asc.time, "sleep") as slept:
            self.client.request("PATCH", "/v1/appStoreVersions/v-1/relationships/build",
                                body={"data": {"type": "builds", "id": "b-1"}}, repeatable=True)
        self.assertEqual(len(server.paths), 2)
        slept.assert_called_once_with(5)

    def test_a_repeatable_patch_that_keeps_losing_the_connection_stops_after_three_sends(self):
        server = self.served("drop")
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscTransientError):
            self.client.request("PATCH", "/v1/appStoreVersions/v-1/relationships/build",
                                body={"data": {"type": "builds", "id": "b-1"}}, repeatable=True)
        self.assertEqual(len(server.paths), 3)
        self.assertEqual(slept.call_args_list, [mock.call(5), mock.call(10)])

    def test_a_repeatable_patch_is_not_sent_again_after_an_answer(self):
        for status in (429, 503):
            with self.subTest(status=status):
                server = self.served((status, b"{}"))
                with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscTransientError):
                    self.client.request("PATCH", "/v1/appStoreVersions/v-1/relationships/build",
                                        body={"data": {"type": "builds", "id": "b-1"}}, repeatable=True)
                self.assertEqual(len(server.paths), 1)
                slept.assert_not_called()

    def test_a_patch_that_is_not_marked_repeatable_is_never_sent_twice(self):
        server = self.served("drop", (204, b""))
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscTransientError):
            self.client.request("PATCH", "/v1/reviewSubmissions/s-1", body={"data": {}})
        self.assertEqual(len(server.paths), 1)
        slept.assert_not_called()

    def test_a_create_is_never_sent_twice_even_if_it_is_marked_repeatable(self):
        server = self.served("drop", (201, b"{}"))
        with mock.patch.object(asc.time, "sleep") as slept, self.assertRaises(asc.AscTransientError):
            self.client.request("POST", "/v1/reviewSubmissionItems", body={"data": {}}, repeatable=True)
        self.assertEqual(len(server.paths), 1)
        slept.assert_not_called()

    def test_attach_build_sends_its_patch_again_after_a_lost_connection(self):
        server = self.served("drop", (204, b""))
        with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()):
            asc.attach_build(self.client, types.SimpleNamespace(version_id="v-1", build_id="b-1"))
        self.assertEqual(server.calls, [("PATCH", "/v1/appStoreVersions/v-1/relationships/build")] * 2)

    def test_whats_new_sends_each_patch_again_after_a_lost_connection(self):
        listing = json.dumps({"data": [localization("l-1", "en-US")]}).encode()
        server = self.served((200, listing), "drop", (200, b"{}"))
        args = types.SimpleNamespace(version_id="v-1", notes=str(NOTES))
        with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()):
            asc.whats_new(self.client, args)
        self.assertEqual(server.calls, [("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations"),
                                        ("PATCH", "/v1/appStoreVersionLocalizations/l-1"),
                                        ("PATCH", "/v1/appStoreVersionLocalizations/l-1")])

    SUBMIT_ARGS = types.SimpleNamespace(app=APP_ID, version_id="v-1")
    CREATED = (201, json.dumps({"data": {"type": "reviewSubmissions", "id": "s-1"}}).encode())

    def submission_read(self, state):
        return (200, json.dumps({"data": {"type": "reviewSubmissions", "id": "s-1",
                                          "attributes": {"platform": "IOS", "state": state}}}).encode())

    def submit(self, *tail):
        """Runs `submit` against a script that creates a submission and its item, then goes on with `tail` from the
        submit PATCH. Returns the server and what `submit` printed on stdout."""
        server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), *tail)
        out = io.StringIO()
        with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()), \
                contextlib.redirect_stdout(out):
            asc.submit(self.client, self.SUBMIT_ARGS)
        return server, out.getvalue().strip()

    PATCH = ("PATCH", "/v1/reviewSubmissions/s-1")
    READ = ("GET", "/v1/reviewSubmissions/s-1")

    # Every state Apple gives a submission once it has been submitted, written out here rather than read from
    # `asc.SUBMITTED_STATES`, so a state dropped from the client fails this test.
    SUBMITTED = ("WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES", "COMPLETING", "COMPLETE")

    def test_a_submit_that_lost_its_answer_but_went_through_is_not_sent_again(self):
        for state in self.SUBMITTED:
            with self.subTest(state=state):
                server, printed = self.submit("drop", self.submission_read(state))
                self.assertEqual([call for call in server.calls if call[0] != "GET"],
                                 [("POST", "/v1/reviewSubmissions"), ("POST", "/v1/reviewSubmissionItems"),
                                  self.PATCH])
                self.assertEqual(server.calls[-1], self.READ)
                self.assertEqual(printed, "s-1")

    def test_a_submit_answered_with_a_transient_status_is_read_again(self):
        # A non-repeatable PATCH is not sent again by `request()` after a 429 or a server error, but the call may
        # still have gone through, so `submit` reads the submission as it does after a lost connection.
        for status in (429, 500, 503):
            with self.subTest(status=status):
                server, printed = self.submit((status, b'{"errors": []}'), self.submission_read("WAITING_FOR_REVIEW"))
                self.assertEqual(server.calls[-2:], [self.PATCH, self.READ])
                self.assertEqual(server.calls.count(self.PATCH), 1)
                self.assertEqual(printed, "s-1")

    def test_a_submit_that_lost_its_call_is_sent_once_more_while_the_submission_is_open(self):
        server, printed = self.submit("drop", self.submission_read("READY_FOR_REVIEW"), (200, b"{}"))
        self.assertEqual(server.calls[-3:], [self.PATCH, self.READ, self.PATCH])
        self.assertEqual(printed, "s-1")

    def test_a_submit_is_sent_at_most_once_more(self):
        # The scripted last behavior repeats, so every later call drops as well.
        server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), "drop",
                             self.submission_read("READY_FOR_REVIEW"), "drop")
        with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()), \
                self.assertRaises(asc.AscError) as raised:
            asc.submit(self.client, self.SUBMIT_ARGS)
        self.assertEqual(server.calls[-3:], [self.PATCH, self.READ, self.PATCH])
        self.assertNotIsInstance(raised.exception, asc.AscTransientError)
        self.assertRegex(str(raised.exception),
                         r"^The submit call failed twice \(PATCH /v1/reviewSubmissions/s-1 failed: .+; then "
                         r"PATCH /v1/reviewSubmissions/s-1 failed: .+\), so it is not known whether submission s-1 "
                         r"was submitted; check it in App Store Connect\.$")

    def test_a_submit_whose_reread_is_not_an_object_says_the_outcome_is_not_known(self):
        shapes = (("data is a list", {"data": [{"attributes": {"state": "READY_FOR_REVIEW"}}]}),
                  ("data is a string", {"data": "s-1"}),
                  ("attributes is a list", {"data": {"id": "s-1", "attributes": ["READY_FOR_REVIEW"]}}),
                  ("the state is an object", {"data": {"id": "s-1", "attributes": {"state": {"a": 1}}}}))
        for name, answer in shapes:
            with self.subTest(case=name):
                server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), "drop",
                                     (200, json.dumps(answer).encode()))
                with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()), \
                        self.assertRaises(asc.AscError) as raised:
                    asc.submit(self.client, self.SUBMIT_ARGS)
                self.assertEqual(server.calls[-2:], [self.PATCH, self.READ])
                self.assertRegex(str(raised.exception), r"^The submit call failed \(.+\), and submission s-1 is "
                                 r".+, so it is not known whether it was submitted; check it in App Store Connect\.$")

    def test_a_second_submit_refused_with_an_answer_surfaces_as_it_is(self):
        server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), "drop",
                             self.submission_read("READY_FOR_REVIEW"),
                             (409, b'{"errors": [{"code": "ENTITY_STATE_INVALID", "title": "Not ready"}]}'))
        with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()), \
                self.assertRaises(asc.AscError) as raised:
            asc.submit(self.client, self.SUBMIT_ARGS)
        self.assertEqual(server.calls[-3:], [self.PATCH, self.READ, self.PATCH])
        self.assertNotIsInstance(raised.exception, asc.AscTransientError)
        self.assertIn("409", str(raised.exception))
        self.assertIn("ENTITY_STATE_INVALID", str(raised.exception))
        self.assertNotIn("not known whether", str(raised.exception))

    def test_a_submit_whose_state_cannot_be_confirmed_is_an_error_and_is_not_sent_again(self):
        for read, state in ((self.submission_read("CANCELING"), "CANCELING"),
                            (self.submission_read(None), "in a state that was not given"),
                            ((200, b"{}"), "in a state that was not given")):
            with self.subTest(read=read), self.assertRaises(asc.AscError) as raised:
                server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), "drop", read)
                with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()):
                    asc.submit(self.client, self.SUBMIT_ARGS)
            self.assertEqual(server.calls[-2:], [self.PATCH, self.READ])
            self.assertRegex(str(raised.exception),
                             r"^The submit call failed \(PATCH /v1/reviewSubmissions/s-1 failed: .+\), and "
                             rf"submission s-1 is {re.escape(state)}, so it is not known whether it was submitted; "
                             r"check it in App Store Connect\.$")

    def test_a_submit_refused_with_an_answer_is_not_read_again_or_sent_again(self):
        with self.assertRaises(asc.AscError) as raised:
            server = self.served((200, b'{"data": []}'), self.CREATED, (201, b"{}"), (409, b'{"errors": []}'))
            with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()):
                asc.submit(self.client, self.SUBMIT_ARGS)
        self.assertNotIsInstance(raised.exception, asc.AscTransientError)
        self.assertEqual(server.calls[-1], self.PATCH)
        self.assertEqual(server.calls.count(self.PATCH), 1)

    def test_a_create_in_submit_is_never_sent_twice(self):
        server = self.served((200, b'{"data": []}'), "drop", self.CREATED)
        with mock.patch.object(asc.time, "sleep"), contextlib.redirect_stderr(io.StringIO()), \
                self.assertRaises(asc.AscTransientError):
            asc.submit(self.client, self.SUBMIT_ARGS)
        self.assertEqual(server.calls, [("GET", "/v1/reviewSubmissions"), ("POST", "/v1/reviewSubmissions")])

    def test_a_success_with_a_body_that_is_not_json_is_an_asc_error(self):
        self.served((200, b"<html>bad gateway</html>"))
        with self.assertRaises(asc.AscError) as raised:
            self.client.request("GET", "/v1/builds")
        self.assertIn("200", str(raised.exception))
        self.assertIn("not JSON", str(raised.exception))
        self.assertNotIn("bad gateway", str(raised.exception))

    def test_a_json_body_that_is_not_an_object_is_an_asc_error(self):
        self.served((200, b"[1, 2]"))
        with self.assertRaises(asc.AscError) as raised:
            self.client.request("GET", "/v1/builds")
        self.assertIn("not a JSON object", str(raised.exception))

    def test_a_proxys_error_page_keeps_the_status_in_the_error(self):
        server = self.served((502, b"<html>bad gateway</html>"))
        with mock.patch.object(asc.time, "sleep"), self.assertRaises(asc.AscTransientError) as raised:
            self.client.request("GET", "/v1/builds")
        self.assertIn("502", str(raised.exception))
        self.assertIn("no details", str(raised.exception))
        self.assertEqual(len(server.paths), 3)
        self.assertEqual(raised.exception.status, 502)
        self.served((404, b"<html>nothing here</html>"))
        with self.assertRaises(asc.AscError) as raised:
            self.client.request("GET", "/v1/builds")
        self.assertNotIsInstance(raised.exception, asc.AscTransientError)
        self.assertIn("404", str(raised.exception))
        self.assertEqual(raised.exception.status, 404)

    def test_an_errors_list_that_is_not_made_of_objects_is_still_described(self):
        for payload in ({"errors": ["boom"]}, {"errors": [None, 3]}, {"errors": "boom"}, {"errors": [{}]}, [], None):
            with self.subTest(payload=payload):
                self.assertEqual(asc.describe_errors(payload), "no details")
        self.assertEqual(asc.describe_errors({"errors": ["boom", {"code": "A", "title": "T"}]}), "A T")

    def test_associated_errors_are_rendered_with_their_resource(self):
        payload = {"errors": [{
            "status": "409", "code": "STATE_ERROR.ENTITY_STATE_INVALID", "title": "The request cannot be fulfilled",
            "detail": "appStoreVersions with id 'v-1' is not in valid state.",
            "meta": {"associatedErrors": {
                "/v1/appStoreVersions/v-1": [
                    {"code": "ENTITY_ERROR.ATTRIBUTE.REQUIRED", "title": "Missing", "detail": "No contact phone."},
                    {"code": "ENTITY_ERROR.RELATIONSHIP.REQUIRED", "title": "Needed", "detail": "No build."}],
                "/v1/apps/1/appInfos": [{"code": "ENTITY_ERROR", "detail": "Age rating missing."}]}}}]}
        text = asc.describe_errors(payload)
        self.assertEqual(text, (
            "STATE_ERROR.ENTITY_STATE_INVALID The request cannot be fulfilled appStoreVersions with id 'v-1' is not "
            "in valid state. (associated errors: /v1/appStoreVersions/v-1: ENTITY_ERROR.ATTRIBUTE.REQUIRED Missing "
            "No contact phone. | ENTITY_ERROR.RELATIONSHIP.REQUIRED Needed No build.; /v1/apps/1/appInfos: "
            "ENTITY_ERROR Age rating missing.)"))

    def test_associated_errors_of_an_unexpected_shape_are_ignored_not_fatal(self):
        base = {"code": "A", "title": "T"}
        for meta in ({"associatedErrors": None}, {"associatedErrors": []}, {"associatedErrors": "x"},
                     {"associatedErrors": {"/p": "x"}}, {"associatedErrors": {"/p": [None, 3, {}]}},
                     {"associatedErrors": {}}, {"other": 1}, "meta", None):
            with self.subTest(meta=meta):
                self.assertEqual(asc.describe_errors({"errors": [{**base, "meta": meta}]}), "A T")
        self.assertEqual(asc.describe_errors({"errors": [{"meta": {"associatedErrors": {
            "/p": {"code": "C", "detail": "D"}}}}]}), "associated errors: /p: C D")

    def test_main_reports_a_lost_connection_as_an_error_annotation_not_a_traceback(self):
        server = self.served("drop")
        with tempfile.TemporaryDirectory() as directory:
            key = pathlib.Path(directory) / "key.p8"
            key.write_text("key", encoding="utf-8")
            env = {"ASC_BASE_URL": server.base_url, "APP_STORE_CONNECT_KEY_ID": KEY_ID, "ASC_KEY_PATH": str(key)}
            stderr = io.StringIO()
            with (mock.patch.dict(os.environ, env), mock.patch.object(asc.time, "sleep"),
                  mock.patch.object(asc, "make_token", return_value="a.b.c"), contextlib.redirect_stderr(stderr)):
                code = asc.main(["check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159"])
        self.assertEqual(code, 1)
        self.assertIn("::error::GET /v1/builds failed", stderr.getvalue())
        self.assertNotIn("Traceback", stderr.getvalue())


class ScriptedClient:
    """A client whose `request` answers from a script: an exception is raised, anything else is returned."""

    def __init__(self, *script):
        self.script = list(script)
        self.lines = []

    def log(self, line):
        self.lines.append(line)

    def request(self, *_args, **_kwargs):
        step = self.script.pop(0)
        if isinstance(step, Exception):
            raise step
        return step


class PollToleranceTests(unittest.TestCase):
    """A poll for a state Apple has already decided survives a few failed polls in a row (WR-03)."""

    ARGS = types.SimpleNamespace(app=APP_ID, version="3.0.0", build="159", timeout=3600.0, interval=0.0)

    def wait(self, client):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            asc.wait_build(client, self.ARGS, sleep=lambda _seconds: None)
        return out.getvalue().strip()

    def test_a_few_failed_polls_do_not_end_the_wait_for_a_build(self):
        down = asc.AscTransientError("GET /v1/builds failed: Remote end closed connection without response")
        client = ScriptedClient(down, down, down, {"data": [build("b-1", "159", "VALID")]})
        self.assertEqual(self.wait(client), "b-1")
        self.assertEqual(len(client.lines), 3)
        self.assertIn("1 of 3", client.lines[0])

    def test_failures_that_are_not_in_a_row_are_not_added_up(self):
        down = asc.AscTransientError("down")
        processing = {"data": [build("b-1", "159", "PROCESSING")]}
        valid = {"data": [build("b-1", "159", "VALID")]}
        client = ScriptedClient(down, down, processing, down, down, processing, valid)
        self.assertEqual(self.wait(client), "b-1")

    def test_a_poll_that_keeps_failing_ends_the_wait_with_its_error(self):
        down = asc.AscTransientError("GET /v1/builds failed: down")
        client = ScriptedClient(down, down, down, down, {"data": [build("b-1", "159", "VALID")]})
        with self.assertRaises(asc.AscTransientError):
            self.wait(client)
        self.assertEqual(len(client.script), 1)

    def test_an_answer_that_is_not_transient_ends_the_wait_at_once(self):
        client = ScriptedClient(asc.AscError("GET /v1/builds returned 403: Forbidden"),
                                {"data": [build("b-1", "159", "VALID")]})
        with self.assertRaises(asc.AscError):
            self.wait(client)
        self.assertEqual(len(client.script), 1)


@unittest.skipUnless(OPENSSL, "openssl is not installed")
class CommandTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.key = make_key(self.tmp.name)
        self.record = pathlib.Path(self.tmp.name) / "calls.jsonl"
        self.fake = FakeASC()
        self.addCleanup(self.fake.close)
        self.storage = FakeStorage()
        self.addCleanup(self.storage.close)
        self.ipa = pathlib.Path(self.tmp.name) / "EhPanda.ipa"
        self.addCleanup(self.check_requests_were_allowed)
        self.addCleanup(self.check_every_call_was_recorded)

    def reset_calls(self):
        self.fake.requests.clear()
        self.storage.requests.clear()
        self.record.unlink(missing_ok=True)

    def check_every_call_was_recorded(self):
        lines = self.record.read_text(encoding="utf-8").splitlines() if self.record.exists() else []
        entries = [json.loads(line) for line in lines]
        recorded = [(entry["method"], entry["path"]) for entry in entries if "path" in entry]
        self.assertEqual(recorded, [(request["method"], request["path"]) for request in self.fake.requests])
        parts = [(entry["method"], entry["url"]) for entry in entries if "url" in entry]
        self.assertEqual(parts, [(request["method"], self.storage.base_url + request["path"])
                                 for request in self.storage.requests])

    def check_requests_were_allowed(self):
        for request in self.fake.requests:
            self.assertTrue(asc.allowed(request["method"], request["path"]), request)
            self.assertRegex(request["authorization"], r"^Bearer [\w-]+\.[\w-]+\.[\w-]+$")
            claims = json.loads(b64url_decode(request["authorization"].split(".")[1]))
            self.assertEqual(set(claims), {"sub", "iat", "exp", "aud"})
            self.assertEqual(claims["sub"], "user")
        for request in self.storage.requests:
            self.assertNotIn("authorization", [name.lower() for name, _ in request["headers"]], request)

    def run_asc(self, *args):
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(("ASC_", "APP_STORE_CONNECT_"))}
        env.update({"ASC_BASE_URL": self.fake.base_url, "APP_STORE_CONNECT_KEY_ID": KEY_ID,
                    "ASC_KEY_PATH": str(self.key), "ASC_CALL_RECORD": str(self.record)})
        result = subprocess.run([sys.executable, str(ASC), *args], capture_output=True, text=True, env=env,
                                timeout=60)
        self.outputs = getattr(self, "outputs", "") + result.stdout + result.stderr
        return result

    def calls(self, method=None):
        return [r for r in self.fake.requests if method is None or r["method"] == method]

    # wait-build

    def test_wait_build_polls_until_the_build_is_valid(self):
        self.fake.routes[("GET", "/v1/builds")] = [
            (200, {"data": []}),
            (200, {"data": [build("b-1", "159", "PROCESSING")]}),
            (200, {"data": [build("b-1", "159", "VALID")]}),
        ]
        result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                              "--interval", "0", "--timeout", "30")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "b-1")
        self.assertEqual(len(self.calls()), 3)
        query = self.calls()[0]["query"]
        self.assertEqual(query["filter[app]"], [APP_ID])
        self.assertEqual(query["filter[version]"], ["159"])
        self.assertEqual(query["filter[preReleaseVersion.version]"], ["3.0.0"])

    def test_wait_build_fails_on_an_invalid_build(self):
        for state in ("INVALID", "FAILED"):
            with self.subTest(state=state):
                self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build("b-1", "159", state)]})]
                result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                                      "--interval", "0", "--timeout", "30")
                self.assertEqual(result.returncode, 1)
                self.assertIn(state, result.stderr)
                self.assertEqual(result.stdout, "")

    def test_wait_build_times_out_with_the_last_state(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build("b-1", "159", "PROCESSING")]})]
        result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                              "--interval", "0.05", "--timeout", "0.3")
        self.assertEqual(result.returncode, 1)
        self.assertIn("PROCESSING", result.stderr)
        self.assertIn("timed out", result.stderr)

    def test_wait_build_times_out_when_the_build_never_appears(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": []})]
        result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                              "--interval", "0.05", "--timeout", "0.3")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not listed", result.stderr)

    # check-build

    def test_check_build_fails_when_the_number_was_uploaded_before(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build("b-1", "158", "VALID"),
                                                                   build("b-2", "159", "INVALID")]})]
        result = self.run_asc("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159")
        self.assertEqual(result.returncode, 1)
        self.assertIn("159", result.stderr)
        self.assertEqual(self.calls()[0]["query"]["filter[preReleaseVersion.version]"], ["3.0.0"])

    def test_check_build_passes_for_a_new_number(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build("b-1", "158", "VALID")]})]
        result = self.run_asc("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159")
        self.assertEqual(result.returncode, 0, result.stderr)
        query = self.calls()[0]["query"]
        self.assertEqual(query["filter[app]"], [APP_ID])
        self.assertEqual(query["limit"], ["200"])

    def test_check_build_lists_what_it_can_when_a_build_has_no_number_or_no_attributes(self):
        # IN-05: an entry of an unexpected shape is when a clear answer matters most.
        odd = [{"type": "builds", "id": "b-0"}, {"type": "builds", "id": "b-9", "attributes": None},
               {"type": "builds", "id": "b-8", "attributes": {"version": None}},
               {"type": "builds", "id": "b-7", "attributes": {"processingState": "VALID"}}]
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [*odd, build("b-1", "158", "VALID")]})]
        result = self.run_asc("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("(listed: 158)", result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [*odd, build("b-2", "159", "INVALID")]})]
        result = self.run_asc("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159")
        self.assertEqual(result.returncode, 1)
        self.assertIn("Build 159 of version 3.0.0 was already uploaded", result.stderr)
        self.assertNotIn("Traceback", result.stderr)

    def test_wait_build_ignores_a_listing_without_attributes_until_the_build_is_valid(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [{"type": "builds", "id": "b-0"}]}),
                                                   (200, {"data": [build("b-1", "159", "VALID")]})]
        result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                              "--interval", "0", "--timeout", "30")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "b-1")

    def test_an_api_error_fails_with_apples_message(self):
        self.fake.routes[("GET", "/v1/builds")] = [
            (403, {"errors": [{"status": "403", "code": "FORBIDDEN_ERROR", "title": "Forbidden",
                               "detail": "The API key in use does not allow this request."}]})]
        result = self.run_asc("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159")
        self.assertEqual(result.returncode, 1)
        self.assertIn("403", result.stderr)
        self.assertIn("The API key in use does not allow this request.", result.stderr)

    # upload

    CONTENT = bytes(range(256)) * 10 + b"end"

    def upload_routes(self, content, part_size, ops=None):
        self.ipa.write_bytes(content)
        if ops is None:
            ops = [operation(self.storage, number, offset, min(part_size, len(content) - offset))
                   for number, offset in enumerate(range(0, len(content), part_size), start=1)]
        self.fake.routes.update({
            ("POST", "/v1/buildUploads"): [(201, {"data": {"type": "buildUploads", "id": "u-1"}})],
            ("POST", "/v1/buildUploadFiles"): [
                (201, {"data": {"type": "buildUploadFiles", "id": "f-1", "attributes": {"uploadOperations": ops}}})],
            ("PATCH", "/v1/buildUploadFiles/f-1"): [(200, {"data": {"type": "buildUploadFiles", "id": "f-1"}})],
            ("GET", "/v1/buildUploads/u-1"): [(200, upload_state("COMPLETE"))],
        })
        return ops

    def run_upload(self, *extra):
        return self.run_asc("upload", "--app", APP_ID, "--version", "3.0.0", "--build", "159", "--ipa", str(self.ipa),
                            *extra)

    def test_upload_sends_each_part_to_its_url_and_reports_the_checksums(self):
        content = self.CONTENT
        self.upload_routes(content, 1024)
        self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, upload_state("PROCESSING")),
                                                             (200, upload_state("COMPLETE"))]
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "u-1")
        self.assertEqual([(r["method"], r["path"]) for r in self.calls()], [
            ("POST", "/v1/buildUploads"), ("POST", "/v1/buildUploadFiles"), ("PATCH", "/v1/buildUploadFiles/f-1"),
            ("GET", "/v1/buildUploads/u-1"), ("GET", "/v1/buildUploads/u-1")])
        posts = self.calls("POST")
        self.assertEqual(posts[0]["body"], {"data": {
            "type": "buildUploads",
            "attributes": {"cfBundleShortVersionString": "3.0.0", "cfBundleVersion": "159", "platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": APP_ID}}}}})
        self.assertEqual(posts[1]["body"], {"data": {
            "type": "buildUploadFiles",
            "attributes": {"assetType": "ASSET", "fileName": "EhPanda.ipa", "fileSize": 2563,
                           "uti": "com.apple.ipa"},
            "relationships": {"buildUpload": {"data": {"type": "buildUploads", "id": "u-1"}}}}})
        puts = self.storage.requests
        self.assertEqual([(r["method"], r["path"]) for r in puts], [("PUT", f"/upload/part-{n}") for n in (1, 2, 3)])
        ranges = (content[0:1024], content[1024:2048], content[2048:])
        for number, (request, body) in enumerate(zip(puts, ranges), start=1):
            with self.subTest(part=number):
                self.assertEqual(request["query"]["X-Signature"], [f"secret-sig-{number}"])
                self.assertEqual(request["body"], body)
                headers = {name.lower(): value for name, value in request["headers"]}
                self.assertEqual(set(headers), {"host", "content-length", "content-type", "x-apple-part"})
                self.assertEqual(headers["content-type"], "application/octet-stream")
                self.assertEqual(headers["x-apple-part"], str(number))
                self.assertEqual(headers["content-length"], str(len(body)))
        digests = b"".join(hashlib.md5(body).digest() for body in ranges)
        self.assertEqual(self.calls("PATCH")[0]["body"], {"data": {
            "type": "buildUploadFiles", "id": "f-1", "attributes": {
                "uploaded": True,
                "sourceFileChecksums": {
                    "file": {"algorithm": "MD5", "hash": hashlib.md5(content).hexdigest()},
                    "composite": {"algorithm": "MD5", "hash": f"{hashlib.md5(digests).hexdigest()}-3-1024"}}}}})
        lines = [json.loads(line) for line in self.record.read_text(encoding="utf-8").splitlines()]
        self.assertEqual([line["method"] for line in lines],
                         ["POST", "POST", "PUT", "PUT", "PUT", "PATCH", "GET", "GET"])

    def test_a_lost_poll_does_not_end_an_upload_that_cannot_be_made_again(self):
        # The parts are sent and the file is marked uploaded; build numbers are single-use, so the run cannot be
        # started again. Polls that fail in transit (here a 502 on every attempt of one poll) are waited out.
        self.upload_routes(self.CONTENT, 1024)
        self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [
            (502, {}), (502, {}), (502, {}), (200, upload_state("PROCESSING")), (200, upload_state("COMPLETE"))]
        client = asc.Client(self.fake.base_url, token=asc.TokenSource(KEY_ID, str(self.key)), key_id=KEY_ID,
                            record=str(self.record), log=lambda _line: None)
        args = types.SimpleNamespace(app=APP_ID, version="3.0.0", build="159", ipa=str(self.ipa), timeout=3600.0,
                                     interval=0.0)
        out = io.StringIO()
        with (mock.patch.object(asc.time, "sleep"), contextlib.redirect_stdout(out),
              contextlib.redirect_stderr(io.StringIO())):
            asc.upload(client, args, sleep=lambda _seconds: None)
        self.assertEqual(out.getvalue().strip(), "u-1")
        self.assertEqual(len(self.calls("GET")), 5)

    def test_a_file_in_one_part_has_its_whole_size_in_the_composite(self):
        content = b"single part" * 100
        self.upload_routes(content, 4096)
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 0, result.stderr)
        checksums = self.calls("PATCH")[0]["body"]["data"]["attributes"]["sourceFileChecksums"]
        self.assertEqual(checksums["composite"]["hash"],
                         f"{hashlib.md5(hashlib.md5(content).digest()).hexdigest()}-1-1100")
        self.assertEqual(checksums["file"]["hash"], hashlib.md5(content).hexdigest())

    def test_a_failed_upload_lists_every_error_and_warning_apple_gives(self):
        self.upload_routes(self.CONTENT, 1024)
        self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, upload_state(
            "FAILED",
            errors=[{"code": "ASSET_DESCRIPTION_MISSING", "description": "The asset description is missing."}],
            warnings=[{"code": "SYMBOLS_MISSING", "description": "Some symbols are missing."}]))]
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, "")
        for needle in ("ASSET_DESCRIPTION_MISSING", "The asset description is missing.", "SYMBOLS_MISSING",
                       "Some symbols are missing."):
            with self.subTest(needle=needle):
                self.assertIn(needle, result.stderr)

    def test_upload_times_out_with_the_last_state(self):
        self.upload_routes(self.CONTENT, 1024)
        self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, upload_state("PROCESSING"))]
        result = self.run_upload("--interval", "0.05", "--timeout", "0.3")
        self.assertEqual(result.returncode, 1)
        self.assertIn("timed out", result.stderr)
        self.assertIn("PROCESSING", result.stderr)

    def test_an_upload_url_without_https_is_refused_before_any_byte(self):
        refused = operation(self.storage, 1, 0, 2563)
        refused["url"] = "http://storage.example.com/upload/part-1?X-Signature=secret-sig-1"
        self.upload_routes(self.CONTENT, 1024, ops=[refused])
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("https", result.stderr)
        self.assertNotIn("secret-sig", result.stderr)
        self.assertEqual(self.storage.requests, [])
        self.assertEqual(self.calls("PATCH"), [])

    def test_a_part_the_storage_refuses_stops_the_upload_before_it_is_marked_uploaded(self):
        self.upload_routes(self.CONTENT, 1024)
        self.storage.replies["/upload/part-2"] = [403]
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("403", result.stderr)
        self.assertNotIn("secret-sig", result.stderr)
        self.assertEqual([r["path"] for r in self.storage.requests], ["/upload/part-1", "/upload/part-2"])
        self.assertEqual(self.calls("PATCH"), [])
        self.assertNotIn("/v1/buildUploads/u-1", [r["path"] for r in self.calls("GET")])

    def test_an_overlapping_plan_uploads_nothing(self):
        self.upload_routes(self.CONTENT, 1024, ops=[operation(self.storage, 1, 0, 1100),
                                                    operation(self.storage, 2, 1024, 1024),
                                                    operation(self.storage, 3, 2048, 515)])
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("Nothing was uploaded.", result.stderr)
        self.assertEqual(self.storage.requests, [])
        self.assertEqual(self.calls("PATCH"), [])

    def test_a_missing_ipa_fails_before_any_request(self):
        result = self.run_upload("--interval", "0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.fake.requests, [])

    # ensure-version

    VERSIONS_PATH = f"/v1/apps/{APP_ID}/appStoreVersions"

    def test_ensure_version_creates_a_notarization_version_released_after_approval(self):
        self.fake.routes[("GET", f"/v1/apps/{APP_ID}/appStoreVersions")] = [(200, {"data": []})]
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (201, {"data": version("v-1", "3.0.0", "PREPARE_FOR_SUBMISSION")})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.0.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-1")
        query = self.calls("GET")[0]["query"]
        self.assertEqual(query["filter[platform]"], ["IOS"])
        self.assertEqual(query["filter[versionString]"], ["3.0.0"])
        self.assertEqual(self.calls("POST")[0]["body"], {"data": {
            "type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": "3.0.0", "reviewType": "NOTARIZATION",
                           "releaseType": "AFTER_APPROVAL"},
            "relationships": {"app": {"data": {"type": "apps", "id": APP_ID}}},
        }})

    def test_ensure_version_reuses_an_editable_version(self):
        for state in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED"):
            with self.subTest(state=state):
                self.reset_calls()
                self.fake.routes[("GET", f"/v1/apps/{APP_ID}/appStoreVersions")] = [
                    (200, {"data": [version("v-7", "3.0.0", state)]})]
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.0.0")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout.strip(), "v-7")
                self.assertEqual(self.calls("POST"), [])

    def test_ensure_version_refuses_a_version_in_review_or_done(self):
        for state in ("WAITING_FOR_REVIEW", "IN_REVIEW", "ACCEPTED", "READY_FOR_DISTRIBUTION"):
            with self.subTest(state=state):
                self.reset_calls()
                self.fake.routes[("GET", f"/v1/apps/{APP_ID}/appStoreVersions")] = [
                    (200, {"data": [version("v-7", "3.0.0", state)]})]
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.0.0")
                self.assertEqual(result.returncode, 1)
                self.assertIn(state, result.stderr)
                self.assertEqual(self.calls("POST"), [])

    def versions_route(self, *replies):
        self.fake.routes[("GET", self.VERSIONS_PATH)] = [(200, reply) if isinstance(reply, dict) else reply
                                                         for reply in replies]

    def test_ensure_version_falls_back_to_all_the_ios_versions_when_the_filter_misses(self):
        self.versions_route({"data": []},
                            {"data": [version("v-0", "3.0.0", "READY_FOR_DISTRIBUTION"),
                                      version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")]})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-7")
        self.assertEqual(self.calls("POST"), [])
        self.assertEqual(self.calls("PATCH"), [])
        filtered, listed = self.calls("GET")
        self.assertEqual(filtered["query"]["filter[versionString]"], ["3.1.0"])
        self.assertNotIn("filter[versionString]", listed["query"])
        self.assertEqual(listed["query"]["filter[platform]"], ["IOS"])
        self.assertEqual(listed["query"]["limit"], ["200"])

    def test_the_fallback_matches_the_version_string_exactly(self):
        # A filtered answer that holds only near matches (3.1.0.1, 3.1) is no match, and neither is the list's.
        self.versions_route({"data": [version("v-1", "3.1.0.1", "PREPARE_FOR_SUBMISSION")]},
                            {"data": [version("v-2", "3.1", "PREPARE_FOR_SUBMISSION"),
                                      version("v-3", "3.1.0.1", "PREPARE_FOR_SUBMISSION")]})
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (201, {"data": version("v-9", "3.1.0", "PREPARE_FOR_SUBMISSION")})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-9")
        self.assertEqual(len(self.calls("POST")), 1)

    def test_the_fallback_follows_the_next_page_of_the_list(self):
        next_link = f"{self.fake.base_url}{self.VERSIONS_PATH}?filter%5Bplatform%5D=IOS&limit=200&cursor=AbC"
        self.versions_route({"data": []},
                            {"data": [version("v-0", "3.0.0", "READY_FOR_DISTRIBUTION")],
                             "links": {"next": next_link}},
                            {"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")]})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-7")
        self.assertEqual(len(self.calls("GET")), 3)
        self.assertEqual(self.calls("GET")[2]["query"]["cursor"], ["AbC"])
        self.assertEqual(self.calls("GET")[2]["query"]["filter[platform]"], ["IOS"])

    def test_a_next_page_link_to_another_host_is_not_followed(self):
        self.versions_route({"data": []},
                            {"data": [], "links": {"next": "https://evil.example/v1/apps/1/appStoreVersions?c=1"}})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("evil.example", result.stderr)
        self.assertIn("was not followed", result.stderr)
        self.assertEqual(self.calls("POST"), [])
        self.assertEqual(len(self.calls("GET")), 2)

    def test_a_next_page_link_to_a_path_off_the_allow_list_is_refused(self):
        self.versions_route({"data": []},
                            {"data": [], "links": {"next": f"{self.fake.base_url}/v1/users?cursor=1"}})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("not on the client's allow-list", result.stderr)
        self.assertEqual(len(self.calls()), 2)

    def test_a_refused_create_that_finds_the_version_reuses_it(self):
        # 2026-11-29: the version was on App Store Connect, the create said 409 all the same.
        self.versions_route({"data": []}, {"data": []}, {"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")]})
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR.ATTRIBUTE.INVALID.DUPLICATE",
                               "title": "The provided entity includes an attribute with a value that has already "
                                        "been used",
                               "detail": "The version string 3.1.0 has already been used."}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-7")
        self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "POST", "GET"])
        self.assertIn("refused with 409", result.stderr)
        self.assertEqual(self.calls("PATCH"), [])

    def test_a_refused_create_reads_the_versions_again_with_the_fallback_too(self):
        self.versions_route({"data": []}, {"data": []}, {"data": []},
                            {"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")]})
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR", "title": "Conflict"}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-7")
        self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "POST", "GET", "GET"])

    def test_a_refused_create_that_finds_a_version_in_review_still_fails_clearly(self):
        self.versions_route({"data": []}, {"data": []}, {"data": [version("v-7", "3.1.0", "IN_REVIEW")]})
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR", "title": "Conflict"}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("IN_REVIEW", result.stderr)
        self.assertIn("cannot take a new build", result.stderr)

    def test_ensure_version_refuses_a_listed_version_without_an_id(self):
        # Before any update and with nothing printed: a missing ID must not go on as the text "None".
        for review_type in ("NOTARIZATION", "APP_STORE"):
            for listed_id in (None, "", 7):
                with self.subTest(review_type=review_type, listed_id=listed_id):
                    self.reset_calls()
                    listed = version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type=review_type)
                    if listed_id is None:
                        del listed["id"]
                    else:
                        listed["id"] = listed_id
                    self.versions_route({"data": [listed]})
                    result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
                    self.assertEqual(result.returncode, 1)
                    self.assertIn("lists iOS version 3.1.0 without an ID", result.stderr)
                    self.assertEqual(result.stdout, "")
                    self.assertEqual([r["method"] for r in self.calls()], ["GET"])

    def test_a_refused_create_that_finds_a_version_without_an_id_fails_clearly(self):
        listed = version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", release_type="MANUAL")
        del listed["id"]
        self.versions_route({"data": []}, {"data": []}, {"data": [listed]})
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR", "title": "Conflict"}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("lists iOS version 3.1.0 without an ID", result.stderr)
        self.assertEqual(result.stdout, "")
        self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "POST", "GET"])

    def test_a_created_version_without_an_id_fails_clearly(self):
        # The ID of a version just created is checked as a listed version's is: nothing on stdout, no traceback and no
        # call after the create.
        created = version("v-1", "3.1.0", "PREPARE_FOR_SUBMISSION")
        without_id = {key: value for key, value in created.items() if key != "id"}
        cases = [
            ("no body", None, "holds no version"),
            ("no data", {}, "holds no version"),
            ("data null", {"data": None}, "holds no version"),
            ("data not an object", {"data": [created]}, "holds no version"),
            ("missing id", {"data": without_id}, "gives the version no ID"),
            ("empty id", {"data": {**created, "id": ""}}, "gives the version no ID"),
            ("null id", {"data": {**created, "id": None}}, "gives the version no ID"),
            ("numeric id", {"data": {**created, "id": 7}}, "gives the version no ID"),
        ]
        for name, answer, message in cases:
            with self.subTest(case=name):
                self.reset_calls()
                self.versions_route({"data": []})
                self.fake.routes[("POST", "/v1/appStoreVersions")] = [(201, answer)]
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
                self.assertEqual(result.returncode, 1)
                self.assertIn(f"App Store Connect created iOS version 3.1.0, but its answer {message}", result.stderr)
                self.assertNotIn("Traceback", result.stderr)
                self.assertNotIn("Created version", result.stderr)
                self.assertEqual(result.stdout, "")
                self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "POST"])

    def test_a_refusal_other_than_409_is_not_answered_by_reading_again(self):
        self.versions_route({"data": []})
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (403, {"errors": [{"status": "403", "code": "FORBIDDEN_ERROR", "title": "Forbidden"}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("403", result.stderr)
        self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "POST"])

    def test_ensure_version_switches_an_editable_version_to_notarization(self):
        for review_type in ("APP_STORE", None):
            with self.subTest(review_type=review_type):
                self.reset_calls()
                self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION",
                                                      review_type=review_type)]})
                self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
                    (200, {"data": version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")})]
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout.strip(), "v-7")
                self.assertEqual(self.calls("POST"), [])
                self.assertEqual(self.calls("PATCH")[0]["body"], {"data": {
                    "type": "appStoreVersions", "id": "v-7", "attributes": {"reviewType": "NOTARIZATION"}}})
                self.assertIn("switched it to NOTARIZATION", result.stderr)

    def test_ensure_version_does_not_patch_a_version_that_is_already_notarization(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")]})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([r["method"] for r in self.calls()], ["GET"])

    def test_ensure_version_switches_a_manual_release_version_to_release_after_approval(self):
        for release_type in ("MANUAL", "SCHEDULED", None):
            with self.subTest(release_type=release_type):
                self.reset_calls()
                self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION",
                                                      release_type=release_type)]})
                self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
                    (200, {"data": version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")})]
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout.strip(), "v-7")
                self.assertEqual(self.calls("POST"), [])
                self.assertEqual(len(self.calls("PATCH")), 1)
                self.assertEqual(self.calls("PATCH")[0]["body"], {"data": {
                    "type": "appStoreVersions", "id": "v-7", "attributes": {"releaseType": "AFTER_APPROVAL"}}})
                self.assertIn("switched it to AFTER_APPROVAL", result.stderr)
                self.assertIn(f"release type {release_type or 'none'}", result.stderr)

    def test_ensure_version_switches_both_attributes_in_one_patch(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type="APP_STORE",
                                              release_type="MANUAL")]})
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
            (200, {"data": version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-7")
        self.assertEqual(len(self.calls("PATCH")), 1)
        self.assertEqual(self.calls("PATCH")[0]["body"], {"data": {
            "type": "appStoreVersions", "id": "v-7",
            "attributes": {"reviewType": "NOTARIZATION", "releaseType": "AFTER_APPROVAL"}}})
        self.assertIn("review type APP_STORE and release type MANUAL", result.stderr)
        self.assertIn("switched them to NOTARIZATION and AFTER_APPROVAL", result.stderr)

    def test_a_refused_release_type_switch_fails_with_apples_message(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", release_type="MANUAL")]})
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR", "title": "Conflict",
                               "detail": "releaseType cannot be changed."}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, "")
        self.assertIn("release type MANUAL", result.stderr)
        self.assertIn("switching it to AFTER_APPROVAL was refused", result.stderr)
        self.assertIn("releaseType cannot be changed.", result.stderr)
        self.assertNotIn("review type", result.stderr)

    def test_a_version_that_stays_on_a_manual_release_after_the_switch_is_refused(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", release_type="MANUAL")]})
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
            (200, {"data": version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", release_type="MANUAL")})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, "")
        self.assertIn("release type MANUAL after it was switched to AFTER_APPROVAL", result.stderr)

    def test_a_version_that_keeps_one_of_two_attributes_after_the_switch_is_refused(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type="APP_STORE",
                                              release_type="MANUAL")]})
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
            (200, {"data": version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", release_type="MANUAL")})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, "")
        self.assertIn("release type MANUAL after it was switched to NOTARIZATION and AFTER_APPROVAL", result.stderr)
        self.assertNotIn("review type NOTARIZATION after", result.stderr)

    def test_a_version_that_is_already_right_is_not_patched(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type="NOTARIZATION",
                                              release_type="AFTER_APPROVAL")]})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "v-7")
        self.assertEqual(self.calls("PATCH"), [])
        self.assertEqual(self.calls("POST"), [])
        self.assertNotIn("switched", result.stderr)

    def test_a_refused_review_type_switch_fails_with_apples_message(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type="APP_STORE")]})
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR", "title": "Conflict",
                               "detail": "reviewType cannot be changed."}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, "")
        self.assertIn("APP_STORE", result.stderr)
        self.assertIn("switching it to NOTARIZATION was refused", result.stderr)
        self.assertIn("reviewType cannot be changed.", result.stderr)

    def test_a_version_that_stays_on_another_review_type_after_the_switch_is_refused(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type="APP_STORE")]})
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-7")] = [
            (200, {"data": version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION", review_type="APP_STORE")})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(result.stdout, "")
        self.assertIn("after it was switched", result.stderr)

    def test_a_non_editable_version_is_not_patched(self):
        self.versions_route({"data": [version("v-7", "3.1.0", "IN_REVIEW", review_type="APP_STORE")]})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("IN_REVIEW", result.stderr)
        self.assertEqual(self.calls("PATCH"), [])

    def test_a_refused_create_fails_with_apples_message(self):
        self.fake.routes[("GET", f"/v1/apps/{APP_ID}/appStoreVersions")] = [(200, {"data": []})]
        self.fake.routes[("POST", "/v1/appStoreVersions")] = [
            (409, {"errors": [{"status": "409", "code": "ENTITY_ERROR", "title": "Conflict",
                               "detail": "Another version is editable."}]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.0.0")
        self.assertEqual(result.returncode, 1)
        self.assertIn("409", result.stderr)
        self.assertIn("Another version is editable.", result.stderr)
        self.assertIn("none to reuse", result.stderr)

    # whats-new

    def localization_routes(self, *localizations):
        self.fake.routes[("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations")] = [
            (200, {"data": [localization(*item) for item in localizations]})]
        for localization_id, locale in localizations:
            self.fake.routes[("PATCH", f"/v1/appStoreVersionLocalizations/{localization_id}")] = [
                (200, {"data": localization(localization_id, locale)})]

    def test_whats_new_writes_the_only_localization_from_its_language(self):
        expected = release_notes.read(NOTES)
        self.localization_routes(("l-1", "en-US"))
        result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(NOTES))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls("GET")[0]["query"]["limit"], ["200"])
        patches = self.calls("PATCH")
        self.assertEqual(len(patches), 1)
        self.assertEqual(patches[0]["path"], "/v1/appStoreVersionLocalizations/l-1")
        self.assertEqual(patches[0]["body"], {"data": {"type": "appStoreVersionLocalizations", "id": "l-1",
                                                       "attributes": {"whatsNew": expected["en"]}}})

    def test_whats_new_matches_each_locale_to_its_languages_section(self):
        expected = release_notes.read(NOTES)
        self.localization_routes(("l-1", "en-US"), ("l-2", "en-GB"), ("l-3", "de-DE"), ("l-4", "zh-Hant"))
        result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(NOTES))
        self.assertEqual(result.returncode, 0, result.stderr)
        written = {request["body"]["data"]["id"]: request["body"]["data"]["attributes"]["whatsNew"]
                   for request in self.calls("PATCH")}
        self.assertEqual(written, {"l-1": expected["en"], "l-2": expected["en"], "l-3": expected["de"],
                                   "l-4": expected["zh-Hant"]})

    def test_a_localization_without_a_section_is_refused_before_any_write(self):
        self.localization_routes(("l-1", "en-US"), ("l-2", "fr-FR"))
        result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(NOTES))
        self.assertEqual(result.returncode, 1)
        self.assertIn("fr-FR", result.stderr)
        self.assertIn("no fallback", result.stderr)
        self.assertEqual(self.calls("PATCH"), [])

    def test_the_notes_are_checked_before_any_request(self):
        incomplete = pathlib.Path(self.tmp.name) / "incomplete.md"
        incomplete.write_text("# 9.9.9\n\n## English\n\nNew.\n", encoding="utf-8")
        missing = pathlib.Path(self.tmp.name) / "missing.md"
        for label, notes, needle in (("missing", missing, str(missing)), ("incomplete", incomplete, "Deutsch")):
            with self.subTest(notes=label):
                result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(notes))
                self.assertEqual(result.returncode, 1)
                self.assertIn(needle, result.stderr)
                self.assertEqual(self.fake.requests, [])

    def test_a_version_without_localizations_is_refused(self):
        self.fake.routes[("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations")] = [
            (200, {"data": []})]
        result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(NOTES))
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.calls("PATCH"), [])

    def test_a_section_over_apples_limit_is_refused_before_any_write(self):
        text = NOTES.read_text(encoding="utf-8")
        start = text.index("## Deutsch")
        end = text.index("## 日本語")
        long_notes = pathlib.Path(self.tmp.name) / "long.md"
        long_notes.write_text(text[:start] + "## Deutsch\n\n" + "x" * 4001 + "\n\n" + text[end:], encoding="utf-8")
        self.localization_routes(("l-1", "en-US"), ("l-2", "de-DE"))
        result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(long_notes))
        self.assertEqual(result.returncode, 1)
        self.assertIn("de-DE", result.stderr)
        self.assertIn("4000", result.stderr)
        self.assertEqual(self.calls("PATCH"), [])

    # attach-build

    def test_attach_build_links_the_build_to_the_version(self):
        self.fake.routes[("PATCH", "/v1/appStoreVersions/v-1/relationships/build")] = [(204, None)]
        result = self.run_asc("attach-build", "--version-id", "v-1", "--build-id", "b-1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.calls()[0]["body"], {"data": {"type": "builds", "id": "b-1"}})

    # submit

    def submission(self, submission_id, state):
        return {"type": "reviewSubmissions", "id": submission_id,
                "attributes": {"platform": "IOS", "state": state}}

    def test_submit_creates_a_submission_adds_the_version_and_submits(self):
        self.fake.routes[("GET", "/v1/reviewSubmissions")] = [(200, {"data": []})]
        self.fake.routes[("POST", "/v1/reviewSubmissions")] = [
            (201, {"data": self.submission("s-1", "READY_FOR_REVIEW")})]
        self.fake.routes[("POST", "/v1/reviewSubmissionItems")] = [
            (201, {"data": {"type": "reviewSubmissionItems", "id": "i-1"}})]
        self.fake.routes[("PATCH", "/v1/reviewSubmissions/s-1")] = [
            (200, {"data": self.submission("s-1", "WAITING_FOR_REVIEW")})]
        result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "s-1")
        self.assertEqual([(r["method"], r["path"]) for r in self.calls()], [
            ("GET", "/v1/reviewSubmissions"), ("POST", "/v1/reviewSubmissions"),
            ("POST", "/v1/reviewSubmissionItems"), ("PATCH", "/v1/reviewSubmissions/s-1")])
        query = self.calls()[0]["query"]
        self.assertEqual(query["filter[app]"], [APP_ID])
        self.assertEqual(query["filter[platform]"], ["IOS"])
        posts = self.calls("POST")
        self.assertEqual(posts[0]["body"], {"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": APP_ID}}}}})
        self.assertEqual(posts[1]["body"], {"data": {
            "type": "reviewSubmissionItems",
            "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": "s-1"}},
                              "appStoreVersion": {"data": {"type": "appStoreVersions", "id": "v-1"}}}}})
        self.assertEqual(self.calls("PATCH")[0]["body"], {"data": {
            "type": "reviewSubmissions", "id": "s-1", "attributes": {"submitted": True}}})

    def test_submit_reuses_an_open_submission_that_holds_the_version(self):
        self.fake.routes[("GET", "/v1/reviewSubmissions")] = [
            (200, {"data": [self.submission("s-9", "READY_FOR_REVIEW")]})]
        self.fake.routes[("GET", "/v1/reviewSubmissions/s-9/items")] = [
            (200, {"data": [{"type": "reviewSubmissionItems", "id": "i-9", "relationships": {
                "appStoreVersion": {"data": {"type": "appStoreVersions", "id": "v-1"}}}}]})]
        self.fake.routes[("PATCH", "/v1/reviewSubmissions/s-9")] = [
            (200, {"data": self.submission("s-9", "WAITING_FOR_REVIEW")})]
        result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "s-9")
        self.assertEqual(self.calls("POST"), [])
        self.assertEqual(self.calls()[1]["query"]["include"], ["appStoreVersion"])

    def test_submit_adds_the_version_to_an_open_submission_without_it(self):
        # 2026-11-29: the item POST was refused after the submission had been created, which left it open and empty.
        # The next run puts the version into that submission; it does not create a second one.
        self.fake.routes[("GET", "/v1/reviewSubmissions")] = [
            (200, {"data": [self.submission("s-9", "READY_FOR_REVIEW")]})]
        self.fake.routes[("GET", "/v1/reviewSubmissions/s-9/items")] = [(200, {"data": []})]
        self.fake.routes[("POST", "/v1/reviewSubmissionItems")] = [
            (201, {"data": {"type": "reviewSubmissionItems", "id": "i-1"}})]
        self.fake.routes[("PATCH", "/v1/reviewSubmissions/s-9")] = [
            (200, {"data": self.submission("s-9", "WAITING_FOR_REVIEW")})]
        result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), "s-9")
        self.assertEqual([(r["method"], r["path"]) for r in self.calls()], [
            ("GET", "/v1/reviewSubmissions"), ("GET", "/v1/reviewSubmissions/s-9/items"),
            ("POST", "/v1/reviewSubmissionItems"), ("PATCH", "/v1/reviewSubmissions/s-9")])
        self.assertEqual(self.calls("POST")[0]["body"], {"data": {
            "type": "reviewSubmissionItems",
            "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": "s-9"}},
                              "appStoreVersion": {"data": {"type": "appStoreVersions", "id": "v-1"}}}}})

    def test_a_refused_item_lists_the_errors_apple_associates_with_it(self):
        self.fake.routes[("GET", "/v1/reviewSubmissions")] = [(200, {"data": []})]
        self.fake.routes[("POST", "/v1/reviewSubmissions")] = [
            (201, {"data": self.submission("s-1", "READY_FOR_REVIEW")})]
        self.fake.routes[("POST", "/v1/reviewSubmissionItems")] = [
            (409, {"errors": [{
                "status": "409", "code": "STATE_ERROR.ENTITY_STATE_INVALID", "title": "The request cannot be "
                "fulfilled because of the state of another resource.",
                "detail": "appStoreVersions with id 'v-1' is not in valid state. This resource cannot be reviewed.",
                "meta": {"associatedErrors": {"/v1/appStoreVersions/v-1": [
                    {"code": "ENTITY_ERROR.ATTRIBUTE.REQUIRED", "title": "Missing attribute",
                     "detail": "You must provide a value for the attribute 'contactPhone'."}]}}}]})]
        result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("409", result.stderr)
        self.assertIn("is not in valid state", result.stderr)
        self.assertIn("associated errors: /v1/appStoreVersions/v-1: ENTITY_ERROR.ATTRIBUTE.REQUIRED", result.stderr)
        self.assertIn("contactPhone", result.stderr)

    def open_submission_with(self, items, **extra):
        self.fake.routes[("GET", "/v1/reviewSubmissions")] = [
            (200, {"data": [self.submission("s-9", "READY_FOR_REVIEW")]})]
        self.fake.routes[("GET", "/v1/reviewSubmissions/s-9/items")] = [(200, {"data": items, **extra})]

    def submission_item(self, item_id, version_id=None, relationships=True):
        data = {"type": "appStoreVersions", "id": version_id} if version_id else None
        item = {"type": "reviewSubmissionItems", "id": item_id}
        if relationships:
            item["relationships"] = {"appStoreVersion": {"data": data}}
        return item

    def test_submit_refuses_an_open_submission_that_holds_other_items_and_sends_nothing(self):
        # WR-04: PATCH submitted=true sends every item of the submission to review. The message names the cause and
        # the item IDs: an item for another version is somebody else's draft, an item whose version cannot be read
        # may be this version's own with its linkage missing.
        another = "items for another version"
        unreadable = "items whose version could not be read"
        cases = {
            "another version": ([self.submission_item("i-1", "v-0")], [f"{another} (i-1 for version v-0)"],
                                [unreadable]),
            "this version and another": ([self.submission_item("i-1", "v-1"), self.submission_item("i-2", "v-0")],
                                         [f"{another} (i-2 for version v-0)"], [unreadable, "i-1"]),
            "two other versions": ([self.submission_item("i-1", "v-0"), self.submission_item("i-2", "v-3")],
                                   [f"{another} (i-1 for version v-0, i-2 for version v-3)"], [unreadable]),
            "an item of another kind": ([self.submission_item("i-1", None)], [f"{unreadable} (i-1)"], [another]),
            "this version and an item of another kind": ([self.submission_item("i-1", "v-1"),
                                                          self.submission_item("i-2", None)],
                                                         [f"{unreadable} (i-2)"], [another, "i-1"]),
            "an item without relationships": ([self.submission_item("i-1", relationships=False)],
                                              [f"{unreadable} (i-1)"], [another]),
            "both causes": ([self.submission_item("i-1", "v-0"), self.submission_item("i-2", None),
                             self.submission_item("i-3", relationships=False)],
                            [f"{another} (i-1 for version v-0)", f"{unreadable} (i-2, i-3)"], []),
        }
        for name, (items, present, absent) in cases.items():
            with self.subTest(name):
                self.reset_calls()
                self.open_submission_with(items)
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout, "")
                self.assertIn("::error::Review submission s-9 already holds ", result.stderr)
                self.assertIn("would send them to review too", result.stderr)
                for text in present:
                    self.assertIn(text, result.stderr)
                for text in absent:
                    self.assertNotIn(text, result.stderr)
                self.assertNotIn("Traceback", result.stderr)
                self.assertEqual([r for r in self.calls() if r["method"] != "GET"], [])

    def test_submit_refuses_an_item_list_it_has_not_read_to_the_end(self):
        self.open_submission_with([self.submission_item("i-1", "v-1")],
                                  links={"next": f"{self.fake.base_url}/v1/reviewSubmissions/s-9/items?cursor=2"})
        result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("already holds more items than this client has read", result.stderr)
        self.assertNotIn("another version", result.stderr)
        self.assertNotIn("could not be read", result.stderr)
        self.assertEqual([r for r in self.calls() if r["method"] != "GET"], [])

    def test_submit_still_reuses_an_open_submission_that_holds_only_the_version(self):
        self.open_submission_with([self.submission_item("i-1", "v-1")], links={"self": "x"})
        self.fake.routes[("PATCH", "/v1/reviewSubmissions/s-9")] = [
            (200, {"data": self.submission("s-9", "WAITING_FOR_REVIEW")})]
        result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "PATCH"])

    def test_submit_refuses_while_another_submission_is_in_review(self):
        for state in ("WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES"):
            with self.subTest(state=state):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/reviewSubmissions")] = [
                    (200, {"data": [self.submission("s-9", state)]})]
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assertEqual(result.returncode, 1)
                self.assertIn(state, result.stderr)
                self.assertEqual([r for r in self.calls() if r["method"] != "GET"], [])

    # IDs taken from App Store Connect's answers (review iteration 10, IN-01)

    MISSING_IDS = (("missing", ...), ("null", None), ("empty", ""), ("numeric", 7))

    def with_id(self, resource, value):
        resource = dict(resource)
        if value is ...:
            del resource["id"]
        else:
            resource["id"] = value
        return resource

    def assert_refused_cleanly(self, result, message):
        self.assertEqual(result.returncode, 1)
        self.assertIn(message, result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.assertEqual(result.stdout, "")
        for request in self.fake.requests:
            self.assertNotIn("None", request["path"])

    def test_a_build_upload_created_without_an_id_uploads_nothing(self):
        upload = {"type": "buildUploads", "id": "u-1"}
        cases = [("no data", {}, "holds no upload")] + [
            (name, {"data": self.with_id(upload, value)}, "gives it no ID") for name, value in self.MISSING_IDS]
        for name, answer, message in cases:
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024)
                self.fake.routes[("POST", "/v1/buildUploads")] = [(201, answer)]
                result = self.run_upload("--interval", "0")
                self.assert_refused_cleanly(result, f"the build upload of 3.0.0 (159), but its answer {message}")
                self.assertEqual([r["method"] for r in self.calls()], ["POST"])
                self.assertEqual(self.storage.requests, [])

    def test_a_build_upload_file_created_without_an_id_uploads_nothing(self):
        ops = [operation(self.storage, 1, 0, len(self.CONTENT))]
        upload_file = {"type": "buildUploadFiles", "id": "f-1", "attributes": {"uploadOperations": ops}}
        cases = [("no data", {"data": None}, "holds no file")] + [
            (name, {"data": self.with_id(upload_file, value)}, "gives it no ID") for name, value in self.MISSING_IDS]
        for name, answer, message in cases:
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024, ops)
                self.fake.routes[("POST", "/v1/buildUploadFiles")] = [(201, answer)]
                result = self.run_upload("--interval", "0")
                self.assert_refused_cleanly(result, f"the file of the build upload of 3.0.0 (159), but its answer "
                                                    f"{message}")
                self.assertEqual([r["method"] for r in self.calls()], ["POST", "POST"])
                self.assertEqual(self.storage.requests, [])

    def test_a_valid_build_listed_without_an_id_is_not_printed(self):
        for name, value in self.MISSING_IDS:
            with self.subTest(case=name):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/builds")] = [
                    (200, {"data": [self.with_id(build("b-1", "159", "VALID"), value)]})]
                result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                                      "--interval", "0", "--timeout", "30")
                self.assert_refused_cleanly(result, "lists build 159 of version 3.0.0 without an ID")

    def test_a_localization_listed_without_an_id_writes_nothing(self):
        for name, value in self.MISSING_IDS:
            with self.subTest(case=name):
                self.reset_calls()
                self.localization_routes(("l-1", "en-US"))
                self.fake.routes[("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations")] = [
                    (200, {"data": [localization("l-1", "en-US"),
                                    self.with_id(localization("l-2", "zh-Hant"), value)]})]
                result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(NOTES))
                self.assert_refused_cleanly(result, "lists the zh-Hant localization of version v-1 without an ID. "
                                                    "Nothing was written.")
                self.assertEqual(self.calls("PATCH"), [])

    def test_an_open_submission_listed_without_an_id_submits_nothing(self):
        for name, value in self.MISSING_IDS:
            with self.subTest(case=name):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/reviewSubmissions")] = [
                    (200, {"data": [self.with_id(self.submission("s-9", "READY_FOR_REVIEW"), value)]})]
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assert_refused_cleanly(result, "lists an open review submission without an ID")
                self.assertEqual([r["method"] for r in self.calls()], ["GET"])

    def test_a_submission_created_without_an_id_submits_nothing(self):
        cases = [("no data", {}, "holds no submission")] + [
            (name, {"data": self.with_id(self.submission("s-1", "READY_FOR_REVIEW"), value)}, "gives it no ID")
            for name, value in self.MISSING_IDS]
        for name, answer, message in cases:
            with self.subTest(case=name):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/reviewSubmissions")] = [(200, {"data": []})]
                self.fake.routes[("POST", "/v1/reviewSubmissions")] = [(201, answer)]
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assert_refused_cleanly(result, f"created a review submission, but its answer {message}")
                self.assertEqual([r["method"] for r in self.calls()], ["GET", "POST"])

    # The form of an ID, and the shape around it (review iteration 11, IN-01 and IN-02)

    def test_a_build_id_that_could_forge_a_workflow_output_is_not_printed(self):
        for name, value in (("newline", "b-1\nforged=1"), ("equals sign", "b=1"), ("space", "b 1"),
                            ("carriage return", "b-1\r"), ("slash", "b/1"), ("dot", "b.1")):
            with self.subTest(case=name):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build(value, "159", "VALID")]})]
                result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                                      "--interval", "0", "--timeout", "30")
                self.assert_refused_cleanly(result, "lists build 159 of version 3.0.0 without an ID")

    def test_a_build_id_with_letters_digits_and_hyphens_is_printed(self):
        for value in ("b-1", "A1b2-C3", "6f9619ff-8b86-d011-b42d-00c04fc964ff", "123456"):
            with self.subTest(value=value):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build(value, "159", "VALID")]})]
                result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                                      "--interval", "0", "--timeout", "30")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout, value + "\n")

    def test_a_version_id_that_could_forge_a_workflow_output_is_refused(self):
        self.fake.routes[("GET", f"/v1/apps/{APP_ID}/appStoreVersions")] = [
            (200, {"data": [self.with_id(version("v-1", "3.0.0", "PREPARE_FOR_SUBMISSION"), "v-1\nforged=1")]})]
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.0.0")
        self.assert_refused_cleanly(result, "lists iOS version 3.0.0 without an ID")
        self.assertEqual([r for r in self.calls() if r["method"] != "GET"], [])

    def test_a_localization_listed_without_attributes_writes_nothing(self):
        for name, entry in (("no attributes", {"type": "appStoreVersionLocalizations", "id": "l-2"}),
                            ("null attributes", {"type": "appStoreVersionLocalizations", "id": "l-2",
                                                 "attributes": None}),
                            ("no locale", {"type": "appStoreVersionLocalizations", "id": "l-2", "attributes": {}}),
                            ("not an object", "l-2")):
            with self.subTest(case=name):
                self.reset_calls()
                self.localization_routes(("l-1", "en-US"))
                self.fake.routes[("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations")] = [
                    (200, {"data": [localization("l-1", "en-US"), entry]})]
                result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(NOTES))
                self.assert_refused_cleanly(result, "lists a localization of version v-1 without a locale. "
                                                    "Nothing was written.")
                self.assertEqual(self.calls("PATCH"), [])

    def test_a_submission_listed_without_attributes_submits_nothing(self):
        for name, entry in (("no attributes", {"type": "reviewSubmissions", "id": "s-9"}),
                            ("null attributes", {"type": "reviewSubmissions", "id": "s-9", "attributes": None}),
                            ("no state", {"type": "reviewSubmissions", "id": "s-9", "attributes": {}}),
                            ("not an object", "s-9")):
            with self.subTest(case=name):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/reviewSubmissions")] = [(200, {"data": [entry]})]
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assert_refused_cleanly(result, "lists a review submission without a state. "
                                                    "Nothing was submitted.")
                self.assertEqual([r["method"] for r in self.calls()], ["GET"])

    def test_a_busy_submission_listed_without_an_id_is_refused_clearly(self):
        for name, value in self.MISSING_IDS:
            with self.subTest(case=name):
                self.reset_calls()
                self.fake.routes[("GET", "/v1/reviewSubmissions")] = [
                    (200, {"data": [self.with_id(self.submission("s-9", "IN_REVIEW"), value)]})]
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assert_refused_cleanly(result, "lists a review submission that is IN_REVIEW without an ID")
                self.assertEqual([r["method"] for r in self.calls()], ["GET"])

    NOT_OBJECTS = (("string", "oops"), ("null", None), ("number", 7), ("list", ["x"]))

    def test_a_failed_upload_with_entries_that_are_not_objects_still_says_why(self):
        for name, junk in self.NOT_OBJECTS:
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024)
                self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, upload_state(
                    "FAILED", errors=[junk, {"code": "ASSET_DESCRIPTION_MISSING", "description": "Missing."}],
                    warnings=[junk]))]
                result = self.run_upload("--interval", "0")
                self.assertEqual(result.returncode, 1)
                self.assertNotIn("Traceback", result.stderr)
                self.assertEqual(result.stdout, "")
                self.assertIn("ASSET_DESCRIPTION_MISSING: Missing.", result.stderr)

    def test_a_failed_upload_whose_issue_lists_are_not_lists_does_not_crash(self):
        for name, junk in self.NOT_OBJECTS + (("object", {"code": "X"}),):
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024)
                payload = upload_state("FAILED")
                payload["data"]["attributes"]["state"].update(errors=junk, warnings=junk)
                self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, payload)]
                result = self.run_upload("--interval", "0")
                self.assertEqual(result.returncode, 1)
                self.assertNotIn("Traceback", result.stderr)
                self.assertIn("FAILED", result.stderr)

    def test_an_upload_poll_whose_answer_is_not_an_object_keeps_polling(self):
        shapes = (("data is a list", {"data": [{"attributes": {"state": {"state": "COMPLETE"}}}]}),
                  ("data is a string", {"data": "u-1"}),
                  ("attributes is a list", {"data": {"id": "u-1", "attributes": ["COMPLETE"]}}),
                  ("state is a list", {"data": {"id": "u-1", "attributes": {"state": ["COMPLETE"]}}}),
                  ("state is a string", {"data": {"id": "u-1", "attributes": {"state": "COMPLETE"}}}))
        for name, junk in shapes:
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024)
                self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, junk), (200, upload_state("COMPLETE"))]
                result = self.run_upload("--interval", "0")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertNotIn("Traceback", result.stderr)
                self.assertEqual(result.stdout.strip(), "u-1")
                self.assertEqual(len(self.calls("GET")), 2)

    def test_a_complete_upload_with_warnings_that_are_not_objects_is_still_complete(self):
        for name, junk in self.NOT_OBJECTS:
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024)
                payload = upload_state("COMPLETE", warnings=[junk, {"code": "W1", "description": "Careful."}])
                payload["data"]["attributes"]["state"]["infos"] = [junk]
                self.fake.routes[("GET", "/v1/buildUploads/u-1")] = [(200, payload)]
                result = self.run_upload("--interval", "0")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertNotIn("Traceback", result.stderr)
                self.assertIn("Apple: W1: Careful.", result.stderr)
                self.assertEqual(result.stdout.strip(), "u-1")

    # Objects and lists in an answer (review iteration 13, IN-01)

    NOT_OBJECTS_OR_LISTS = (("list", ["x"]), ("string", "oops"), ("number", 7), ("true", True))

    def test_the_file_of_an_upload_with_attributes_that_are_not_an_object_uploads_nothing(self):
        for name, junk in self.NOT_OBJECTS_OR_LISTS:
            with self.subTest(case=name):
                self.reset_calls()
                self.upload_routes(self.CONTENT, 1024)
                self.fake.routes[("POST", "/v1/buildUploadFiles")] = [
                    (201, {"data": {"type": "buildUploadFiles", "id": "f-1", "attributes": junk}})]
                result = self.run_upload("--interval", "0")
                self.assert_refused_cleanly(result, "App Store Connect gave no upload operations for the file. "
                                                    "Nothing was uploaded.")
                self.assertEqual(self.storage.requests, [])

    def test_an_item_whose_relationships_are_not_objects_is_refused_as_unreadable(self):
        shapes = (("relationships is a list", ["x"]),
                  ("relationships is a string", "x"),
                  ("appStoreVersion is a list", {"appStoreVersion": ["x"]}),
                  ("appStoreVersion is a string", {"appStoreVersion": "v-1"}),
                  ("its data is a list", {"appStoreVersion": {"data": ["v-1"]}}),
                  ("its data is a string", {"appStoreVersion": {"data": "v-1"}}))
        for name, relationships in shapes:
            with self.subTest(case=name):
                self.reset_calls()
                item = {"type": "reviewSubmissionItems", "id": "i-1", "relationships": relationships}
                self.open_submission_with([item])
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assert_refused_cleanly(result, "already holds items whose version could not be read (i-1)")
                self.assertEqual([r for r in self.calls() if r["method"] != "GET"], [])

    def test_an_item_list_whose_links_are_not_an_object_has_no_next_page(self):
        for name, junk in self.NOT_OBJECTS_OR_LISTS:
            with self.subTest(case=name):
                self.reset_calls()
                self.open_submission_with([self.submission_item("i-1", "v-1")], links=junk)
                self.fake.routes[("PATCH", "/v1/reviewSubmissions/s-9")] = [
                    (200, {"data": self.submission("s-9", "WAITING_FOR_REVIEW")})]
                result = self.run_asc("submit", "--app", APP_ID, "--version-id", "v-1")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertNotIn("Traceback", result.stderr)
                self.assertEqual([r["method"] for r in self.calls()], ["GET", "GET", "PATCH"])

    def test_a_version_list_whose_links_are_not_an_object_has_no_next_page(self):
        for name, junk in self.NOT_OBJECTS_OR_LISTS:
            with self.subTest(case=name):
                self.reset_calls()
                self.versions_route({"data": []},
                                    {"data": [version("v-7", "3.1.0", "PREPARE_FOR_SUBMISSION")], "links": junk})
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertNotIn("Traceback", result.stderr)
                self.assertEqual(result.stdout.strip(), "v-7")

    def test_a_list_of_data_that_is_not_a_list_is_an_empty_list(self):
        for name, junk in self.NOT_OBJECTS_OR_LISTS[1:] + (("object", {"id": "x"}), ("null", None)):
            with self.subTest(case=name):
                self.assertEqual(asc.entries_of({"data": junk}), [])
        self.assertEqual(asc.entries_of({"data": [1]}), [1])
        self.assertEqual(asc.entries_of(None), [])
        self.assertEqual(asc.entries_of(["data"]), [])

    def test_asc_reads_no_answer_with_a_bare_default_or_a_chained_get(self):
        # The sweep of review iteration 13: every read of an answer goes through object_of, list_of, data_of,
        # attributes_of, entries_of or link_next, which return an object or a list whatever the answer holds. A bare
        # `or {}` / `or []` after a `.get(...)` passes a list or a string on, and `.get(...).get(...)` meets it.
        source = pathlib.Path(asc.__file__).read_text(encoding="utf-8")
        patterns = {"an `or` default to an object or a list": r"\bor\s*(\{\}|\[\]|\(\))",
                    "a chained get": r"\.get\([^()]*\)\.get\(",
                    "a get on an index": r"\]\.get\(",
                    "an index on a call": r"\)\[\"",
                    "an index of a name by a key": r"[a-z_]\[\"[A-Za-z]+\"\]"}
        for name, pattern in patterns.items():
            with self.subTest(pattern=name):
                code = [line for line in source.splitlines() if not line.lstrip().startswith("#")]
                self.assertEqual([line for line in code if re.search(pattern, line)], [])

    # A value of an unexpected type, and a string that is not a URL (review iteration 14)

    def test_a_version_whose_state_is_a_list_or_an_object_is_refused_with_a_message(self):
        for name, junk in (("list", ["x"]), ("object", {"a": 1}), ("number", 7), ("null", None), ("true", True)):
            with self.subTest(case=name):
                self.reset_calls()
                listed = version("v-7", "3.0.0", "PREPARE_FOR_SUBMISSION")
                listed["attributes"]["appVersionState"] = junk
                listed["attributes"].pop("appStoreState", None)
                self.fake.routes[("GET", f"/v1/apps/{APP_ID}/appStoreVersions")] = [(200, {"data": [listed]})]
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.0.0")
                self.assert_refused_cleanly(result, "Version 3.0.0 is None in App Store Connect and cannot take a "
                                                    "new build")
                self.assertEqual([r for r in self.calls() if r["method"] != "GET"], [])

    def test_a_next_page_link_that_is_not_a_url_is_not_followed(self):
        for link in ("https://[bad/x", "https://[::1/x?c=1", "http://[/"):
            with self.subTest(link=link):
                self.reset_calls()
                self.versions_route({"data": []}, {"data": [], "links": {"next": link}})
                result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
                self.assert_refused_cleanly(result, "next-page link goes to somewhere else")
                self.assertIn("was not followed", result.stderr)
                self.assertEqual(self.calls("POST"), [])
                self.assertEqual(len(self.calls("GET")), 2)

    def test_an_upload_operation_that_cannot_be_encoded_uploads_nothing(self):
        # Review iteration 15: refused before the first part, not mid-upload after earlier parts were sent.
        content = self.CONTENT
        for name, change, message in (
                ("a non-ASCII path", lambda op: op.update(url=op["url"].replace("/upload/", "/upload/\u00fc")),
                 "URL is not a valid URL"),
                ("a header value in Japanese", lambda op: op.update(
                    requestHeaders=[{"name": "X-A", "value": "日本"}]), "lists a header that cannot be sent"),
                ("a header name that is not a token", lambda op: op.update(
                    requestHeaders=[{"name": "X Bad", "value": "x"}]), "lists a header that cannot be sent")):
            with self.subTest(case=name):
                self.reset_calls()
                good = [operation(self.storage, number, offset, min(1024, len(content) - offset))
                        for number, offset in enumerate(range(0, len(content), 1024), start=1)]
                change(good[-1])
                self.upload_routes(content, 1024, ops=good)
                result = self.run_upload("--interval", "0")
                self.assert_refused_cleanly(result, message)
                self.assertIn("Nothing was uploaded.", result.stderr)
                self.assertNotIn("secret-sig", result.stderr)
                self.assertEqual(self.storage.requests, [])

    def test_a_next_page_link_with_a_lone_surrogate_in_its_query_is_not_followed(self):
        self.reset_calls()
        link = f"{self.fake.base_url}{self.VERSIONS_PATH}?cursor=\ud800"
        self.versions_route({"data": []}, {"data": [], "links": {"next": link}})
        result = self.run_asc("ensure-version", "--app", APP_ID, "--version", "3.1.0")
        self.assert_refused_cleanly(result, "next-page link has a query that cannot be read; it was not followed")
        self.assertEqual(self.calls("POST"), [])

    def test_an_upload_operation_whose_url_is_not_a_url_uploads_nothing(self):
        bad = operation(self.storage, 1, 0, len(self.CONTENT))
        bad["url"] = "https://[bad/x?X-Signature=secret-sig-1"
        self.upload_routes(self.CONTENT, 1024, ops=[bad])
        result = self.run_upload("--interval", "0")
        self.assert_refused_cleanly(result, "An upload operation's URL is not a valid URL. Nothing was uploaded.")
        self.assertNotIn("secret-sig", result.stderr)
        self.assertEqual(self.storage.requests, [])

    # adp-id

    ADP_PATH = "/v1/appStoreVersions/v-7/alternativeDistributionPackage"

    def adp_routes(self, listed, answer):
        self.fake.routes[("GET", self.VERSIONS_PATH)] = [(200, {"data": listed})]
        self.fake.routes[("GET", self.ADP_PATH)] = [answer]

    def run_adp_id(self):
        return self.run_asc("adp-id", "--app", APP_ID, "--version", "3.1.0")

    def test_adp_id_prints_the_versions_adp_id(self):
        self.adp_routes([version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")], (200, {"data": package(ADP_ID)}))
        result = self.run_adp_id()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, ADP_ID + "\n")
        self.assertIn("Version 3.1.0 has ADP", result.stderr)
        query = self.calls()[0]["query"]
        self.assertEqual(query["filter[platform]"], ["IOS"])
        self.assertEqual(query["filter[versionString]"], ["3.1.0"])
        self.assertEqual([r["path"] for r in self.calls()], [self.VERSIONS_PATH, self.ADP_PATH])

    def test_adp_id_reads_the_exact_version_only(self):
        self.adp_routes([version("v-1", "3.1", "READY_FOR_DISTRIBUTION"),
                         version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")], (200, {"data": package(ADP_ID)}))
        result = self.run_adp_id()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, ADP_ID + "\n")
        self.assertEqual(self.calls()[1]["path"], self.ADP_PATH)

    def test_adp_id_refuses_a_version_app_store_connect_does_not_list(self):
        for name, listed in (("none", []), ("another version", [version("v-1", "3.1", "READY_FOR_DISTRIBUTION")])):
            with self.subTest(name=name):
                self.reset_calls()
                self.adp_routes(listed, (200, {"data": package(ADP_ID)}))
                result = self.run_adp_id()
                self.assertEqual(result.returncode, 1)
                self.assertIn("App Store Connect lists no iOS version 3.1.0 for app 1234567890. Check the version and "
                              "dispatch again.", result.stderr)
                self.assertEqual(result.stdout, "")
                self.assertEqual(len(self.calls()), 1)

    def test_adp_id_refuses_a_listed_version_without_an_id(self):
        self.adp_routes([{"type": "appStoreVersions", "attributes": {"versionString": "3.1.0"}}],
                        (200, {"data": package(ADP_ID)}))
        result = self.run_adp_id()
        self.assertEqual(result.returncode, 1)
        self.assertIn("without an ID", result.stderr)
        self.assertEqual(len(self.calls()), 1)

    def test_adp_id_says_apple_has_not_accepted_a_version_without_an_adp(self):
        cases = {"null": (200, {"data": None}),
                 "404": (404, {"errors": [{"status": "404", "code": "NOT_FOUND", "title": "Not found"}]})}
        for name, answer in cases.items():
            with self.subTest(name=name):
                self.reset_calls()
                self.adp_routes([version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")], answer)
                result = self.run_adp_id()
                self.assertEqual(result.returncode, 1)
                self.assertIn("Apple has not accepted version 3.1.0 yet (no ADP); dispatch again after the acceptance "
                              "email.", result.stderr)
                self.assertEqual(result.stdout, "")
                self.assertEqual([r["path"] for r in self.calls()], [self.VERSIONS_PATH, self.ADP_PATH])

    def test_adp_id_names_any_other_refusal_with_its_status(self):
        self.adp_routes([version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")],
                        (403, {"errors": [{"status": "403", "code": "FORBIDDEN_ERROR", "title": "Forbidden",
                                           "detail": "The API key in use does not allow this request."}]}))
        result = self.run_adp_id()
        self.assertEqual(result.returncode, 1)
        self.assertIn("returned 403", result.stderr)
        self.assertIn("The API key in use does not allow this request.", result.stderr)
        self.assertNotIn("has not accepted", result.stderr)
        self.assertEqual(result.stdout, "")

    def test_adp_id_refuses_an_id_that_is_not_a_bare_uuid(self):
        answers = {"a URL": (200, {"data": package("https://api.altstore.io/adps/" + ADP_ID)}),
                   "a short ID": (200, {"data": package("453ead28")}),
                   "a trailing newline": (200, {"data": package(ADP_ID + "\n")}),
                   "no ID": (200, {"data": {"type": "alternativeDistributionPackages"}}),
                   "a list": (200, {"data": [package(ADP_ID)]}),
                   "no data": (200, {})}
        for name, answer in answers.items():
            with self.subTest(name=name):
                self.reset_calls()
                self.adp_routes([version("v-7", "3.1.0", "PENDING_DEVELOPER_RELEASE")], answer)
                result = self.run_adp_id()
                self.assertEqual(result.returncode, 1)
                self.assertIn("has no ID that is a bare UUID", result.stderr)
                self.assertEqual(result.stdout, "")
                self.assertNotIn("https://api.altstore.io", result.stderr)

    # the call record (D-21) and the logs

    def run_whole_sequence(self):
        self.upload_routes(bytes(range(256)) * 6, 1024)
        self.fake.routes.update({
            ("GET", "/v1/builds"): [(200, {"data": []}), (200, {"data": [build("b-1", "159", "VALID")]})],
            ("GET", f"/v1/apps/{APP_ID}/appStoreVersions"): [
                # ensure-version reads the filtered list and then the whole one; adp-id reads the filtered one.
                (200, {"data": []}), (200, {"data": []}),
                (200, {"data": [version("v-1", "3.0.0", "PENDING_DEVELOPER_RELEASE")]})],
            ("POST", "/v1/appStoreVersions"): [(201, {"data": version("v-1", "3.0.0", "PREPARE_FOR_SUBMISSION")})],
            ("GET", "/v1/appStoreVersions/v-1/appStoreVersionLocalizations"): [
                (200, {"data": [localization("l-1", "en-US")]})],
            ("PATCH", "/v1/appStoreVersionLocalizations/l-1"): [(200, {"data": localization("l-1", "en-US")})],
            ("PATCH", "/v1/appStoreVersions/v-1/relationships/build"): [(204, None)],
            ("GET", "/v1/reviewSubmissions"): [(200, {"data": []})],
            ("POST", "/v1/reviewSubmissions"): [(201, {"data": self.submission("s-1", "READY_FOR_REVIEW")})],
            ("POST", "/v1/reviewSubmissionItems"): [(201, {"data": {"type": "reviewSubmissionItems", "id": "i-1"}})],
            ("PATCH", "/v1/reviewSubmissions/s-1"): [(200, {"data": self.submission("s-1", "WAITING_FOR_REVIEW")})],
            ("GET", "/v1/appStoreVersions/v-1/alternativeDistributionPackage"): [(200, {"data": package(ADP_ID)})],
        })
        for args in (("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159"),
                     ("upload", "--app", APP_ID, "--version", "3.0.0", "--build", "159", "--ipa", str(self.ipa),
                      "--interval", "0"),
                     ("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159", "--interval", "0"),
                     ("ensure-version", "--app", APP_ID, "--version", "3.0.0"),
                     ("whats-new", "--version-id", "v-1", "--notes", str(NOTES)),
                     ("attach-build", "--version-id", "v-1", "--build-id", "b-1"),
                     ("submit", "--app", APP_ID, "--version-id", "v-1"),
                     ("adp-id", "--app", APP_ID, "--version", "3.0.0")):
            result = self.run_asc(*args)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_the_call_record_has_one_line_per_call_and_only_the_allowed_fields(self):
        self.run_whole_sequence()
        text = self.record.read_text(encoding="utf-8")
        lines = [json.loads(line) for line in text.splitlines()]
        self.assertEqual(len(lines), len(self.fake.requests) + len(self.storage.requests))
        asc_lines = [line for line in lines if "path" in line]
        part_lines = [line for line in lines if "url" in line]
        self.assertEqual(len(asc_lines) + len(part_lines), len(lines))
        for line, request in zip(asc_lines, self.fake.requests):
            with self.subTest(line=line):
                self.assertEqual(set(line), {"method", "path", "status", "keyID"})
                self.assertEqual((line["method"], line["path"]), (request["method"], request["path"]))
                self.assertEqual(line["keyID"], KEY_ID)
        for line in part_lines:
            with self.subTest(line=line):
                self.assertEqual(set(line), {"method", "url", "status", "part"})
                self.assertEqual(line["method"], "PUT")
        self.assertNotIn("?", text)
        self.assertEqual([line["status"] for line in lines],
                         [200, 201, 201, 200, 200, 200, 200, 200, 200, 200, 201, 200, 200, 204, 200, 201, 201, 200,
                          200, 200])

    def test_every_call_is_logged_with_method_path_status_and_key(self):
        self.run_whole_sequence()
        for request in self.fake.requests:
            with self.subTest(request=request["path"]):
                self.assertRegex(self.outputs, rf"(?m)ASC {request['method']} {re.escape(request['path'])} \d{{3}} "
                                               rf"key={KEY_ID}$")
        for request in self.storage.requests:
            with self.subTest(part=request["path"]):
                self.assertRegex(self.outputs, rf"(?m)^UPLOAD PUT {re.escape(self.storage.base_url + request['path'])}"
                                               rf" 200 part=\d+$")

    def test_neither_the_key_nor_a_token_reaches_the_logs_or_the_record(self):
        self.run_whole_sequence()
        record = self.record.read_text(encoding="utf-8")
        tokens = {request["authorization"].removeprefix("Bearer ") for request in self.fake.requests}
        self.assertTrue(tokens)
        key_lines = [line for line in self.key.read_text().splitlines() if line and not line.startswith("-----")]
        self.assertTrue(key_lines)
        for haystack_name, haystack in (("record", record), ("stdout and stderr", self.outputs)):
            for token in tokens:
                with self.subTest(haystack=haystack_name, part="token"):
                    self.assertNotIn(token, haystack)
                    for part in token.split("."):
                        self.assertNotIn(part, haystack)
            for line in key_lines:
                with self.subTest(haystack=haystack_name, part="key"):
                    self.assertNotIn(line, haystack)
            self.assertNotIn("Bearer", haystack)
            self.assertNotIn("PRIVATE KEY", haystack)
            self.assertNotIn("secret-sig", haystack)
            self.assertNotIn("X-Signature", haystack)

    def test_missing_credentials_fail_before_any_request(self):
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(("ASC_", "APP_STORE_CONNECT_"))}
        env["ASC_BASE_URL"] = self.fake.base_url
        result = subprocess.run([sys.executable, str(ASC), "check-build", "--app", APP_ID, "--version", "3.0.0",
                                 "--build", "159"], capture_output=True, text=True, env=env, timeout=60)
        self.assertEqual(result.returncode, 1)
        self.assertIn("Missing environment: APP_STORE_CONNECT_KEY_ID, ASC_KEY_PATH.", result.stderr)
        self.assertEqual(self.fake.requests, [])


@unittest.skipUnless(OPENSSL, "openssl is not installed")
class OperatorInputTests(unittest.TestCase):
    """What the operator or the runner supplies (review iteration 16): an environment variable, a command-line value,
    a file the tool opens or writes, a program it runs. Each fails with an `::error::` line that names the input and
    not its value, never with a traceback."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = pathlib.Path(self.tmp.name)
        self.key = make_key(self.tmp.name)
        self.fake = FakeASC()
        self.addCleanup(self.fake.close)

    def run_asc(self, *args, env=None):
        base = {key: value for key, value in os.environ.items()
                if not key.startswith(("ASC_", "APP_STORE_CONNECT_"))}
        base.update({"ASC_BASE_URL": self.fake.base_url, "APP_STORE_CONNECT_KEY_ID": KEY_ID,
                     "ASC_KEY_PATH": str(self.key)})
        base.update(env or {})
        return subprocess.run([sys.executable, str(ASC), *args], capture_output=True, text=True, env=base,
                              timeout=60)

    CHECK = ("check-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159")

    def assert_message(self, result, message, secret=None):
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("::error::", result.stderr)
        self.assertIn(message, result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.assertEqual(result.stdout, "")
        if secret:
            self.assertNotIn(secret, result.stderr)

    def test_a_base_url_that_is_not_a_url_is_refused_by_name(self):
        for value in ("https://[bad", "https://", "https://exa mple.com", "https://exämple.com", "https://h:99999"):
            with self.subTest(value=value):
                result = self.run_asc(*self.CHECK, env={"ASC_BASE_URL": value})
                self.assert_message(result, "ASC_BASE_URL is not a valid URL.", secret=value)
                self.assertEqual(self.fake.requests, [])

    def test_a_call_record_that_cannot_be_written_ends_the_run_by_name(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": []})]
        folder = self.dir / "missing-folder"
        for record in (folder / "calls.jsonl", self.dir):
            with self.subTest(record=record.name):
                result = self.run_asc(*self.CHECK, env={"ASC_CALL_RECORD": str(record)})
                self.assert_message(result, "ASC_CALL_RECORD cannot be written", secret=str(record))

    def test_a_missing_openssl_is_refused_by_name(self):
        empty = self.dir / "empty-path"
        empty.mkdir()
        result = self.run_asc(*self.CHECK, env={"PATH": str(empty)})
        self.assert_message(result, "openssl could not be run to sign the token", secret=str(self.key))
        self.assertEqual(self.fake.requests, [])

    @unittest.skipIf(hasattr(os, "geteuid") and os.geteuid() == 0, "root reads every file")
    def test_an_ipa_that_cannot_be_read_uploads_nothing(self):
        ipa = self.dir / "EhPanda.ipa"
        ipa.write_bytes(b"ipa" * 100)
        ipa.chmod(0)
        self.addCleanup(ipa.chmod, 0o600)
        result = self.run_asc("upload", "--app", APP_ID, "--version", "3.0.0", "--build", "159", "--ipa", str(ipa))
        self.assert_message(result, "cannot be read. Nothing was uploaded.")
        self.assertEqual(self.fake.requests, [])

    @unittest.skipIf(hasattr(os, "geteuid") and os.geteuid() == 0, "root reads every file")
    def test_a_notes_file_that_cannot_be_read_writes_nothing(self):
        notes = self.dir / "9.9.9.md"
        notes.write_bytes(NOTES.read_bytes())
        notes.chmod(0)
        self.addCleanup(notes.chmod, 0o600)
        result = self.run_asc("whats-new", "--version-id", "v-1", "--notes", str(notes))
        self.assert_message(result, "could not be read (Permission denied). Nothing was written.")
        self.assertEqual(self.fake.requests, [])

    def test_a_timeout_or_interval_that_sleep_cannot_take_is_refused_by_the_parser(self):
        for option in ("--timeout", "--interval"):
            for value in ("inf", "nan", "-1", "1e30", "soon", "604801"):
                with self.subTest(option=option, value=value):
                    result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                                          option, value)
                    self.assertEqual(result.returncode, 2, result.stderr)
                    self.assertIn("seconds", result.stderr)
                    self.assertNotIn("Traceback", result.stderr)
                    self.assertEqual(self.fake.requests, [])

    def test_a_timeout_and_an_interval_in_range_are_taken(self):
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": [build("b-1", "159", "VALID")]})]
        result = self.run_asc("wait-build", "--app", APP_ID, "--version", "3.0.0", "--build", "159",
                              "--timeout", "604800", "--interval", "0")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, "b-1\n")

    def test_main_ends_an_oserror_nothing_foresaw_with_a_message_and_no_path(self):
        error = PermissionError(13, "Permission denied", "/private/place/secret.p8")
        env = {"ASC_BASE_URL": self.fake.base_url, "APP_STORE_CONNECT_KEY_ID": KEY_ID, "ASC_KEY_PATH": str(self.key)}
        for failure in (error, UnicodeEncodeError("ascii", "\u00fc", 0, 1, "ordinal not in range(128)")):
            with self.subTest(error=type(failure).__name__):
                stderr = io.StringIO()
                with mock.patch.dict(os.environ, env), contextlib.redirect_stderr(stderr), \
                        mock.patch.dict(asc.COMMANDS, {"check-build": mock.Mock(side_effect=failure)}):
                    code = asc.main(list(self.CHECK))
                self.assertEqual(code, 1)
                self.assertIn(f"::error::The command stopped on {type(failure).__name__}", stderr.getvalue())
                self.assertNotIn("/private/place", stderr.getvalue())

    def test_a_listed_build_number_in_other_digits_does_not_end_check_build(self):
        listed = [build("b-1", number, "VALID") for number in ("\u00b2", "\u0663", "7" * 5000, "158")]
        self.fake.routes[("GET", "/v1/builds")] = [(200, {"data": listed})]
        result = self.run_asc(*self.CHECK)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("Traceback", result.stderr)
        self.assertIn("is new to App Store Connect", result.stderr)


if __name__ == "__main__":
    unittest.main()
